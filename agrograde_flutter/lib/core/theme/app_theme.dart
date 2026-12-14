import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme_provider.dart';

// ──────────────────────────────────────────────
// Brand Colours (Green & Beige + iPhone Glossy Palette)
// ──────────────────────────────────────────────
class AppColors {
  // Primary green palette
  static const forest = Color(0xFF1B4332);
  static const forestDark = Color(0xFF143326);
  static const forestAccent = Color(0xFF2D6A4F);
  static const mint = Color(0xFFD8F3DC);
  static const mintLight = Color(0xFFE9F5EC);
  static const mintSurface = Color(0xFFF2F9F4);

  // Warm Beige palette (Luxury Organic Fruit Market)
  static const beige = Color(0xFFF5F1E8);        // Main canvas beige
  static const beigeLight = Color(0xFFFAF8F3);   // Soft linen beige
  static const beigeDark = Color(0xFFE8E2D5);    // Sand beige
  static const beigeSurface = Color(0xFFFBF9F4); // Frosted cream-beige
  static const beigeBorder = Color(0xFFE5DFD1);  // Translucent warm border

  // Neutral (Deep Forest Slate for crisp contrast on beige)
  static const slate = Color(0xFF1E2B22);
  static const slateDark = Color(0xFF142018);
  static const surface = Color(0xFFF5F1E8);      // Set default surface to beige
  static const border = Color(0xFFE5DFD1);       // Warm beige border
  static const white = Color(0xFFFFFFFF);

  // iPhone Glossy & Glass accents (Apple Liquid Glassmorphism)
  static const glassBorder = Color(0x66FFFFFF);
  static const cardBorder = Color(0xFFE5DFD1);
  static const glassShine = Color(0x40FFFFFF);

  // Semantic
  static const success = Color(0xFF10B981);
  static const successLight = Color(0xFFD1FAE5);
  static const warning = Color(0xFFF59E0B);
  static const warningLight = Color(0xFFFEF3C7);
  static const error = Color(0xFFEF4444);
  static const errorLight = Color(0xFFFEE2E2);

  // Admin specific (Beige & Forest)
  static const adminBg = Color(0xFFF5F1E8);
  static const adminSurface = Color(0xFFFAF8F3);
  static const adminBorder = Color(0xFFE5DFD1);
  static const adminText = Color(0xFF1A2B20);
  static const adminTextMuted = Color(0xFF5E6D62);
  static const adminTextFaint = Color(0xFF8F9E94);

  // Chart colours
  static const chartBlue = Color(0xFF2196F3);
  static const chartGreen = Color(0xFF10B981);
  static const chartOrange = Color(0xFFF59E0B);
  static const chartRed = Color(0xFFEF4444);
}

// ──────────────────────────────────────────────
// iPhone Glossy Gradients & Highlights (Green & Beige)
// ──────────────────────────────────────────────
class AppGradients {
  // Primary button: Apple iOS liquid emerald green gradient
  static const forestButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF275F45), Color(0xFF143827)],
  );

  // Card surface: iPhone frosted glass sheen to soft warm cream base
  static const glossyCard = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFFAF7F0)],
  );

  // Translucent glass highlight for hero/featured cards
  static const glassSurface = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xF7FFFFFF), Color(0xEDFAF7F0)],
  );

  // Hero card: iOS deep forest glossy hero gradient
  static const heroCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B4332), Color(0xFF2B654C)],
  );

  // Sage-Mint pill for active iOS badges & status tags
  static const mintPill = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEBF6EE), Color(0xFFD7EEDF)],
  );

  // Apple specular line reflection (top glass shine)
  static const specularLine = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0x00FFFFFF),
      Color(0x99FFFFFF),
      Color(0x00FFFFFF),
    ],
  );

  // Warm beige glossy gradient
  static const beigeGlossy = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFAF8F3), Color(0xFFEFE9DE)],
  );
}

// ──────────────────────────────────────────────
// Soft Shadows for Depth (Apple iOS Diffused Ambient + Floating)
// ──────────────────────────────────────────────
class AppShadows {
  // iOS subtle ambient shadow
  static const soft = [
    BoxShadow(
      color: Color(0x0D1B4332),
      blurRadius: 14,
      offset: Offset(0, 3),
    ),
  ];

  // iPhone elevated card depth shadow with floating ambient blur
  static const glossy = [
    BoxShadow(
      color: Color(0x121B4332),
      blurRadius: 22,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x06000000),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  // Button glow shadow for primary CTAs
  static const button = [
    BoxShadow(
      color: Color(0x301B4332),
      blurRadius: 14,
      offset: Offset(0, 5),
    ),
  ];

  // Floating navigation shadow
  static const floating = [
    BoxShadow(
      color: Color(0x141B4332),
      blurRadius: 24,
      offset: Offset(0, -4),
    ),
  ];
}

// ──────────────────────────────────────────────
// Reusable Component Decorations
// ──────────────────────────────────────────────
// Dynamic Theme Helper
// ──────────────────────────────────────────────
class AppDynamicColors {
  static bool get isDark => ThemeModeNotifier.isDark;
  static Color get canvas => isDark ? const Color(0xFF0D1612) : AppColors.beige;
  static Color get adminBg => isDark ? const Color(0xFF0D1612) : AppColors.adminBg;
  static Color get surface => isDark ? const Color(0xFF13221A) : AppColors.beigeSurface;
  static Color get card => isDark ? const Color(0xFF16271F) : Colors.white;
  static Color get cardBg => isDark ? const Color(0xFF16271F) : Colors.white;
  static Color get subCardBg => isDark ? const Color(0xFF1B2E24) : const Color(0xFFF8FAF8);
  static Color get inputBg => isDark ? const Color(0xFF1B2E24) : Colors.white;
  static Color get border => isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder;
  static Color get divider => isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.adminBorder;
  static Color get titleText => isDark ? Colors.white : AppColors.forest;
  static Color get adminText => isDark ? Colors.white : AppColors.adminText;
  static Color get bodyText => isDark ? const Color(0xFFDCE7DF) : AppColors.slate;
  static Color get mutedText => isDark ? Colors.white70 : AppColors.adminTextMuted;
  static Color get faintText => isDark ? Colors.white38 : AppColors.adminTextFaint;
  static Color get activeAccent => isDark ? AppColors.mint : AppColors.forest;
  static Color get iconBoxBg => isDark ? const Color(0xFF1F382B) : AppColors.adminBg;
  static Color get iconFg => isDark ? AppColors.mint : AppColors.forest;
}

// ──────────────────────────────────────────────
// Modern Clean & Glossy Card Decorations
// ──────────────────────────────────────────────
class AppDecorations {
  // Clean Beige / Dark Card
  static BoxDecoration cleanCard({
    BorderRadius? borderRadius,
    Color? borderColor,
    bool? isDark,
  }) {
    final dark = isDark ?? ThemeModeNotifier.isDark;
    return BoxDecoration(
      color: dark ? const Color(0xFF16271F) : AppColors.beigeLight,
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      border: Border.all(
        color: (borderColor != null && borderColor != AppColors.beigeBorder && borderColor != AppColors.adminBorder)
            ? borderColor
            : (dark ? Colors.white.withValues(alpha: 0.12) : AppColors.beigeBorder),
      ),
      boxShadow: dark
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]
          : AppShadows.soft,
    );
  }

  // iPhone Glossy Card with frosted reflection sheen & soft depth
  static BoxDecoration glossyCard({
    BorderRadius? borderRadius,
    Color? borderColor,
    bool elevated = false,
    bool? isDark,
  }) {
    final dark = isDark ?? ThemeModeNotifier.isDark;
    return BoxDecoration(
      gradient: dark
          ? const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A2E23), Color(0xFF122219)],
            )
          : AppGradients.glossyCard,
      borderRadius: borderRadius ?? BorderRadius.circular(18),
      border: Border.all(
        color: (borderColor != null && borderColor != AppColors.beigeBorder && borderColor != AppColors.adminBorder)
            ? borderColor
            : (dark ? Colors.white.withValues(alpha: 0.12) : AppColors.beigeBorder),
        width: 1.0,
      ),
      boxShadow: dark
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: elevated ? 20 : 12,
                offset: Offset(0, elevated ? 6 : 3),
              ),
            ]
          : (elevated ? AppShadows.glossy : AppShadows.soft),
    );
  }

  // Glossy Button decoration
  static BoxDecoration glossyButton({
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      gradient: AppGradients.forestButton,
      borderRadius: borderRadius ?? BorderRadius.circular(14),
      boxShadow: AppShadows.button,
    );
  }
}

// ──────────────────────────────────────────────
// Reusable Glass Surface Widget (Apple iOS Frosted Glass)
// ──────────────────────────────────────────────
class GlassSurface extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;
  final Gradient? gradient;

  const GlassSurface({
    super.key,
    required this.child,
    this.blur = 16.0,
    this.opacity = 0.88,
    this.borderRadius,
    this.borderColor,
    this.padding,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(18);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: gradient == null ? AppColors.beigeLight.withValues(alpha: opacity) : null,
            gradient: gradient,
            borderRadius: radius,
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.65),
              width: 1.0,
            ),
            boxShadow: AppShadows.soft,
          ),
          child: child,
        ),
      ),
    );
  }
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
          primary: AppColors.forest,
          secondary: AppColors.forestAccent,
          surface: AppColors.beige,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.beige,
        textTheme: GoogleFonts.interTextTheme(),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.beige.withValues(alpha: 0.90),
          foregroundColor: AppColors.slate,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: AppTextStyles.titleLarge.copyWith(color: AppColors.slate),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: AppColors.beigeLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.beigeBorder),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.beigeLight,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.beigeBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.beigeBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: AppColors.mint,
            elevation: 2,
            shadowColor: AppColors.forest.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            minimumSize: const Size(double.infinity, 52),
            textStyle: AppTextStyles.titleMedium,
          ),
        ),
      );

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.forest,
          primary: AppColors.mint,
          secondary: AppColors.forestAccent,
          surface: const Color(0xFF142019),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0D1612),
        textTheme: GoogleFonts.interTextTheme(ThemeData(brightness: Brightness.dark).textTheme),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFF0D1612).withValues(alpha: 0.90),
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: AppTextStyles.titleLarge.copyWith(color: Colors.white),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF17261E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF17261E),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.mint, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: AppColors.mint,
            elevation: 2,
            shadowColor: AppColors.forest.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            minimumSize: const Size(double.infinity, 52),
            textStyle: AppTextStyles.titleMedium,
          ),
        ),
      );
}
