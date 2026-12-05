import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/tps_alternative.dart';

class AppColors {
  AppColors._();

  static const Color background = Color(0xFFF5F2EB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFECE7DC);
  static const Color border = Color(0xFFE7E1D5);

  static const Color primaryBlue = Color(0xFF1B4DFF);
  static const Color primaryBlueDark = Color(0xFF153ED1);
  static const Color primaryBlueSoft = Color(0xFFE7EEFF);
  static const Color darkPill = Color(0xFF171716);
  static const Color accentAmber = Color(0xFFE89B25);

  static const Color textPrimary = Color(0xFF171716);
  static const Color textSecondary = Color(0xFF5F5B53);
  static const Color textMuted = Color(0xFF8C867B);

  static const Color danger = Color(0xFFD93829);
  static const Color dangerSoft = Color(0xFFFDE8E6);
  static const Color warning = Color(0xFFC87A19);
  static const Color warningSoft = Color(0xFFFEF1DB);
  static const Color success = Color(0xFF177A48);
  static const Color successSoft = Color(0xFFE2F5EA);
  static const Color purpleSoft = Color(0xFFECE9FE);
  static const Color purple = Color(0xFF5538D9);

  static const List<Color> criteriaColors = [
    Color(0xFF1B4DFF),
    Color(0xFF9AB4FF),
    Color(0xFFE89B25),
    Color(0xFFF4CE7D),
  ];

  static Color statusBg(FillStatus status) {
    switch (status) {
      case FillStatus.kritis:
        return dangerSoft;
      case FillStatus.tinggi:
        return warningSoft;
      case FillStatus.normal:
        return primaryBlueSoft;
    }
  }

  static Color statusFg(FillStatus status) {
    switch (status) {
      case FillStatus.kritis:
        return danger;
      case FillStatus.tinggi:
        return warning;
      case FillStatus.normal:
        return primaryBlue;
    }
  }
}

class AppTheme {
  AppTheme._();

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle mono({
    double size = 14,
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.textPrimary,
    double? letterSpacing,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing ?? -0.3,
      fontFeatures: tabular,
    );
  }

  static List<BoxShadow> get softShadow => const [
        BoxShadow(
          color: Color(0x0A1A1814),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ];

  static ThemeData get lightTheme {
    final defaultFamily = GoogleFonts.plusJakartaSans().fontFamily;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: defaultFamily,
    );
    TextStyle jakarta({FontWeight weight = FontWeight.w500, double? size}) =>
        GoogleFonts.plusJakartaSans(
          fontWeight: weight,
          fontSize: size,
          color: AppColors.textPrimary,
        );

    final jakartaText = TextTheme(
      displayLarge: jakarta(weight: FontWeight.w800, size: 42),
      displayMedium: jakarta(weight: FontWeight.w800, size: 34),
      displaySmall: jakarta(weight: FontWeight.w800, size: 28),
      headlineLarge: jakarta(weight: FontWeight.w800, size: 26),
      headlineMedium: jakarta(weight: FontWeight.w800, size: 22),
      headlineSmall: jakarta(weight: FontWeight.w700, size: 19),
      titleLarge: jakarta(weight: FontWeight.w700, size: 17),
      titleMedium: jakarta(weight: FontWeight.w600, size: 15),
      titleSmall: jakarta(weight: FontWeight.w600, size: 13.5),
      bodyLarge: jakarta(weight: FontWeight.w500, size: 15),
      bodyMedium: jakarta(weight: FontWeight.w500, size: 14),
      bodySmall: jakarta(weight: FontWeight.w500, size: 12.5),
      labelLarge: jakarta(weight: FontWeight.w700, size: 13.5),
      labelMedium: jakarta(weight: FontWeight.w600, size: 12),
      labelSmall: jakarta(weight: FontWeight.w600, size: 11),
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryBlue,
      brightness: Brightness.light,
      primary: AppColors.primaryBlue,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    return base.copyWith(
      colorScheme: scheme,
      textTheme: jakartaText,
      scaffoldBackgroundColor: AppColors.background,
      dividerColor: AppColors.border,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.border, width: 0.7),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppColors.primaryBlue, width: 1.5),
        ),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13.5,
        ),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primaryBlue,
        inactiveTrackColor: AppColors.surfaceSoft,
        thumbColor: AppColors.primaryBlue,
        overlayColor: AppColors.primaryBlue.withValues(alpha: 0.12),
        trackHeight: 5,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
