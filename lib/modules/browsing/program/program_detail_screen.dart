import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../auth_admin/routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../links.dart';
import '../../../core/widgets/editorial.dart';
import '../widgets/program_row.dart';
import '../widgets/save_button.dart';
import '../../data_backend/models/program.dart';

/// Everything about one program: criteria, curriculum, fee and dates.
/// Renders entirely from the [Program] object, so it works offline from Saved.
class ProgramDetailScreen extends StatelessWidget {
  const ProgramDetailScreen({super.key, required this.program});
  final Program program;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final p = program;
    final source = Links.web(p.sourceUrl);

    return Scaffold(
      appBar: AppBar(
        actions: [
          SaveButton(saved: app.isSaved(p.id), onPressed: () => app.toggleSaveProgram(context, p)),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, Space.s, 0, Space.xxl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StaggerIn(
                  index: 0,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Tag(p.level.label, color: pal.accent),
                      if (p.discipline?.isNotEmpty ?? false) Tag(p.discipline!),
                      if (p.duration?.isNotEmpty ?? false) Tag(p.duration!),
                    ],
                  ),
                ),
                const SizedBox(height: Space.m),
                StaggerIn(index: 1, child: Text(p.name, style: t.displaySmall)),
                if (p.universityName != null) ...[
                  const SizedBox(height: Space.s),
                  StaggerIn(
                    index: 2,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pushNamed(Routes.university, arguments: p.universityId),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(text: 'at '),
                              TextSpan(
                                text: p.universityName,
                                style: TextStyle(
                                  color: pal.text1,
                                  decoration: TextDecoration.underline,
                                  decorationColor: pal.rule,
                                ),
                              ),
                              if (p.universityCity != null) TextSpan(text: ', ${p.universityCity}'),
                            ],
                          ),
                          style: t.bodyLarge!.copyWith(
                            fontStyle: FontStyle.italic,
                            color: pal.text2,
                            fontFamily: Fonts.display,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          StaggerIn(index: 3, child: _FeeAndDates(program: p)),
          if (p.scholarships?.trim().isNotEmpty ?? false)
            _Section(
              number: '01',
              title: 'Scholarships',
              child: Text(p.scholarships!, style: t.bodyLarge),
            ),
          _Section(
            number: p.scholarships?.trim().isNotEmpty ?? false ? '02' : '01',
            title: 'Eligibility',
            child: Text(
              p.eligibility?.trim().isNotEmpty ?? false
                  ? p.eligibility!
                  : 'The university hasn\'t published criteria for this program yet. Check the official page below.',
              style: t.bodyLarge!.copyWith(
                fontStyle: p.eligibility?.trim().isNotEmpty ?? false ? null : FontStyle.italic,
              ),
            ),
          ),
          _Section(
            number: p.scholarships?.trim().isNotEmpty ?? false ? '03' : '02',
            title: 'Curriculum',
            child: p.curriculum.isEmpty
                ? Text('Course outline not available yet.', style: t.bodyLarge!.copyWith(fontStyle: FontStyle.italic))
                : Column(
                    children: [
                      for (var i = 0; i < p.curriculum.length; i++)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            border: i == p.curriculum.length - 1 ? null : Border(bottom: BorderSide(color: pal.rule)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 34,
                                child: Text(
                                  (i + 1).toString().padLeft(2, '0'),
                                  style: t.labelMedium!.copyWith(color: pal.text4),
                                ),
                              ),
                              Expanded(child: Text(p.curriculum[i], style: t.bodyLarge)),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          if (source != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xl, Space.gutter, 0),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final ok = await Links.open(source);
                  if (!ok && context.mounted) app.toast('Couldn\'t open the page.');
                },
                icon: const Icon(Icons.north_east_rounded, size: 18),
                label: const Text('Official program page'),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.l, Space.gutter, 0),
            child: Text(
              'Collected from the university\'s website and reviewed by an admin. Always confirm dates and fees with the university before applying.',
              style: t.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeeAndDates extends StatelessWidget {
  const _FeeAndDates({required this.program});
  final Program program;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final p = program;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Space.gutter),
      decoration: BoxDecoration(
        color: pal.raised,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: pal.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Kicker('Fee per semester (est.)'),
                const SizedBox(height: 6),
                Text(
                  Fmt.pkr(p.feePerSemester),
                  style: t.displayMedium!.copyWith(fontFeatures: const [FontFeature.liningFigures()]),
                ),
                if (p.feeRaw?.trim().isNotEmpty ?? false) ...[
                  const SizedBox(height: 6),
                  Text(
                    'As published: “${p.feeRaw!.trim()}”',
                    style: t.bodySmall!.copyWith(fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          Divider(color: pal.rule, height: 1),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _DateCell(label: 'Applications open', date: p.admissionOpen),
                ),
                VerticalDivider(color: pal.rule, width: 1),
                Expanded(
                  child: _DateCell(label: 'Deadline', date: p.admissionDeadline),
                ),
              ],
            ),
          ),
          Divider(color: pal.rule, height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: AdmissionLine(program: p),
          ),
        ],
      ),
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({required this.label, required this.date});
  final String label;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(label),
          const SizedBox(height: 6),
          Text(
            date == null ? 'Not announced' : Fmt.date(date),
            style: t.titleLarge!.copyWith(fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.number, required this.title, required this.child});
  final String number;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xl, Space.gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(number, style: t.labelMedium!.copyWith(color: pal.accent)),
              const SizedBox(width: 12),
              Text(title, style: t.headlineMedium),
            ],
          ),
          const SizedBox(height: Space.s + 2),
          const Rule(),
          const SizedBox(height: Space.m),
          child,
        ],
      ),
    );
  }
}
