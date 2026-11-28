import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../data_backend/models/university.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';

/// The visual at the top of a university card / detail page.
/// Uses the crawled image when present (framed like a plate), otherwise a
/// generated typographic cover: initials set in Fraunces on a city-tinted
/// wash with a faint tile pattern.
class UniCover extends StatelessWidget {
  const UniCover({super.key, required this.university, this.height = 132, this.large = false, this.hero = false});

  final University university;
  final double height;

  /// Detail-page variant: bigger initials, more pattern.
  final bool large;

  /// Fly between list and detail. Only enable where the tag is unique on screen.
  final bool hero;

  static String heroTag(String id) => 'cover-$id';

  @override
  Widget build(BuildContext context) {
    final url = university.imageUrl;
    final generated = _GeneratedCover(university: university, large: large);
    final cover = SizedBox(
      height: height,
      width: double.infinity,
      child: url == null || url.isEmpty
          ? generated
          : Stack(
              fit: StackFit.expand,
              children: [
                generated,
                CachedNetworkImage(
                  imageUrl: url,
                  fadeInDuration: Motion.small,
                  imageBuilder: (context, img) => _Plate(university: university, image: img, large: large),
                  placeholder: (_, _) => const SizedBox.shrink(),
                  errorWidget: (_, _, _) => const SizedBox.shrink(),
                ),
              ],
            ),
    );
    return hero ? Hero(tag: heroTag(university.id), child: cover) : cover;
  }
}

class _Plate extends StatelessWidget {
  const _Plate({required this.university, required this.image, required this.large});
  final University university;
  final ImageProvider image;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final wash = Palette.of(context).cityWash(context, university.city);
    return Container(
      color: wash,
      padding: EdgeInsets.all(large ? 36 : 20),
      child: Center(
        child: Container(
          padding: EdgeInsets.all(large ? 18 : 10),
          decoration: BoxDecoration(
            color: Tone.paperRaised,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [BoxShadow(color: Tone.ink.withValues(alpha: 0.08), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: Image(image: image, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class _GeneratedCover extends StatelessWidget {
  const _GeneratedCover({required this.university, required this.large});
  final University university;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    final accent = pal.cityAccent(context, university.city);
    final wash = pal.cityWash(context, university.city);
    final t = Theme.of(context).textTheme;
    // Deterministic variation per university so covers don't all look the same.
    final seed = university.name.codeUnits.fold<int>(7, (a, b) => (a * 31 + b) & 0x7fffffff);

    return ClipRect(
      child: CustomPaint(
        painter: _TilePainter(color: accent.withValues(alpha: 0.11), seed: seed, dense: large, bg: wash),
        child: Container(
          padding: EdgeInsets.fromLTRB(large ? 24 : 16, 12, large ? 24 : 16, large ? 18 : 10),
          alignment: Alignment.bottomLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    university.initials,
                    style: t.displayLarge!.copyWith(
                      fontSize: large ? 112 : 68,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w300,
                      color: accent,
                      height: 0.9,
                      letterSpacing: -3,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                university.city.code,
                style: t.labelSmall!.copyWith(color: accent.withValues(alpha: 0.8), letterSpacing: 2.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Faint repeating eight-point star tile — a nod to Mughal and Multani tilework.
class _TilePainter extends CustomPainter {
  _TilePainter({required this.color, required this.seed, required this.dense, required this.bg});

  final Color color;
  final int seed;
  final bool dense;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    final cell = dense ? 46.0 : 38.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final shift = (seed % 100) / 100 * cell;
    for (var y = -cell; y < size.height + cell; y += cell) {
      for (var x = -cell + shift; x < size.width + cell; x += cell) {
        _star(canvas, Offset(x, y), cell * 0.34, paint);
      }
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    // Two overlapping squares = eight-point star (khatam).
    for (final rot in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = rot + i * math.pi / 2 + math.pi / 4;
        final pt = c + Offset(math.cos(a), math.sin(a)) * r;
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_TilePainter old) => old.color != color || old.bg != bg || old.seed != seed || old.dense != dense;
}
