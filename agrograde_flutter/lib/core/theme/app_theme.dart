import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ──────────────────────────────────────────────
// Brand Colours
// ──────────────────────────────────────────────
class AppColors {
  // Primary green palette
  static const forest = Color(0xFF1B4332);
  static const mint = Color(0xFFD8F3DC);
  static const mintLight = Color(0xFFE9F5EC);

  // Neutral
  static const slate = Color(0xFF2D3142);
  static const surface = Color(0xFFF4F6F8);
  static const border = Color(0xFFE5E9EC);
  static const white = Color(0xFFFFFFFF);

  // Semantic
  static const success = Color(0xFF10B981);
  static const successLight = Color(0xFFD1FAE5);
  static const warning = Color(0xFFF59E0B);
  static const warningLight = Color(0xFFFEF3C7);
  static const error = Color(0xFFEF4444);
  static const errorLight = Color(0xFFFEE2E2);

  // Admin specific
  static const adminBg = Color(0xFFF3F4F6);
  static const adminSurface = Color(0xFFFFFFFF);
  static const adminBorder = Color(0xFFE5E7EB);
  static const adminText = Color(0xFF1F2937);
  static const adminTextMuted = Color(0xFF6B7280);
  static const adminTextFaint = Color(0xFF9CA3AF);

  // Chart colours
  static const chartBlue = Color(0xFF2196F3);
  static const chartGreen = Color(0xFF66BB6A);
  static const chartOrange = Color(0xFFFF9800);
  static const chartRed = Color(0xFFEF5350);
}

// ──────────────────────────────────────────────
// Shared Text Styles
// ──────────────────────────────────────────────
class AppTextStyles {
  static TextStyle get displayLarge => GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      );

  static TextStyle get headlineMedium => GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      );

  static TextStyle get titleLarge => GoogleFonts.inter(
        fontSize: 17,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get titleMedium => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get bodyMedium => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get bodySmall => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get labelSmall => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      );
}

// ──────────────────────────────────────────────
// App Theme
// ──────────────────────────────────────────────
class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.forest,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.surface,
        textTheme: GoogleFonts.interTextTheme(),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.slate,
          elevation: 0,
          titleTextStyle: AppTextStyles.titleLarge.copyWith(color: AppColors.slate),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: AppColors.mint,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            minimumSize: const Size(double.infinity, 54),
            textStyle: AppTextStyles.titleMedium,
          ),
        ),
      );
}
