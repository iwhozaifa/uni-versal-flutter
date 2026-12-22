import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/async_view.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth_admin/routes/routes.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import '../../matching/matcher.dart';
import '../../matching/matches_screen.dart';
import 'saved_repo.dart';

/// Saved tab: the offline SQLite shortlist for the signed-in user.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final uid = app.profile?.id;
    if (uid == null) {
      return const SignInPrompt(
        'Saved',
        Icons.bookmark_border,
        'Sign in to keep a shortlist that opens without internet.',
      );
    }
    Future<(List<University>, List<Program>)> load() async =>
        (await app.savedRepo.universities(uid), await app.savedRepo.programs(uid));
    // Keyed on the saved ids so the list reloads after any save or unsave.
    return AsyncView(key: ValueKey(app.savedKey), load, ((List<University>, List<Program>) data) {
      final (unis, programs) = data;
      return ListView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, dockSpace(context)),
        children: [
          Text('Saved', style: Theme.of(context).textTheme.headlineMedium),
          if (unis.isEmpty && programs.isEmpty) ...[
            const SizedBox(height: 16),
            const Text('Nothing saved yet. Tap the bookmark on a university or program.'),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => app.goTab(1), child: const Text('Find programs')),
          ],
          if (programs.isNotEmpty) ...[
            SectionTitle('Programs (${programs.length})'),
            for (final p in programs) _SavedProgram(p, app),
          ],
          if (unis.isNotEmpty) ...[SectionTitle('Universities (${unis.length})'), for (final u in unis) UniCard(u)],
        ],
      );
    });
  }
}

/// A saved program with the student's fit, where admissions stand, and their own progress.
class _SavedProgram extends StatelessWidget {
  const _SavedProgram(this.p, this.app);
  final Program p;
  final UniversalAppState app;

  @override
  Widget build(BuildContext context) {
    final s = app.student;
    final fit = s != null && s.ready && p.level == Level.ug ? ProgramMatcher.check(s, p).fit : null;
    final admission = p.admission(DateTime.now());
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: p),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(p.universityName ?? '', style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
              if (fit != null) ...[const SizedBox(height: 10), FitLabel(fit)],
              if (admission != null) ...[
                const SizedBox(height: 6),
                Row(
                  spacing: 8,
                  children: [
                    const Icon(Icons.event_outlined, size: 18, color: AppTheme.muted),
                    Expanded(child: Text(admission.text)),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final st in SavedStatus.values)
                    ChoiceChip(
                      label: Text(st.label),
                      // Tight, so all three fit one line at 360dp.
                      padding: const EdgeInsets.all(6),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                      selected: app.savedStatus(p.id) == st,
                      onSelected: (_) => app.setSavedStatus(p.id, st),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
