import 'package:flutter/material.dart';

/// SCSS colour tokens. Deep-green trust anchor + an electric-lime Gen-Z pop,
/// warm cream light surfaces and a near-black green for dark mode, plus a set
/// of playful accents for category tiles.
class Palette {
  Palette._();

  // Brand
  static const Color green = Color(0xFF134E3A);
  static const Color greenBright = Color(0xFF1F7A55);
  static const Color greenBlack = Color(0xFF0B1512); // dark-mode ground

  // The pop
  static const Color lime = Color(0xFFC8FF3D);
  static const Color limeDim = Color(0xFF9BE04A);

  // Surfaces
  static const Color cream = Color(0xFFF5F4EC); // light-mode ground
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF14201B);
  static const Color ink = Color(0xFF0E1A15); // near-black text on light

  // Signal
  static const Color danger = Color(0xFFFF4D4F);
  static const Color amber = Color(0xFFFFB020);
  static const Color sky = Color(0xFF4DA3FF);
  static const Color violet = Color(0xFF7C6CFF);
  static const Color coral = Color(0xFFFF6B6B);
  static const Color teal = Color(0xFF16C5A6);

  /// Vibrant accent per crime category (used for tiles/pins).
  static Color forCategory(String category) {
    switch (category) {
      case 'Theft':
        return violet;
      case 'Assault':
        return danger;
      case 'Harassment':
        return coral;
      case 'Vandalism':
        return amber;
      case 'Burglary':
        return const Color(0xFF8B5CF6);
      case 'Trespassing':
        return sky;
      case 'Suspicious Activity':
        return const Color(0xFFEC4899);
      case 'Fire / Safety Hazard':
        return const Color(0xFFF97316);
      case 'Medical Emergency':
        return teal;
      default:
        return greenBright;
    }
  }

  static const LinearGradient greenGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF0F3A2C), Color(0xFF1F7A55)],
  );

  static const LinearGradient limeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFFC8FF3D), Color(0xFF9BE04A)],
  );

  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFFFF6B6B), Color(0xFFE11D48)],
  );
}
