import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../core/async_view.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth_admin/routes/routes.dart';
import '../data_backend/models/program.dart';
import '../data_backend/supabase_repo.dart';
import 'matcher.dart';
import 'student.dart';

/// Matches tab: programs that fit the student's results.
class MatchesScreen extends StatelessWidget {
  const MatchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final student = app.student;
    void edit() => Navigator.of(context).pushNamed(Routes.onboarding);
    if (student == null || !student.ready) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Matches', style: Theme.of(context).textTheme.headlineMedium),
            const Spacer(),
            const Icon(Icons.school_outlined, size: 72),
            const SizedBox(height: 16),
            const Text('Add your results to see the programs you qualify for.', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(onPressed: edit, child: Text(student == null ? 'Add my results' : 'Finish adding my results')),
            const Spacer(),
          ],
        ),
      );
    }
    return AsyncView(
      repo.programs,
      (List<Program> programs) => MatchList(
        student: student,
        programs: programs,
        onEdit: edit,
        compared: {for (final p in app.compare) p.id},
        onCompare: app.toggleCompare,
      ),
    );
  }
}

/// The ranked list, split by how well each program fits.
class MatchList extends StatefulWidget {
  const MatchList({
    super.key,
    required this.student,
    required this.programs,
    required this.onEdit,
    required this.compared,
    required this.onCompare,
  });
  final Student student;
  final List<Program> programs;
  final VoidCallback onEdit;

  /// Ids of the programs picked for comparison.
  final Set<String> compared;
  final ValueChanged<Program> onCompare;

  @override
  State<MatchList> createState() => _MatchListState();
}

class _MatchListState extends State<MatchList> {
  Fit _fit = Fit.yes;

  static const _notes = {
    Fit.yes: 'You meet the published minimum. Final merit and entry tests still decide the seat.',
    Fit.close: 'Your subjects fit and your marks are within ${ProgramMatcher.closeBy} points of the minimum.',
    Fit.ask: "These don't publish their criteria. Contact the department before you apply.",
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = widget.student;
    final all = ProgramMatcher.rank(s, widget.programs);
    final shown = [
      for (final m in all)
        if (m.fit == _fit) m,
    ];
    final picks = [
      for (final m in shown)
        if (m.fields.intersection(s.fields).isNotEmpty) m,
    ];
    final others = [
      for (final m in shown)
        if (!picks.contains(m)) m,
    ];
    final rows = <Widget Function()>[
      () => Text('Matches', style: t.headlineMedium),
      () => ResultsCard(s, widget.onEdit),
      () => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            for (final f in _notes.keys)
              ChoiceChip(
                label: Text('${f.label} (${all.where((m) => m.fit == f).length})'),
                selected: _fit == f,
                onSelected: (_) => setState(() => _fit = f),
              ),
          ],
        ),
      ),
      () => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        child: Text(_notes[_fit]!, style: const TextStyle(color: AppTheme.muted, height: 1.4)),
      ),
      if (shown.isEmpty)
        () => Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            _fit == Fit.yes
                ? "No published minimum fits these results yet. Check 'Almost there' and 'Ask first'."
                : 'Nothing here for your results.',
          ),
        ),
      if (picks.isNotEmpty) ...[
        () => _heading(t, 'In your fields (${picks.length})'),
        for (final m in picks) () => _card(m),
      ],
      if (others.isNotEmpty) ...[
        if (picks.isNotEmpty) () => _heading(t, 'Other options (${others.length})'),
        for (final m in others) () => _card(m),
      ],
    ];
    return ListView.builder(
      key: PageStorageKey(_fit),
      padding: EdgeInsets.fromLTRB(20, 12, 20, dockSpace(context)),
      itemCount: rows.length,
      itemBuilder: (_, i) => rows[i](),
    );
  }

  Widget _card(Match m) => MatchCard(
    m,
    widget.student,
    compared: widget.compared.contains(m.program.id),
    onCompare: () => widget.onCompare(m.program),
  );

  Widget _heading(TextTheme t, String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 12),
    child: Text(text, style: t.titleMedium),
  );
}

/// The student's two results, with an edit button.
class ResultsCard extends StatelessWidget {
  const ResultsCard(this.s, this.onEdit, {super.key});
  final Student s;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    Widget result(String label, double value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Shrinks rather than wraps, so both results stay on one line.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: const TextStyle(color: AppTheme.border, fontSize: 13)),
          ),
          const SizedBox(height: 2),
          Text(
            pct(value),
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.5),
          ),
        ],
      ),
    );
    return Card(
      color: AppTheme.accent,
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          spacing: 12,
          children: [
            result(s.oLevel ? 'O Levels' : 'Matric', s.secondaryPct!),
            result('${s.higherLabel}${!s.aLevel && s.partOne ? ' Part I' : ''}', s.higherPct!),
            RoundIcon(Icons.edit_outlined, 'Edit my results', onEdit),
          ],
        ),
      ),
    );
  }
}

/// One matched program: where it is, how the marks compare, and anything to watch for.
class MatchCard extends StatelessWidget {
  const MatchCard(this.m, this.s, {super.key, this.compared = false, this.onCompare});
  final Match m;
  final Student s;

  /// Picked for comparison.
  final bool compared;
  final VoidCallback? onCompare;

  @override
  Widget build(BuildContext context) {
    final p = m.program;
    final watch = [
      for (final c in m.checks)
        if (c.ok != true && !(m.need == null && c.text.startsWith('No min'))) c,
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: p),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          [
                            p.universityName,
                            p.discipline,
                            p.city?.label,
                            if (p.feePerSemester != null) '${Fmt.pkr(p.feePerSemester)} a semester',
                          ].nonNulls.join(' · '),
                          style: const TextStyle(color: AppTheme.muted, fontSize: 13, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  if (onCompare != null)
                    // Lifts the icon level with the title; the tap area stays 48px.
                    Transform.translate(
                      offset: const Offset(12, -12),
                      child: IconButton(
                        tooltip: compared ? 'Remove from comparison' : 'Add to comparison',
                        isSelected: compared,
                        color: compared ? AppTheme.accent : AppTheme.muted,
                        onPressed: onCompare,
                        icon: Icon(compared ? Icons.check_circle : Icons.add_circle_outline),
                      ),
                    ),
                ],
              ),
              if (m.need != null) ...[const SizedBox(height: 16), FitMeter(m.got, m.need!)],
              for (final c in watch) ...[const SizedBox(height: 10), CheckLine(c)],
            ],
          ),
        ),
      ),
    );
  }
}

/// The student's percentage as a bar, with a tick at the program's minimum.
class FitMeter extends StatelessWidget {
  const FitMeter(this.got, this.need, {super.key});
  final double got;
  final int need;

  @override
  Widget build(BuildContext context) {
    final color = got >= need ? AppTheme.accent : AppTheme.warn;
    return Semantics(
      label: 'You have ${pct(got)}, the minimum is $need%',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 14,
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                alignment: Alignment.centerLeft,
                children: [
                  _bar(box.maxWidth, AppTheme.border),
                  _bar(box.maxWidth * (got / 100).clamp(0, 1), color),
                  Positioned(
                    left: box.maxWidth * need / 100 - 2,
                    child: Container(
                      width: 4,
                      height: 14,
                      decoration: BoxDecoration(
                        color: AppTheme.fg,
                        border: Border.all(color: AppTheme.subtle, width: .5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(
                'You: ${pct(got)}',
                style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Text('Minimum: $need%', style: const TextStyle(fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(double width, Color color) => Container(
    width: width,
    height: 6,
    decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
  );
}

/// One requirement with a met, not met or unknown icon.
class CheckLine extends StatelessWidget {
  const CheckLine(this.check, {super.key});
  final Check check;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (check.ok) {
      true => (Icons.check_circle_outline, AppTheme.accent, 'Met'),
      false => (Icons.cancel_outlined, Theme.of(context).colorScheme.error, 'Not met'),
      null => (Icons.info_outline, AppTheme.warn, 'Check'),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color, semanticLabel: label),
        const SizedBox(width: 8),
        Expanded(child: Text(check.text, style: const TextStyle(height: 1.3))),
      ],
    );
  }
}

/// "Your fit" on a program's page. Shows nothing until results are added, or for graduate programs.
class FitCard extends StatelessWidget {
  const FitCard(this.program, {super.key});
  final Program program;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).student;
    if (s == null || !s.ready || program.level != Level.ug) return const SizedBox.shrink();
    final m = ProgramMatcher.check(s, program);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FitLabel(m.fit, large: true),
            if (m.need != null) ...[const SizedBox(height: 14), FitMeter(m.got, m.need!)],
            for (final c in m.checks) ...[const SizedBox(height: 10), CheckLine(c)],
            const SizedBox(height: 12),
            const Text(
              'Read from the published criteria below. Confirm with the university before you apply.',
              style: TextStyle(color: AppTheme.muted, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pushNamed(Routes.merit, arguments: program),
              icon: const Icon(Icons.calculate_outlined),
              label: const Text('Estimate my merit'),
            ),
          ],
        ),
      ),
    );
  }
}

/// A [Fit] as an icon and words, so it doesn't rely on colour.
class FitLabel extends StatelessWidget {
  const FitLabel(this.fit, {super.key, this.large = false});
  final Fit fit;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (fit) {
      Fit.yes => (Icons.check_circle_outline, AppTheme.accent),
      Fit.close => (Icons.trending_up, AppTheme.warn),
      Fit.ask => (Icons.help_outline, AppTheme.warn),
      Fit.no => (Icons.cancel_outlined, Theme.of(context).colorScheme.error),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: large ? 8 : 6,
      children: [
        Icon(icon, size: large ? 24 : 18, color: color),
        Expanded(
          child: Text(
            fit.label,
            style: TextStyle(color: color, fontSize: large ? 18 : null, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Invites students without results to add them.
class AddResultsCard extends StatelessWidget {
  const AddResultsCard({super.key, required this.started});

  /// Some answers are saved, but not enough to match on.
  final bool started;

  @override
  Widget build(BuildContext context) => Card(
    color: AppTheme.accent,
    margin: const EdgeInsets.symmetric(vertical: 16),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
      iconColor: Colors.white,
      title: Text(
        started ? 'Finish adding your results' : 'What can I get into?',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white),
      ),
      subtitle: const Text(
        'Add your results to see the programs you qualify for',
        style: TextStyle(color: Colors.white),
      ),
      trailing: const Icon(Icons.arrow_forward),
      onTap: () => Navigator.of(context).pushNamed(Routes.onboarding),
    ),
  );
}
