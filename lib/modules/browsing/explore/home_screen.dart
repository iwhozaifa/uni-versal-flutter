import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/async_view.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth_admin/routes/routes.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import '../../data_backend/supabase_repo.dart';
import '../../matching/matcher.dart';
import '../../matching/matches_screen.dart';
import '../../matching/student.dart';

/// Home tab: search, top matches, admission dates, saved programs, then browsing.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static Future<(List<Program>, List<University>)> _load() => (repo.programs(), repo.universities()).wait;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final t = Theme.of(context).textTheme;
    final student = app.student;
    final ready = student?.ready ?? false;
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, dockSpace(context)),
      children: [
        Text(['Salaam', ?app.profile?.name].join(', '), style: t.headlineMedium),
        const SizedBox(height: 16),
        Material(
          color: AppTheme.subtle,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => nav.pushNamed(Routes.search),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Icon(Icons.search, color: AppTheme.muted),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Search programs', style: TextStyle(color: AppTheme.muted)),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!ready) AddResultsCard(started: student != null),
        AsyncView(_load, ((List<Program>, List<University>) data) {
          final (programs, unis) = data;
          final matches = ready ? ProgramMatcher.rank(student!, programs) : const <Match>[];
          final top = ProgramMatcher.varied(matches, 3);
          final listed = [
            for (final u in unis)
              if (u.programCount > 0) u,
          ];
          final counts = <Field, int>{};
          for (final p in programs) {
            if (p.level != Level.ug) continue;
            for (final f in Field.of(p.name, p.discipline)) {
              counts[f] = (counts[f] ?? 0) + 1;
            }
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (top.isNotEmpty) ...[
                SectionTitle('Top matches', action: 'See all', onAction: () => app.goTab(1)),
                GroupCard([for (final m in top) _MatchRow(m)]),
              ],
              ..._admissions(context, [
                // Universities the student could actually apply to, when we know them.
                for (final m in matches)
                  if (m.fit == Fit.yes) m.program,
                if (!ready)
                  for (final p in programs)
                    if (p.level == Level.ug) p,
              ]),
              if (app.savedCount > 0) _Saved(app),
              const SectionTitle('Browse by field'),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in Field.values)
                    if (counts[f] != null)
                      ActionChip(
                        label: Text('${f.label}  ${counts[f]}'),
                        onPressed: () => nav.pushNamed(Routes.search, arguments: f),
                      ),
                ],
              ),
              SectionTitle(
                'Universities',
                action: 'See all ${unis.length}',
                onAction: () => nav.pushNamed(Routes.universities),
              ),
              for (final u in listed) UniCard(u),
            ],
          );
        }),
      ],
    );
  }

  /// One row per university with its most pressing date.
  List<Widget> _admissions(BuildContext context, List<Program> programs) {
    final now = DateTime.now();
    final byUni = <String, (Program, ({AdmissionPhase phase, String text}))>{};
    for (final p in programs) {
      final a = p.admission(now);
      if (a == null) continue;
      final best = byUni[p.universityId];
      if (best == null || a.phase.index < best.$2.phase.index) byUni[p.universityId] = (p, a);
    }
    final rows = byUni.values.toList()..sort((a, b) => a.$2.phase.index.compareTo(b.$2.phase.index));
    if (rows.isEmpty) return const [];
    return [
      const SectionTitle('Admission dates'),
      GroupCard([
        for (final (p, a) in rows.take(4))
          ListTile(
            leading: Icon(
              a.phase == AdmissionPhase.closed ? Icons.event_busy_outlined : Icons.event_available_outlined,
              color: a.phase == AdmissionPhase.open ? AppTheme.accent : null,
            ),
            title: Text(p.universityName ?? ''),
            subtitle: Text(a.text),
          ),
      ]),
    ];
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow(this.m);
  final Match m;

  @override
  Widget build(BuildContext context) {
    final need = m.need;
    return ListTile(
      title: Text(m.program.name, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m.program.universityName ?? ''),
          const SizedBox(height: 2),
          Text(
            need == null
                ? 'No minimum published'
                : '${pct((m.got - need).abs()).replaceFirst('%', '')} points '
                      '${m.got >= need ? 'above' : 'below'} the minimum',
            style: TextStyle(
              color: need != null && m.got >= need ? AppTheme.accent : AppTheme.warn,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
      onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: m.program),
    );
  }
}

/// The three latest saved programs with their status. Reads SQLite, so it works offline too.
class _Saved extends StatelessWidget {
  const _Saved(this.app);
  final UniversalAppState app;

  @override
  Widget build(BuildContext context) => AsyncView(
    key: ValueKey(app.savedKey),
    () => app.savedRepo.programs(app.profile!.id),
    (List<Program> saved) => saved.isEmpty
        ? const SizedBox.shrink()
        : Column(
            children: [
              SectionTitle('Saved', action: 'See all', onAction: () => app.goTab(3)),
              GroupCard([
                for (final p in saved.take(3))
                  ListTile(
                    title: Text(p.name),
                    subtitle: Text(p.universityName ?? ''),
                    trailing: Text(app.savedStatus(p.id)?.label ?? ''),
                    onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: p),
                  ),
              ]),
            ],
          ),
  );
}
