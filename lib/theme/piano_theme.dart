import 'package:flutter/material.dart';

/// Visual identity for PIANO by EU DE — dark chrome + realistic key palette.
abstract final class PianoTheme {
  static const Color background = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF141414);
  static const Color surfaceElevated = Color(0xFF1C1C1C);
  static const Color chrome = Color(0xFF101010);
  static const Color accent = Color(0xFF4EA3F5);
  static const Color accentMuted = Color(0xFF6B7280);
  static const Color ivoryTop = Color(0xFFD8D8D8);
  static const Color ivoryBottom = Color(0xFFFFFFFF);
  static const Color ivoryPressed = Color(0xFFC5D6E8);
  static const Color keySeparator = Color(0xFF1A1A1A);
  static const Color blackFace = Color(0xFF2A2A2A);
  static const Color blackHighlight = Color(0xFF5A5A5A);
  static const Color blackSide = Color(0xFF0D0D0D);
  static const Color blackPressed = Color(0xFF3A4A5C);
  static const Color badgeText = Color(0xFF1F2933);
  static const Color miniKeyDim = Color(0xFF3A3A3A);
  static const Color miniKeyActive = Color(0xFFF5F5F5);
  static const Color miniBlackDim = Color(0xFF1A1A1A);
  static const Color miniBlackActive = Color(0xFFE8E8E8);

  /// Pastel octave badge fills — matches the reference keyboard.
  static Color octaveBadgeColor(int octave) {
    return switch (octave) {
      0 => const Color(0xFFE8D5C4),
      1 => const Color(0xFFF5D0C8),
      2 => const Color(0xFFF8E0A0),
      3 => const Color(0xFFD4E8A8),
      4 => const Color(0xFFB8E0B0), // pastel green
      5 => const Color(0xFFA8E0E0), // cyan/teal
      6 => const Color(0xFFB8C8F0), // periwinkle/blue
      7 => const Color(0xFFE0C0E8), // pink/lavender
      8 => const Color(0xFFF0C0D0),
      _ => const Color(0xFFD0D0D8),
    };
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      surface: surface,
      primary: accent,
      onPrimary: background,
      onSurface: Color(0xFFF3F4F6),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: chrome,
        elevation: 0,
        centerTitle: false,
        foregroundColor: Color(0xFFF3F4F6),
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: Color(0xFFF3F4F6),
        ),
      ),
      iconTheme: const IconThemeData(color: Color(0xFFD1D5DB)),
      dividerColor: const Color(0xFF2A2A2A),
      textTheme: const TextTheme(
        labelSmall: TextStyle(color: accentMuted, letterSpacing: 0.3),
        bodySmall: TextStyle(color: Color(0xFFE5E7EB)),
      ),
    );
  }
}
