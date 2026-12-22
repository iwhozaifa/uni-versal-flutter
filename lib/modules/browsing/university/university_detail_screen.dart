import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/async_view.dart';
import '../../../core/format.dart';
import '../../../core/widgets.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import '../../data_backend/supabase_repo.dart';
import '../links.dart';

/// One university: key facts, Maps and website links, and its programs.
/// Takes the whole record so a saved university still opens offline.
class UniversityDetailScreen extends StatelessWidget {
  const UniversityDetailScreen({super.key, required this.university});
  final University university;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final u = university;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Header(
              u.name,
              subtitle: u.address ?? u.city.label,
              leading: backButton(context),
              actions: [
                RoundIcon(
                  app.isSaved(u.id) ? Icons.bookmark : Icons.bookmark_border,
                  app.isSaved(u.id) ? 'Remove from Saved' : 'Save',
                  () => app.toggleSave(context, uni: u),
                ),
              ],
            ),
            StatRow([
              StatBox('City', u.city.label),
              StatBox('Sector', u.sector ?? '-'),
              StatBox('Lowest fee', Fmt.pkr(u.minFeeUg)),
            ]),
            const SizedBox(height: 12),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Links.open(Links.mapsFor(u).toString()),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Maps'),
                  ),
                ),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: u.website == null ? null : () => Links.open(u.website!),
                    icon: const Icon(Icons.public),
                    label: const Text('Website'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            AsyncView(() => repo.programsOf(u.id), (List<Program> programs) => _ProgramList(programs)),
          ],
        ),
      ),
    );
  }
}

/// The university's programs, with All / Graduate / Undergraduate buttons to filter them.
class _ProgramList extends StatefulWidget {
  const _ProgramList(this.programs);
  final List<Program> programs;

  @override
  State<_ProgramList> createState() => _ProgramListState();
}

class _ProgramListState extends State<_ProgramList> {
  Level? _level;

  @override
  Widget build(BuildContext context) {
    final all = widget.programs;
    final shown = [
      for (final p in all)
        if (_level == null || p.level == _level) p,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // null is "All". All + Graduate on the first row, Undergraduate below.
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(spacing: 8, children: [_chip(null), _chip(Level.ms)]),
            _chip(Level.ug),
          ],
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty) const Text("No programs listed yet. Check the university's website."),
        for (final p in shown) ProgramCard(p, showUniversity: false),
      ],
    );
  }

  Widget _chip(Level? l) => ChoiceChip(
    label: Text('${l?.label ?? 'All'} (${widget.programs.where((p) => l == null || p.level == l).length})'),
    selected: _level == l,
    onSelected: (_) => setState(() => _level = l),
  );
}
