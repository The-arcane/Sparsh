import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Sparsh 3.0 — "Obsidian Pulse" (Dark) & "Swiss Paper" (Light)
/// Machined monochrome surfaces + Electric Signal Orange (#FF5A1F) + Neon Mint (#00D68F) + Signal Crimson (#FF2E54).
class SparshTheme {
  // Obsidian Pulse (Dark)
  static const Color bgDark = Color(0xFF060609);
  static const Color surfaceDark = Color(0xFF111117);
  static const Color surfaceElevatedDark = Color(0xFF1A1A23);
  static const Color borderDark = Color(0xFF262633);
  static const Color signalOrange = Color(0xFFFF5A1F);
  static const Color signalCrimson = Color(0xFFFF2E54);
  static const Color signalMint = Color(0xFF00D68F);
  static const Color signalCyan = Color(0xFF00C2FF);
  static const Color textPrimaryDark = Color(0xFFFAFAFC);
  static const Color textSecondaryDark = Color(0xFF9898A8);

  // Swiss Paper (Light)
  static const Color bgLight = Color(0xFFF5F4F0);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceElevatedLight = Color(0xFFECEAE3);
  static const Color borderLight = Color(0xFFE0DDD4);
  static const Color signalOrangeLight = Color(0xFFE0430A);
  static const Color signalCrimsonLight = Color(0xFFD91E45);
  static const Color signalMintLight = Color(0xFF009E69);
  static const Color textPrimaryLight = Color(0xFF111114);
  static const Color textSecondaryLight = Color(0xFF5D5D69);

  // Backward-compatible aliases for Expert screens
  static const Color bg = bgDark;
  static const Color surface = surfaceDark;
  static const Color surfaceElevated = surfaceElevatedDark;
  static const Color border = borderDark;
  static const Color primaryAmber = signalOrange;
  static const Color urgentCoral = signalCrimson;
  static const Color textPrimary = textPrimaryDark;
  static const Color textSecondary = textSecondaryDark;

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: signalOrange,
      onPrimary: Colors.white,
      secondary: signalMint,
      onSecondary: Color(0xFF041A12),
      tertiary: signalCyan,
      error: signalCrimson,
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
      primary: signalOrangeLight,
      onPrimary: Colors.white,
      secondary: signalMintLight,
      onSecondary: Colors.white,
      tertiary: Color(0xFF0284C7),
      error: signalCrimsonLight,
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
          letterSpacing: -0.8,
          color: textPrimary,
          height: 1.12,
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 15, color: textPrimary, height: 1.42),
        bodyMedium: TextStyle(fontSize: 13.5, color: textSecondary, height: 1.38),
        labelLarge: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent)
            : SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return scheme.primary;
            return cardBg;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return textPrimary;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: borderColor)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        selectedColor: scheme.primary.withValues(alpha: 0.16),
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textPrimary),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1),
    );
  }
}
