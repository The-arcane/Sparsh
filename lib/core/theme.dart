import 'package:flutter/material.dart';

/// Sparsh 2.0 — Aurora Glass Design System (Night Aurora Dark + Sunrise Light)
class SparshTheme {
  // Night Aurora (Dark)
  static const Color bgDark = Color(0xFF070913);
  static const Color surfaceDark = Color(0xFF111526);
  static const Color surfaceElevatedDark = Color(0xFF1A2038);
  static const Color borderDark = Color(0xFF283152);
  static const Color primaryAmber = Color(0xFFFFB020);
  static const Color urgentCoral = Color(0xFFFF4D6D);
  static const Color auroraViolet = Color(0xFF8B5CF6);
  static const Color auroraTeal = Color(0xFF2DD4BF);
  static const Color textPrimaryDark = Color(0xFFF6F7FB);
  static const Color textSecondaryDark = Color(0xFFA7B0C6);

  // Sunrise (Light)
  static const Color bgLight = Color(0xFFFAF6F0);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceElevatedLight = Color(0xFFF3ECE1);
  static const Color borderLight = Color(0xFFE5DAC8);
  static const Color primaryAmberLight = Color(0xFFC26B00);
  static const Color urgentCoralLight = Color(0xFFD9264B);
  static const Color textPrimaryLight = Color(0xFF17161C);
  static const Color textSecondaryLight = Color(0xFF5A5866);

  // Backward-compatible aliases for Expert screens
  static const Color bg = bgDark;
  static const Color surface = surfaceDark;
  static const Color surfaceElevated = surfaceElevatedDark;
  static const Color border = borderDark;
  static const Color textPrimary = textPrimaryDark;
  static const Color textSecondary = textSecondaryDark;

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: primaryAmber,
      onPrimary: Color(0xFF140D02),
      secondary: auroraViolet,
      onSecondary: Colors.white,
      tertiary: auroraTeal,
      error: urgentCoral,
      onError: Colors.white,
      surface: surfaceDark,
      onSurface: textPrimaryDark,
      surfaceContainerHighest: surfaceElevatedDark,
      outline: borderDark,
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: bgDark,
      cardBg: surfaceDark,
      borderColor: borderDark,
      textPrimary: textPrimaryDark,
      textSecondary: textSecondaryDark,
      isDark: true,
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: primaryAmberLight,
      onPrimary: Colors.white,
      secondary: Color(0xFF6D28D9),
      onSecondary: Colors.white,
      tertiary: Color(0xFF0F766E),
      error: urgentCoralLight,
      onError: Colors.white,
      surface: surfaceLight,
      onSurface: textPrimaryLight,
      surfaceContainerHighest: surfaceElevatedLight,
      outline: borderLight,
    );
    return _buildTheme(
      scheme: scheme,
      scaffoldBg: bgLight,
      cardBg: surfaceLight,
      borderColor: borderLight,
      textPrimary: textPrimaryLight,
      textSecondary: textSecondaryLight,
      isDark: false,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color cardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDark,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: scheme,
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: textPrimary,
          height: 1.15,
        ),
        headlineSmall: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 15.5, color: textPrimary, height: 1.45),
        bodyMedium: TextStyle(fontSize: 13.5, color: textSecondary, height: 1.42),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg.withValues(alpha: isDark ? 0.78 : 0.88),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderColor.withValues(alpha: isDark ? 0.65 : 0.85)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.7 : 0.9),
        selectedColor: scheme.primary.withValues(alpha: 0.22),
        side: BorderSide(color: borderColor.withValues(alpha: 0.6)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textPrimary),
      ),
      dividerTheme: DividerThemeData(color: borderColor.withValues(alpha: 0.5), thickness: 1),
    );
  }
}
