import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Uppercase micro-label with wide tracking: "HEC RECOGNISED · 42".
class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, this.color, this.dot = false});

  final String text;
  final Color? color;

  /// Leading accent dot.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    final style = Theme.of(context).textTheme.labelSmall!.copyWith(color: color ?? pal.text3);
    final label = Text(text.toUpperCase(), style: style, overflow: TextOverflow.ellipsis);
    if (!dot) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color ?? pal.accent, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Flexible(child: label),
      ],
    );
  }
}

/// Hairline rule.
class Rule extends StatelessWidget {
  const Rule({super.key, this.indent = 0, this.strong = false});
  final double indent;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    return Container(
      margin: EdgeInsets.symmetric(horizontal: indent),
      height: strong ? 1.5 : 1,
      color: strong ? pal.text1 : pal.rule,
    );
  }
}

/// Section heading: kicker on top, serif title, optional trailing action.
class SectionHead extends StatelessWidget {
  const SectionHead({super.key, required this.kicker, required this.title, this.trailing});

  final String kicker;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Kicker(kicker),
              const SizedBox(height: 6),
              Text(title, style: t.headlineMedium),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Small outlined tag: "BS", "Public", "Pending".
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color, this.filled = false});

  final String text;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    final c = color ?? pal.text2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? c : Colors.transparent,
        border: Border.all(color: filled ? c : c.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall!.copyWith(
          color: filled ? Theme.of(context).scaffoldBackgroundColor : c,
          letterSpacing: 1.1,
          fontSize: 9.5,
          height: 1.2,
        ),
      ),
    );
  }
}

/// A big serif number with a small label beneath — used for stats.
class Figure extends StatelessWidget {
  const Figure({super.key, required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Right gutter so neighbouring figures in a Row never touch.
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: t.displaySmall!.copyWith(color: color, fontFeatures: const [FontFeature.liningFigures()]),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Kicker(label),
      ],
    );
  }
}

/// Fades + lifts a child in once, staggered by [index]. Respects reduced motion.
class StaggerIn extends StatefulWidget {
  const StaggerIn({super.key, required this.index, required this.child, this.offset = 22});

  final int index;
  final Widget child;
  final double offset;

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.large);
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Motion.ease);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isDismissed && !_c.isAnimating) {
      if (Motion.reduced(context)) {
        _c.value = 1;
      } else {
        // Cap the delay so long lists don't feel sluggish.
        final delay = Motion.stagger * widget.index.clamp(0, 8);
        Future.delayed(delay, () {
          if (mounted) _c.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (context, child) => Opacity(
        opacity: _a.value,
        child: Transform.translate(offset: Offset(0, (1 - _a.value) * widget.offset), child: child),
      ),
      child: widget.child,
    );
  }
}

/// Quiet placeholder block for loading states (no shimmer, just a slow breathe).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height = 16, this.width, this.radius = 3});
  final double height;
  final double? width;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!Motion.reduced(context) && !_c.isAnimating) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: Color.lerp(pal.sunk, pal.rule, _c.value * 0.6),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}
