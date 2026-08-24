import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'palette.dart';

/// SCSS theme: type-as-hero (Space Grotesk display + Inter body), chunky
/// rounded surfaces, deep-green + electric-lime, tuned for light and dark.
class AppTheme {
  AppTheme._();

  // Kept for backwards-compatible references.
  static const Color seed = Palette.green;
  static const Color danger = Palette.danger;

  static ThemeData light() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: Palette.green,
      brightness: Brightness.light,
    ).copyWith(
      primary: Palette.green,
      secondary: Palette.limeDim,
      error: Palette.danger,
      surface: Palette.cream,
      surfaceContainerLowest: Palette.card,
      onSurface: Palette.ink,
    );
    return _base(scheme, Brightness.light);
  }

  static ThemeData dark() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: Palette.green,
      brightness: Brightness.dark,
    ).copyWith(
      primary: Palette.lime,
      onPrimary: Palette.greenBlack,
      secondary: Palette.lime,
      error: Palette.danger,
      surface: Palette.greenBlack,
      surfaceContainerLowest: Palette.cardDark,
      onSurface: const Color(0xFFEAF3EC),
    );
    return _base(scheme, Brightness.dark);
  }

  static ThemeData _base(ColorScheme scheme, Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    final TextTheme text = _textTheme(
      ThemeData(brightness: brightness).textTheme,
      scheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      splashColor: Palette.limeDim.withValues(alpha: 0.14),
      highlightColor: Palette.limeDim.withValues(alpha: 0.08),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: dark ? Palette.cardDark : Palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: dark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE7E6DC),
          ),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: _inputBorder(scheme.outlineVariant),
        enabledBorder: _inputBorder(
            dark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE1E0D5)),
        focusedBorder: _inputBorder(scheme.primary, width: 2),
        errorBorder: _inputBorder(scheme.error),
        focusedErrorBorder: _inputBorder(scheme.error, width: 2),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: dark ? Palette.greenBlack : Colors.white,
          minimumSize: const Size.fromHeight(56),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(
            color: dark ? Colors.white.withValues(alpha: 0.16) : const Color(0xFFD9D8CC),
          ),
          minimumSize: const Size.fromHeight(52),
          textStyle: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? Palette.cardDark : Palette.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1.4}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static TextTheme _textTheme(TextTheme base, Color color) {
    final TextTheme body = GoogleFonts.interTextTheme(base).apply(
      bodyColor: color,
      displayColor: color,
    );
    TextStyle display(TextStyle? s, {double? size, FontWeight w = FontWeight.w700}) =>
        GoogleFonts.spaceGrotesk(
          textStyle: s,
          fontWeight: w,
          fontSize: size,
          letterSpacing: -0.5,
          color: color,
        );
    return body.copyWith(
      displayLarge: display(body.displayLarge),
      displayMedium: display(body.displayMedium),
      displaySmall: display(body.displaySmall),
      headlineLarge: display(body.headlineLarge, w: FontWeight.w800),
      headlineMedium: display(body.headlineMedium, w: FontWeight.w700),
      headlineSmall: display(body.headlineSmall, w: FontWeight.w700),
      titleLarge: display(body.titleLarge, w: FontWeight.w700),
    );
  }
}
