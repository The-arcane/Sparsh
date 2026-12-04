import 'package:flutter/material.dart';

class SparshColors {
  // Dark theme — Tactile Minimalism
  static const darkBg = Color(0xFF0E0F12);
  static const darkSurface = Color(0xFF17191F);
  static const darkElevated = Color(0xFF1F222A);
  static const darkHairline = Color(0xFF2B303B);
  static const darkText = Color(0xFFF2EFE9);
  static const darkMuted = Color(0xFFA7A49D);
  static const darkAmber = Color(0xFFFFB547);
  static const darkUrgent = Color(0xFFFF5A5F);
  static const darkOk = Color(0xFF4ADE80);

  // Light theme — High-contrast warm neutral
  static const lightBg = Color(0xFFF7F5F0);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightElevated = Color(0xFFEEEAE1);
  static const lightHairline = Color(0xFFD6D0C4);
  static const lightText = Color(0xFF141518);
  static const lightMuted = Color(0xFF55524B);
  static const lightAmber = Color(0xFFB36200);
  static const lightUrgent = Color(0xFFC81E2B);
  static const lightOk = Color(0xFF15803D);
}

class SparshTheme {
  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        bg: SparshColors.darkBg,
        surface: SparshColors.darkSurface,
        elevated: SparshColors.darkElevated,
        hairline: SparshColors.darkHairline,
        text: SparshColors.darkText,
        muted: SparshColors.darkMuted,
        amber: SparshColors.darkAmber,
        onAmber: SparshColors.darkBg,
        urgent: SparshColors.darkUrgent,
      );

  static ThemeData light() => _build(
        brightness: Brightness.light,
        bg: SparshColors.lightBg,
        surface: SparshColors.lightSurface,
        elevated: SparshColors.lightElevated,
        hairline: SparshColors.lightHairline,
        text: SparshColors.lightText,
        muted: SparshColors.lightMuted,
        amber: SparshColors.lightAmber,
        onAmber: Colors.white,
        urgent: SparshColors.lightUrgent,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color bg,
    required Color surface,
    required Color elevated,
    required Color hairline,
    required Color text,
    required Color muted,
    required Color amber,
    required Color onAmber,
    required Color urgent,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: amber,
      onPrimary: onAmber,
      secondary: amber,
      onSecondary: onAmber,
      error: urgent,
      onError: Colors.white,
      surface: surface,
      onSurface: text,
      surfaceContainerHighest: elevated,
      outline: hairline,
      outlineVariant: hairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      dividerColor: hairline,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: hairline, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(color: hairline, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: elevated,
        selectedColor: amber.withValues(alpha: 0.22),
        side: BorderSide(color: hairline),
        labelStyle: TextStyle(color: text, fontSize: 14, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: amber.withValues(alpha: 0.18),
        elevation: 0,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? amber : muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? amber : muted, size: 24);
        }),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: text,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          height: 1.15,
        ),
        titleLarge: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: text,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: text, fontSize: 16, height: 1.45),
        bodyMedium: TextStyle(color: muted, fontSize: 14, height: 1.45),
        labelLarge: TextStyle(
          color: text,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
