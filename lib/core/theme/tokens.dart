import 'package:material_ui/material_ui.dart';

/// Design tokens for Uni-versal — "a prospectus for the country".
/// Warm editorial: paper, ink, hairline rules, one accent at a time.
abstract final class Tone {
  // Light surfaces
  static const paper = Color(0xFFF3EEE4);
  static const paperRaised = Color(0xFFF9F6F0);
  static const paperSunk = Color(0xFFEAE3D6);

  // Ink scale (light theme text hierarchy)
  static const ink = Color(0xFF1C1A17);
  static const ink2 = Color(0xFF4A453D);
  static const ink3 = Color(0xFF7A7367);
  static const ink4 = Color(0xFFA9A193);

  // Dark surfaces
  static const night = Color(0xFF15140F);
  static const nightRaised = Color(0xFF1E1C17);
  static const nightSunk = Color(0xFF0F0E0B);

  // Paper scale (dark theme text hierarchy)
  static const bone = Color(0xFFECE5D6);
  static const bone2 = Color(0xFFC4BCAC);
  static const bone3 = Color(0xFF8F887B);
  static const bone4 = Color(0xFF5F594F);

  // Neutral house accent used when no city is selected.
  static const saffron = Color(0xFFB8741A);
  static const saffronDark = Color(0xFFE0A453);

  static const danger = Color(0xFFA3362A);
  static const dangerDark = Color(0xFFE27A6C);
}

abstract final class Fonts {
  static const display = 'Fraunces';
  static const body = 'InstrumentSans';
}

abstract final class Motion {
  /// power4.out — the default "settle" curve.
  static const ease = Cubic(0.16, 1, 0.3, 1);

  /// back.out — a small spring for toggles.
  static const spring = Cubic(0.34, 1.56, 0.64, 1);

  static const small = Duration(milliseconds: 250);
  static const medium = Duration(milliseconds: 420);
  static const large = Duration(milliseconds: 620);
  static const stagger = Duration(milliseconds: 50);

  /// True when the OS asks for reduced motion.
  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 40.0;
  static const xxl = 64.0;

  /// Side gutter for every screen.
  static const gutter = 20.0;
}

abstract final class Radii {
  // Editorial = mostly square; a little softness on touch targets only.
  static const card = 6.0;
  static const field = 4.0;
}
