import 'package:material_ui/material_ui.dart';

/// Monochrome theme on the shadcn/ui zinc scale: white surfaces, near-black
/// text, zinc-100 cards with 24px corners, pill buttons and chips, no shadows.
abstract final class AppTheme {
  static const fg = Color(0xFF09090B); // zinc-950
  static const muted = Color(0xFF5C5C66); // between zinc-500 and 600: 4.5:1 or better on [subtle] too
  static const border = Color(0xFFE4E4E7); // zinc-200
  static const subtle = Color(0xFFF4F4F5); // zinc-100
  static const accent = Color(0xFF0B6E4F); // brand green: progress and met criteria
  static const dockIdle = Color(0xFFA1A1AA); // zinc-400, 7:1 on [fg]
  static const dockActive = Color(0xFF27272A); // zinc-800
  static const warn = Color(0xFF9A4A05); // almost met, or worth checking

  static final _onChip = WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : fg);

  static final light = ThemeData(
    colorScheme: const ColorScheme.light(
      primary: fg,
      onPrimary: Colors.white,
      secondary: subtle,
      onSecondary: fg,
      surface: Colors.white,
      onSurface: fg,
      onSurfaceVariant: muted,
      surfaceContainerHighest: subtle,
      outline: border,
      outlineVariant: border,
      error: Color(0xFFDC2626),
    ),
    scaffoldBackgroundColor: Colors.white,
    textTheme: const TextTheme(
      headlineMedium: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.8, height: 1.15),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleMedium: TextStyle(fontWeight: FontWeight.w600),
    ),
    dividerTheme: const DividerThemeData(color: border, space: 1, thickness: 1),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: fg, scrolledUnderElevation: 0),
    drawerTheme: const DrawerThemeData(backgroundColor: Colors.white),
    cardTheme: const CardThemeData(
      color: subtle,
      elevation: 0,
      margin: EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(side: BorderSide(color: border)),
      backgroundColor: Colors.white,
      selectedColor: fg,
      secondarySelectedColor: fg,
      showCheckmark: false,
      // Resolved per state: FilterChip ignores secondaryLabelStyle, which left black text on black.
      labelStyle: TextStyle(color: _onChip),
      secondaryLabelStyle: TextStyle(color: _onChip),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent : Colors.white),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent : muted),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: fg,
      subtitleTextStyle: TextStyle(color: muted, fontSize: 13),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: subtle,
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      // Underline (not outline) border keeps the floating label inside the grey pill; no side means no line is drawn.
      border: UnderlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(28)), borderSide: BorderSide.none),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: fg,
        side: const BorderSide(color: border),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: fg,
      shape: StadiumBorder(),
    ),
  );
}
