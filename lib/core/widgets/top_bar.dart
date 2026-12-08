import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Minimal masthead used at the top of each tab: menu (or back), wordmark, actions.
/// Opens the nearest Scaffold's drawer when there is one.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.actions = const [], this.title});

  final List<Widget> actions;

  /// Replaces the wordmark with a plain title.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final scaffold = Scaffold.maybeOf(context);
    final canPop = ModalRoute.of(context)?.canPop ?? false;

    Widget lead;
    if (canPop) {
      lead = const BackButton();
    } else if (scaffold?.hasDrawer ?? false) {
      lead = IconButton(tooltip: 'Menu', icon: const Icon(Icons.menu_rounded), onPressed: scaffold!.openDrawer);
    } else {
      lead = const SizedBox(width: 48);
    }

    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            const SizedBox(width: Space.xs),
            lead,
            const SizedBox(width: Space.xs),
            Expanded(
              child: title != null
                  ? Text(title!, style: t.titleLarge, overflow: TextOverflow.ellipsis)
                  : Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Uni'),
                          TextSpan(
                            text: '—',
                            style: TextStyle(color: pal.accent),
                          ),
                          const TextSpan(text: 'versal'),
                        ],
                      ),
                      style: t.titleLarge!.copyWith(fontWeight: FontWeight.w400, letterSpacing: -0.4),
                    ),
            ),
            ...actions,
            const SizedBox(width: Space.xs),
          ],
        ),
      ),
    );
  }
}
