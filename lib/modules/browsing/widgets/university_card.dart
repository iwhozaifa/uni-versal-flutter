import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../data_backend/models/university.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/editorial.dart';
import 'save_button.dart';
import 'uni_cover.dart';

/// Foodpanda-style card: cover on top, then name, area, and the numbers that matter.
class UniversityCard extends StatelessWidget {
  const UniversityCard({super.key, required this.university, required this.onTap, this.compact = false});

  final University university;
  final VoidCallback onTap;

  /// Smaller cover — for search results and saved lists.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final pal = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final u = university;
    final accent = pal.cityAccent(context, u.city);

    final facts = <String>[
      if (u.programCount > 0) Fmt.plural(u.programCount, 'program') else 'Programs coming soon',
      if (u.minFeeUg != null) 'BS from ${Fmt.pkrShort(u.minFeeUg)}/sem',
      if (u.minFeeUg == null && u.minFeeMs != null) 'MS from ${Fmt.pkrShort(u.minFeeMs)}/sem',
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                UniCover(university: u, height: compact ? 96 : 138, hero: !compact),
                Positioned(
                  top: 4,
                  right: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: pal.raised.withValues(alpha: 0.86), shape: BoxShape.circle),
                    child: SaveButton(saved: app.isSaved(u.id), onPressed: () => app.toggleSaveUniversity(context, u)),
                  ),
                ),
                if (u.status == RecordStatus.pending)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Tag('Pending review', color: Theme.of(context).colorScheme.error, filled: true),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(u.name, style: t.headlineSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    [if (u.address?.isNotEmpty ?? false) u.address!, u.city.label].join(' · '),
                    style: t.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (u.sector != null) ...[Tag(u.sector!, color: accent), const SizedBox(width: 10)],
                      Expanded(
                        child: Text(
                          facts.join('  ·  '),
                          style: t.labelLarge!.copyWith(color: pal.text2, fontWeight: FontWeight.w500, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading placeholder shaped like a [UniversityCard].
class UniversityCardSkeleton extends StatelessWidget {
  const UniversityCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Skeleton(height: 138, radius: 0),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(height: 20, width: 220),
                SizedBox(height: 10),
                Skeleton(height: 12, width: 140),
                SizedBox(height: 14),
                Skeleton(height: 14, width: 200),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
