import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../auth_admin/routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/city_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/top_bar.dart';
import '../../auth_admin/shell/home_shell.dart';

/// Explore tab: pick Islamabad, Lahore or Multan.
/// The headline's italic city word follows whichever city you last chose.
class CitySelectScreen extends StatefulWidget {
  const CitySelectScreen({super.key});

  @override
  State<CitySelectScreen> createState() => _CitySelectScreenState();
}

class _CitySelectScreenState extends State<CitySelectScreen> {
  Map<City, int>? _counts;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    try {
      final c = await AppScope.read(context).repo.cityCounts();
      if (mounted) setState(() => _counts = c);
    } catch (_) {
      // Counts are decoration; the list screen shows the real error state.
    }
  }

  void _open(City c) {
    final app = AppScope.read(context);
    app.setCity(c);
    Navigator.of(context).pushNamed(Routes.cityUniversities, arguments: c);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final focus = app.city;
    final greeting = app.signedIn ? 'Salaam, ${app.profile!.firstName}' : 'Salaam';

    return RefreshIndicator(
      onRefresh: _loadCounts,
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: TopBar()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.l, Space.gutter, 0),
            sliver: SliverList.list(
              children: [
                StaggerIn(index: 0, child: Kicker(greeting, dot: true)),
                const SizedBox(height: Space.m),
                StaggerIn(
                  index: 1,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Where to,\n'),
                        TextSpan(
                          text: focus == null ? 'next?' : '${focus.label}?',
                          style: TextStyle(fontStyle: FontStyle.italic, color: pal.accent),
                        ),
                      ],
                    ),
                    style: t.displayLarge,
                  ),
                ),
                const SizedBox(height: Space.m + 4),
                StaggerIn(
                  index: 2,
                  child: Text(
                    'Every HEC-recognised university in three cities, with programs, fees and admission dates.',
                    style: t.bodyLarge!.copyWith(color: pal.text2),
                  ),
                ),
                const SizedBox(height: Space.l),
                StaggerIn(index: 3, child: _SearchPrompt(onTap: () => HomeShell.go(context, ShellTab.search))),
                const SizedBox(height: Space.xl),
                const Kicker('Choose a city'),
                const SizedBox(height: Space.s),
                const Rule(strong: true),
              ],
            ),
          ),
          SliverList.builder(
            itemCount: City.values.length,
            itemBuilder: (context, i) {
              final c = City.values[i];
              return StaggerIn(
                index: 4 + i,
                child: _CityRow(index: i + 1, city: c, count: _counts?[c], selected: focus == c, onTap: () => _open(c)),
              );
            },
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xl, Space.gutter, Space.xxl),
            sliver: SliverToBoxAdapter(child: _Colophon()),
          ),
        ],
      ),
    );
  }
}

class _SearchPrompt extends StatelessWidget {
  const _SearchPrompt({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return Material(
      color: pal.raised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        side: BorderSide(color: pal.rule),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.field),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: pal.text3, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Search a program, e.g. Computer Science', style: t.bodyMedium!.copyWith(color: pal.text3)),
              ),
              Kicker('Filters', color: pal.text3),
            ],
          ),
        ),
      ),
    );
  }
}

class _CityRow extends StatelessWidget {
  const _CityRow({
    required this.index,
    required this.city,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final City city;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final accent = pal.cityAccent(context, city);

    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: pal.rule)),
        ),
        padding: const EdgeInsets.fromLTRB(Space.gutter, Space.l, Space.gutter, Space.l),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 34,
              child: Text(index.toString().padLeft(2, '0'), style: t.labelMedium!.copyWith(color: pal.text4)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    city.label,
                    style: t.displayMedium!.copyWith(
                      fontStyle: selected ? FontStyle.italic : FontStyle.normal,
                      color: selected ? accent : pal.text1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 18,
                        height: 3,
                        decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(2)),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          count == null
                              ? '${city.region} · ${city.material}'
                              : '$count ${count == 1 ? 'university' : 'universities'} · ${city.region}',
                          style: t.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_outward_rounded, color: selected ? accent : pal.text3),
          ],
        ),
      ),
    );
  }
}

class _Colophon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(Space.m + 2),
      decoration: BoxDecoration(color: pal.sunk, borderRadius: BorderRadius.circular(Radii.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Kicker('How this works'),
          const SizedBox(height: Space.s),
          Text(
            'A crawler reads the HEC recognised-universities list and official university websites twice a month. '
            'Every record is checked by an admin before it appears here.',
            style: t.bodyMedium,
          ),
        ],
      ),
    );
  }
}
