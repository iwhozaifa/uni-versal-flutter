import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/format.dart';
import '../../../core/widgets.dart';
import '../../data_backend/models/program.dart';
import '../../matching/matches_screen.dart';
import '../links.dart';

/// Eligibility, curriculum, fee and admission dates for one program.
class ProgramDetailScreen extends StatelessWidget {
  const ProgramDetailScreen({super.key, required this.program});
  final Program program;

  Widget _section(BuildContext context, String title, List<String> lines) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final l in lines.isEmpty ? ['Not published.'] : lines)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•   ', style: TextStyle(height: 1.45)),
                  Expanded(child: Text(l, style: const TextStyle(height: 1.45))),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = program;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Header(
              p.name,
              subtitle: '${p.level.label} Program\n${p.universityName}',
              leading: backButton(context),
              actions: [
                RoundIcon(
                  app.isCompared(p.id) ? Icons.check : Icons.compare_arrows,
                  app.isCompared(p.id) ? 'Remove from comparison' : 'Add to comparison',
                  () => app.toggleCompare(p),
                  dark: app.isCompared(p.id),
                ),
              ],
            ),
            StatRow([
              StatBox('Fee per semester', Fmt.pkr(p.feePerSemester), boxes: 2),
              StatBox('Duration', p.duration ?? '-', boxes: 2),
            ]),
            const SizedBox(height: 12),
            FitCard(p),
            _section(context, 'Eligibility', p.eligibilityPoints),
            _section(context, 'Curriculum', p.curriculum),
            _section(context, 'Admissions and fee', [
              'Opens: ${Fmt.date(p.admissionOpen)}',
              'Deadline: ${Fmt.date(p.admissionDeadline)}',
              ?p.feeRaw,
            ]),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              RoundIcon(
                app.isSaved(p.id) ? Icons.bookmark : Icons.bookmark_border,
                app.isSaved(p.id) ? 'Remove from Saved' : 'Save',
                () => app.toggleSave(context, program: p),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: p.sourceUrl == null ? null : () => Links.open(p.sourceUrl!),
                  child: const Text('Official page'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
