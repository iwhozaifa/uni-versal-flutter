import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';

/// Bookmark toggle with a small spring when it flips.
class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.saved, required this.onPressed, this.onDark = false});

  final bool saved;
  final VoidCallback onPressed;

  /// Use paper-coloured icon (for placement over covers).
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    final reduced = Motion.reduced(context);
    return IconButton(
      tooltip: saved ? 'Remove from Saved' : 'Save for offline',
      onPressed: onPressed,
      icon: AnimatedSwitcher(
        duration: reduced ? Duration.zero : Motion.small,
        switchInCurve: Motion.spring,
        transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
        child: Icon(
          saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          key: ValueKey(saved),
          color: saved ? pal.accent : (onDark ? Tone.paperRaised : pal.text2),
        ),
      ),
    );
  }
}
