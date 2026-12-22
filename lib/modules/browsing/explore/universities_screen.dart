import 'package:material_ui/material_ui.dart';

import '../../../core/async_view.dart';
import '../../../core/widgets.dart';
import '../../data_backend/models/university.dart';
import '../../data_backend/supabase_repo.dart';

/// Every HEC-recognised university, by city. Those with programs come first.
class UniversitiesScreen extends StatefulWidget {
  const UniversitiesScreen({super.key});

  @override
  State<UniversitiesScreen> createState() => _UniversitiesScreenState();
}

class _UniversitiesScreenState extends State<UniversitiesScreen> {
  City? _city;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AsyncView(repo.universities, (List<University> all) {
        final shown = [
          for (final listed in [true, false])
            for (final u in all)
              if ((_city == null || u.city == _city) && (u.programCount > 0) == listed) u,
        ];
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          itemCount: shown.length + 2,
          itemBuilder: (context, i) => switch (i) {
            0 => Header('Universities', subtitle: '${shown.length} HEC-recognised', leading: backButton(context)),
            1 => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final c in [null, ...City.values])
                    ChoiceChip(
                      label: Text(c?.label ?? 'All'),
                      selected: _city == c,
                      onSelected: (_) => setState(() => _city = c),
                    ),
                ],
              ),
            ),
            _ => UniCard(shown[i - 2]),
          },
        );
      }),
    ),
  );
}
