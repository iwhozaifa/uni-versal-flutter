import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'city_palette.dart';
import 'tokens.dart';

/// Extra colours the editorial design needs beyond ColorScheme.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.text1,
    required this.text2,
    required this.text3,
    required this.text4,
    required this.rule,
    required this.raised,
    required this.sunk,
    required this.accent,
    required this.city,
  });

  final Color text1, text2, text3, text4;

  /// Hairline rule colour.
  final Color rule;
  final Color raised, sunk;
  final Color accent;

  /// City the accent comes from (null = house saffron).
  final City? city;

  static Palette of(BuildContext context) => Theme.of(context).extension<Palette>()!;

  /// Accent for a specific city in the current brightness.
  Color cityAccent(BuildContext context, City c) => c.accent(Theme.of(context).brightness);
  Color cityWash(BuildContext context, City c) => c.wash(Theme.of(context).brightness);

  @override
  Palette copyWith({Color? accent}) => Palette(
    text1: text1,
    text2: text2,
    text3: text3,
    text4: text4,
    rule: rule,
    raised: raised,
    sunk: sunk,
    accent: accent ?? this.accent,
    city: city,
  );

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    return Palette(
      text1: Color.lerp(text1, other.text1, t)!,
      text2: Color.lerp(text2, other.text2, t)!,
      text3: Color.lerp(text3, other.text3, t)!,
      text4: Color.lerp(text4, other.text4, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      sunk: Color.lerp(sunk, other.sunk, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      city: t < 0.5 ? city : other.city,
    );
  }
}

abstract final class AppTheme {
  static ThemeData build(Brightness b, {City? city}) {
    final light = b == Brightness.light;
    final bg = light ? Tone.paper : Tone.night;
    final raised = light ? Tone.paperRaised : Tone.nightRaised;
    final sunk = light ? Tone.paperSunk : Tone.nightSunk;
    final t1 = light ? Tone.ink : Tone.bone;
    final t2 = light ? Tone.ink2 : Tone.bone2;
    final t3 = light ? Tone.ink3 : Tone.bone3;
    final t4 = light ? Tone.ink4 : Tone.bone4;
    final rule = t1.withValues(alpha: light ? 0.10 : 0.12);
    final accent = city?.accent(b) ?? (light ? Tone.saffron : Tone.saffronDark);
    final onAccent = light ? Tone.paperRaised : Tone.night;
    final danger = light ? Tone.danger : Tone.dangerDark;

    final scheme = ColorScheme(
      brightness: b,
      primary: accent,
      onPrimary: onAccent,
      secondary: t1,
      onSecondary: bg,
      error: danger,
      onError: onAccent,
      surface: bg,
      onSurface: t1,
      onSurfaceVariant: t2,
      surfaceContainerLowest: raised,
      surfaceContainerLow: raised,
      surfaceContainer: raised,
      surfaceContainerHigh: sunk,
      surfaceContainerHighest: sunk,
      outline: t4,
      outlineVariant: rule,
    );

    final text = TextTheme(
      // Oversized editorial display.
      displayLarge: _d(60, FontWeight.w300, t1, h: 0.95, ls: -2.0),
      displayMedium: _d(46, FontWeight.w300, t1, h: 0.98, ls: -1.4),
      displaySmall: _d(36, FontWeight.w400, t1, h: 1.02, ls: -0.9),
      headlineLarge: _d(30, FontWeight.w400, t1, h: 1.08, ls: -0.6),
      headlineMedium: _d(25, FontWeight.w400, t1, h: 1.12, ls: -0.4),
      headlineSmall: _d(21, FontWeight.w600, t1, h: 1.18, ls: -0.2),
      titleLarge: _d(19, FontWeight.w600, t1, h: 1.2, ls: -0.2),
      titleMedium: _b(16, FontWeight.w600, t1, h: 1.3, ls: -0.1),
      titleSmall: _b(14, FontWeight.w600, t1, h: 1.3),
      bodyLarge: _b(16.5, FontWeight.w400, t1, h: 1.55, ls: -0.1),
      bodyMedium: _b(14.5, FontWeight.w400, t2, h: 1.5),
      bodySmall: _b(12.5, FontWeight.w400, t3, h: 1.45),
      labelLarge: _b(14, FontWeight.w600, t1, ls: 0.1),
      labelMedium: _b(11.5, FontWeight.w600, t2, ls: 1.4),
      labelSmall: _b(10.5, FontWeight.w600, t3, ls: 1.6),
    );

    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.field),
      borderSide: BorderSide(color: rule),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      fontFamily: Fonts.body,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: DividerThemeData(color: rule, thickness: 1, space: 1),
      extensions: [
        Palette(
          text1: t1,
          text2: t2,
          text3: t3,
          text4: t4,
          rule: rule,
          raised: raised,
          sunk: sunk,
          accent: accent,
          city: city,
        ),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: t1,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _d(20, FontWeight.w400, t1, ls: -0.3),
        systemOverlayStyle: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accent.withValues(alpha: 0.14),
        height: 66,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? accent : t3, size: 22),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => _b(11, FontWeight.w600, s.contains(WidgetState.selected) ? t1 : t3, ls: 0.4),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(),
        width: 312,
      ),
      cardTheme: CardThemeData(
        color: raised,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(color: rule),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: raised,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        labelStyle: _b(14, FontWeight.w500, t3),
        floatingLabelStyle: _b(13, FontWeight.w600, accent, ls: 0.2),
        hintStyle: _b(15, FontWeight.w400, t4),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(borderSide: BorderSide(color: accent, width: 1.4)),
        errorBorder: fieldBorder.copyWith(borderSide: BorderSide(color: danger)),
        focusedErrorBorder: fieldBorder.copyWith(borderSide: BorderSide(color: danger, width: 1.4)),
        errorStyle: _b(12, FontWeight.w500, danger),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t1,
          foregroundColor: bg,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          textStyle: _b(15, FontWeight.w600, bg, ls: 0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.field)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t1,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: t1.withValues(alpha: 0.25)),
          textStyle: _b(14, FontWeight.w600, t1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.field)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent, textStyle: _b(14, FontWeight.w600, accent)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: t1,
        side: BorderSide(color: t1.withValues(alpha: 0.18)),
        labelStyle: _b(13, FontWeight.w500, t1),
        secondaryLabelStyle: _b(13, FontWeight.w600, bg),
        checkmarkColor: bg,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: rule,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.12),
        trackHeight: 2,
        rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 9),
        valueIndicatorTextStyle: _b(12, FontWeight.w600, onAccent),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t1,
        contentTextStyle: _b(14, FontWeight.w500, bg),
        actionTextColor: light ? Tone.saffronDark : Tone.saffron,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.field)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: raised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
        titleTextStyle: _d(22, FontWeight.w400, t1, ls: -0.3),
        contentTextStyle: _b(15, FontWeight.w400, t2, h: 1.5),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: t4,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: t1,
        unselectedLabelColor: t3,
        indicatorColor: accent,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: rule,
        labelStyle: _b(14, FontWeight.w600, t1, ls: 0.2),
        unselectedLabelStyle: _b(14, FontWeight.w500, t3, ls: 0.2),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: raised,
        surfaceTintColor: Colors.transparent,
        headerHeadlineStyle: _d(30, FontWeight.w400, t1),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? onAccent : t3),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent : sunk),
        trackOutlineColor: WidgetStateProperty.all(rule),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent, linearTrackColor: rule),
      listTileTheme: ListTileThemeData(
        iconColor: t2,
        textColor: t1,
        titleTextStyle: _b(15.5, FontWeight.w500, t1),
        subtitleTextStyle: _b(13, FontWeight.w400, t3),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: _EditorialTransitions()}),
    );
  }

  static TextStyle _d(double size, FontWeight w, Color c, {double? h, double ls = 0}) =>
      TextStyle(fontFamily: Fonts.display, fontSize: size, fontWeight: w, color: c, height: h, letterSpacing: ls);

  static TextStyle _b(double size, FontWeight w, Color c, {double? h, double ls = 0}) => TextStyle(
    fontFamily: Fonts.body,
    fontSize: size,
    fontWeight: w,
    color: c,
    height: h,
    letterSpacing: ls,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// Fade + short rise on the power4.out curve. Reduced motion → plain fade.
class _EditorialTransitions extends PageTransitionsBuilder {
  const _EditorialTransitions();

  @override
  Duration get transitionDuration => Motion.medium;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Motion.ease, reverseCurve: Curves.easeIn);
    if (Motion.reduced(context)) {
      return FadeTransition(opacity: curved, child: child);
    }
    final outgoing = CurvedAnimation(parent: secondaryAnimation, curve: Motion.ease);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.035), end: Offset.zero).animate(curved),
        child: FadeTransition(opacity: Tween(begin: 1.0, end: 0.6).animate(outgoing), child: child),
      ),
    );
  }
}
