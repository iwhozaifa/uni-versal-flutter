import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../auth_admin/routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../links.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/top_bar.dart';
import '../widgets/uni_cover.dart';
import '../../data_backend/models/university.dart';
import '../../auth_admin/shell/home_shell.dart';

/// Up to three universities side by side. Each row is labelled once across
/// the full width, then the three values sit beneath — readable on a phone.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key, this.standalone = false});
  final bool standalone;

  @override
  Widget build(BuildContext context) {
    final body = _content(context);
    return standalone ? Scaffold(body: body) : body;
  }

  Widget _content(BuildContext context) {
    final app = AppScope.of(context);
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final list = app.compare;

    Widget header = Padding(
      padding: const EdgeInsets.fromLTRB(Space.gutter, Space.s, Space.gutter, Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Side by '),
                TextSpan(
                  text: 'side.',
                  style: TextStyle(fontStyle: FontStyle.italic, color: pal.accent),
                ),
              ],
            ),
            style: t.displayMedium,
          ),
          const SizedBox(height: Space.s),
          Kicker('${list.length} of ${UniversalAppState.maxCompare} chosen'),
        ],
      ),
    );

    if (!app.signedIn || list.isEmpty) {
      return Column(
        children: [
          const TopBar(),
          header,
          Expanded(
            child: EmptyState(
              kicker: 'Compare',
              title: app.signedIn ? 'Pick up to three universities.' : 'Sign in to compare.',
              body: 'Open any university and tap the column icon at the top. Fees, program counts and scholarships line up here.',
              action: app.signedIn
                  ? FilledButton(
                      onPressed: () => HomeShell.go(context, ShellTab.explore),
                      child: const Text('Browse universities'),
                    )
                  : FilledButton(
                      onPressed: () => Navigator.of(context).pushNamed(Routes.login),
                      child: const Text('Sign in'),
                    ),
            ),
          ),
        ],
      );
    }

    // Lowest fees get highlighted.
    int? lowest(int? Function(University) f) {
      final v = list.map(f).whereType<int>();
      return v.isEmpty ? null : v.reduce((a, b) => a < b ? a : b);
    }

    final lowUg = list.length > 1 ? lowest((u) => u.minFeeUg) : null;
    final lowMs = list.length > 1 ? lowest((u) => u.minFeeMs) : null;
    final mostPrograms = list.length > 1 ? list.map((u) => u.programCount).reduce((a, b) => a > b ? a : b) : null;

    return Column(
      children: [
        const TopBar(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: Space.xxl),
            children: [
              header,
              // Covers + names
              _Row(
                cells: [
                  for (final u in list)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: UniCover(university: u, height: 72),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => Navigator.of(context).pushNamed(Routes.university, arguments: u),
                          child: Text(u.name, style: t.titleMedium!.copyWith(fontFamily: Fonts.display), maxLines: 4),
                        ),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () => app.removeFromCompare(u.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Kicker('Remove ×', color: pal.text3),
                          ),
                        ),
                      ],
                    ),
                ],
                slots: UniversalAppState.maxCompare,
                emptySlot: _AddSlot(onTap: () => HomeShell.go(context, ShellTab.explore)),
              ),
              _Labelled(
                label: 'City',
                cells: [for (final u in list) _V(u.city.label, color: pal.cityAccent(context, u.city))],
              ),
              _Labelled(label: 'Sector', cells: [for (final u in list) _V(u.sector ?? '—')]),
              _Labelled(
                label: 'Programs listed',
                cells: [
                  for (final u in list)
                    _V('${u.programCount}', big: true, best: u.programCount == mostPrograms && u.programCount > 0),
                ],
              ),
              _Labelled(
                label: 'Lowest BS fee / semester',
                cells: [
                  for (final u in list)
                    _V(Fmt.pkrShort(u.minFeeUg), big: true, best: u.minFeeUg != null && u.minFeeUg == lowUg),
                ],
              ),
              _Labelled(
                label: 'Lowest MS fee / semester',
                cells: [
                  for (final u in list)
                    _V(Fmt.pkrShort(u.minFeeMs), big: true, best: u.minFeeMs != null && u.minFeeMs == lowMs),
                ],
              ),
              _Labelled(
                label: 'Scholarships',
                cells: [
                  for (final u in list)
                    _V(
                      (u.scholarships?.trim().isNotEmpty ?? false) ? u.scholarships!.trim() : 'Not listed',
                      small: true,
                    ),
                ],
              ),
              _Labelled(
                label: 'Location',
                cells: [
                  for (final u in list)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 36)),
                        onPressed: () => Links.open(Links.mapsFor(u)),
                        icon: const Icon(Icons.map_outlined, size: 16),
                        label: const Text('Maps'),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.gutter, Space.l, Space.gutter, 0),
                child: Text(
                  'Highlighted values are the best in this comparison. Fees are estimated per semester for the cheapest listed program.',
                  style: t.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.cells, this.slots, this.emptySlot});
  final List<Widget> cells;
  final int? slots;
  final Widget? emptySlot;

  @override
  Widget build(BuildContext context) {
    final count = slots ?? cells.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.gutter - 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: i < cells.length ? cells[i] : (emptySlot ?? const SizedBox()),
              ),
            ),
        ],
      ),
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.cells});
  final String label;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Rule(indent: Space.gutter),
          Padding(padding: const EdgeInsets.fromLTRB(Space.gutter, 10, Space.gutter, 8), child: Kicker(label)),
          _Row(cells: cells, slots: UniversalAppState.maxCompare),
        ],
      ),
    );
  }
}

class _V extends StatelessWidget {
  const _V(this.text, {this.big = false, this.small = false, this.best = false, this.color});
  final String text;
  final bool big;
  final bool small;
  final bool best;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final base = big
        ? t.headlineSmall!.copyWith(fontWeight: FontWeight.w400)
        : small
        ? t.bodySmall!.copyWith(color: pal.text2)
        : t.bodyMedium!.copyWith(color: pal.text1);
    final style = base.copyWith(color: best ? pal.accent : color ?? base.color);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: style, maxLines: small ? 6 : 2, overflow: TextOverflow.ellipsis),
        if (best)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Kicker('Best', color: pal.accent),
          ),
      ],
    );
  }
}

class _AddSlot extends StatelessWidget {
  const _AddSlot({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: pal.text4.withValues(alpha: 0.5)),
        ),
        child: Center(child: Icon(Icons.add_rounded, color: pal.text3)),
      ),
    );
  }
}
