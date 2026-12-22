import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth_admin/routes/routes.dart';
import '../../data_backend/models/program.dart';
import '../../matching/matcher.dart';
import '../../matching/matches_screen.dart';

/// Two or three programs side by side.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final programs = app.compare;
    final s = app.student;
    final checks = [
      for (final p in programs) s != null && s.ready && p.level == Level.ug ? ProgramMatcher.check(s, p) : null,
    ];

    Widget row(String label, List<Widget> cells) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 25),
        Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [for (final c in cells) Expanded(child: c)],
        ),
      ],
    );
    List<Widget> text(String? Function(Program) of) => [for (final p in programs) Text(of(p) ?? 'Not published')];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Header('Compare', leading: backButton(context)),
            if (programs.length < 2)
              const Text('Add at least two programs. Use the compare button on a match or a program page.'),
            if (programs.isNotEmpty) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  for (final p in programs)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RoundIcon(Icons.close, 'Remove ${p.name}', () => app.toggleCompare(p)),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: p),
                            child: Text(p.name, style: Theme.of(context).textTheme.titleMedium),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              row('University', text((p) => p.universityName)),
              row('City', text((p) => p.city?.label)),
              if (checks.any((m) => m != null)) ...[
                row('Your fit', [for (final m in checks) m == null ? const Text('Graduate') : FitLabel(m.fit)]),
                row('Minimum Intermediate marks', [
                  for (final m in checks) Text(m?.need == null ? 'Not published' : '${m!.need}%'),
                ]),
              ],
              row('Fee per semester', [
                for (final p in programs) Text(p.feePerSemester == null ? 'Not published' : Fmt.pkr(p.feePerSemester)),
              ]),
              row('Duration', text((p) => p.duration)),
              row('Admissions', text((p) => p.admission(DateTime.now())?.text)),
              row('Level', text((p) => p.level.label)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Sits above the dock while programs are picked for comparison.
class CompareBar extends StatelessWidget {
  const CompareBar(this.app, {super.key});
  final UniversalAppState app;

  @override
  Widget build(BuildContext context) {
    final n = app.compare.length;
    return Material(
      color: AppTheme.accent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Clear comparison',
            color: Colors.white,
            onPressed: app.clearCompare,
            icon: const Icon(Icons.close, size: 20),
          ),
          Expanded(
            child: Text(
              n == 1 ? 'Add one more to compare' : '$n programs',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
          if (n > 1)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(96, 48)),
              onPressed: () => Navigator.of(context).pushNamed(Routes.compare),
              child: const Text('Compare'),
            ),
        ],
      ),
    );
  }
}
