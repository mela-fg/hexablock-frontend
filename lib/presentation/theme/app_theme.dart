import 'package:flutter/material.dart';

/// Official HexaBlock Suite Synthwave / Neon Arcade color palette.
abstract final class AppPalette {
  static const Color deepNavy = Color(0xFF101426);
  static const Color midnightPurple = Color(0xFF130F2D);
  static const Color hotPink = Color(0xFFFF4FD8);
  static const Color electricCyan = Color(0xFF33E7FF);
  static const Color laserPurple = Color(0xFF8B5CFF);
  static const Color arcadeBlue = Color(0xFF3B82F6);
  static const Color neonYellow = Color(0xFFFFE45E);
  static const Color softWhite = Color(0xFFF4F7FF);

  // Semantic UI and board surface tokens derived from the core palette.
  static const Color surfaceCard = Color(0xFF1A153A);
  static const Color emptyHexFill = Color(0xFF1B1838);
  static const Color emptyHexBorder = Color(0xFF3E3670);
  static const Color boardBackdrop = Color(0xFF130F2D);
  static const Color invalidGhost = Color(0xFFFF4D6D);
  static const Color neonMint = Color(0xFF2EE59D);

  /// Returns the signature neon accent color for a HexaBlock variant ID.
  static Color variantAccent(String gameId) => switch (gameId) {
        'hexa-lines' => hotPink,
        'hexa-fit' => neonYellow,
        'hexa-sort' => electricCyan,
        'hexa-merge' => laserPurple,
        _ => hotPink,
      };
}

/// Centralized Material 3 Synthwave / Neon Arcade theme shared across screens.
abstract final class AppTheme {
  static ThemeData darkSynthwave() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppPalette.hotPink,
      onPrimary: AppPalette.deepNavy,
      secondary: AppPalette.electricCyan,
      onSecondary: AppPalette.deepNavy,
      tertiary: AppPalette.neonYellow,
      onTertiary: AppPalette.deepNavy,
      error: AppPalette.invalidGhost,
      onError: AppPalette.softWhite,
      surface: AppPalette.midnightPurple,
      onSurface: AppPalette.softWhite,
      surfaceContainerHighest: AppPalette.surfaceCard,
      outline: AppPalette.laserPurple,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppPalette.deepNavy,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppPalette.midnightPurple,
        foregroundColor: AppPalette.softWhite,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: AppPalette.laserPurple.withValues(alpha: 0.4),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppPalette.midnightPurple,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: AppPalette.electricCyan.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppPalette.softWhite,
          backgroundColor: AppPalette.surfaceCard,
          side: BorderSide(
            color: AppPalette.laserPurple.withValues(alpha: 0.7),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.hotPink,
          foregroundColor: AppPalette.deepNavy,
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppPalette.deepNavy;
            }
            return AppPalette.softWhite;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppPalette.electricCyan;
            }
            return AppPalette.midnightPurple;
          }),
          side: WidgetStatePropertyAll(
            BorderSide(color: AppPalette.laserPurple.withValues(alpha: 0.6)),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppPalette.hotPink;
          }
          return AppPalette.softWhite;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppPalette.hotPink.withValues(alpha: 0.35);
          }
          return AppPalette.emptyHexFill;
        }),
      ),
      dividerTheme: DividerThemeData(
        color: AppPalette.laserPurple.withValues(alpha: 0.25),
      ),
    );
  }
}
