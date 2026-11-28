import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../auth_admin/routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/city_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/empty_state.dart';
import '../widgets/university_card.dart';
import '../../data_backend/models/university.dart';

enum _Sort { programs, name, fee }

/// All HEC-recognised universities in one city, as a scrollable card list.
class UniversityListScreen extends StatefulWidget {
  const UniversityListScreen({super.key, required this.city});
  final City city;

  @override
  State<UniversityListScreen> createState() => _UniversityListScreenState();
}

class _UniversityListScreenState extends State<UniversityListScreen> {
  List<University>? _all;
  Object? _error;
  String _filter = '';
  String? _sector; // null = all
  _Sort _sort = _Sort.programs;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final list = await AppScope.read(context).repo.universitiesIn(widget.city);
      if (mounted) setState(() => _all = list);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<University> get _visible {
    final q = _filter.trim().toLowerCase();
    final list = (_all ?? const <University>[])
        .where((u) => _sector == null || u.sector == _sector)
        .where((u) => q.isEmpty || u.name.toLowerCase().contains(q) || (u.address ?? '').toLowerCase().contains(q))
        .toList();
    switch (_sort) {
      case _Sort.programs:
        list.sort((a, b) => b.programCount.compareTo(a.programCount));
      case _Sort.name:
        list.sort((a, b) => a.name.compareTo(b.name));
      case _Sort.fee:
        int key(University u) => u.minFeeUg ?? u.minFeeMs ?? 1 << 40;
        list.sort((a, b) => key(a).compareTo(key(b)));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final accent = pal.cityAccent(context, widget.city);
    final visible = _visible;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 196,
              flexibleSpace: LayoutBuilder(
                builder: (context, c) {
                  final top = MediaQuery.paddingOf(context).top;
                  final min = kToolbarHeight + top;
                  final max = 196 + top;
                  final open = ((c.maxHeight - min) / (max - min)).clamp(0.0, 1.0);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // Large editorial header, fades as it collapses.
                      Positioned(
                        left: Space.gutter,
                        right: Space.gutter,
                        bottom: Space.m,
                        child: Opacity(
                          opacity: open,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Kicker(
                                _all == null
                                    ? 'HEC recognised'
                                    : 'HEC recognised · ${Fmt.plural(_all!.length, 'university', 'universities')}',
                                color: accent,
                                dot: true,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                widget.city.label,
                                style: t.displayLarge!.copyWith(fontStyle: FontStyle.italic, color: accent),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Compact title, appears once collapsed.
                      Positioned(
                        top: top,
                        left: 60,
                        height: kToolbarHeight,
                        child: Opacity(
                          opacity: 1 - open,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              widget.city.label,
                              style: t.titleLarge!.copyWith(fontStyle: FontStyle.italic, color: accent),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.gutter, Space.s, Space.gutter, Space.s),
                child: TextField(
                  onChanged: (v) => setState(() => _filter = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Filter ${widget.city.label} by name or area',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xs, Space.gutter, Space.m),
                child: Row(
                  children: [
                    for (final s in const [null, 'Public', 'Private'])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(s ?? 'All'),
                          selected: _sector == s,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _sector = s),
                        ),
                      ),
                    Container(width: 1, height: 22, color: pal.rule, margin: const EdgeInsets.symmetric(horizontal: 6)),
                    PopupMenuButton<_Sort>(
                      initialValue: _sort,
                      onSelected: (s) => setState(() => _sort = s),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: _Sort.programs, child: Text('Most programs')),
                        PopupMenuItem(value: _Sort.fee, child: Text('Lowest fee')),
                        PopupMenuItem(value: _Sort.name, child: Text('A to Z')),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        child: Row(
                          children: [
                            Icon(Icons.swap_vert_rounded, size: 18, color: pal.text2),
                            const SizedBox(width: 4),
                            Text(switch (_sort) {
                              _Sort.programs => 'Most programs',
                              _Sort.fee => 'Lowest fee',
                              _Sort.name => 'A to Z',
                            }, style: t.labelLarge),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ..._body(context, visible),
            const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, List<University> visible) {
    if (_error != null && _all == null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: LoadError(
            error: _error!,
            onRetry: _load,
            onOpenSaved: () => Navigator.of(context).pushNamed(Routes.saved),
          ),
        ),
      ];
    }
    if (_all == null) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverList.separated(
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(height: Space.m),
            itemBuilder: (_, _) => const UniversityCardSkeleton(),
          ),
        ),
      ];
    }
    if (visible.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            glyph: '∅',
            kicker: _all!.isEmpty ? 'Nothing yet' : 'No match',
            title: _all!.isEmpty
                ? 'No reviewed universities in ${widget.city.label} yet.'
                : 'Nothing here matches “$_filter”.',
            body: _all!.isEmpty
                ? 'The crawler has collected them; an admin is still checking the details. Check back soon.'
                : 'Try a shorter name, or clear the Public/Private filter.',
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
        sliver: SliverList.separated(
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(height: Space.m),
          itemBuilder: (context, i) {
            final u = visible[i];
            return StaggerIn(
              key: ValueKey(u.id),
              index: i,
              child: UniversityCard(
                university: u,
                onTap: () => Navigator.of(context).pushNamed(Routes.university, arguments: u),
              ),
            );
          },
        ),
      ),
    ];
  }
}
