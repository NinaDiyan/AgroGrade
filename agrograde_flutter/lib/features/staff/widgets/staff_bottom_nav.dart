import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/localization/translations.dart';

class StaffBottomNav extends ConsumerWidget {
  final String current;
  const StaffBottomNav({super.key, required this.current});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final t = ref.watch(translationsProvider);

    final navItems = [
      {'key': 'home', 'label': t.home, 'route': AppRoutes.staffHome, 'icon': Icons.home_rounded},
      {'key': 'history', 'label': t.history, 'route': AppRoutes.history, 'icon': Icons.history_rounded},
      {'key': 'reports', 'label': t.reports, 'route': AppRoutes.analytics, 'icon': Icons.bar_chart_rounded},
      {'key': 'profile', 'label': t.profile, 'route': AppRoutes.profile, 'icon': Icons.person_rounded},
    ];

    final barBg = isDark
        ? const Color(0xFF112017).withValues(alpha: 0.96)
        : AppColors.beigeSurface.withValues(alpha: 0.88);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.white.withValues(alpha: 0.8);

    return SafeArea(
      top: false,
      child: SizedBox(
        height: 78,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // ── Frosted glass navigation bar ─────────────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 64,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: barBg,
                      border: Border(top: BorderSide(color: borderColor, width: 1.0)),
                      boxShadow: AppShadows.floating,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildNavItem(context, navItems[0], current, isDark),
                        _buildNavItem(context, navItems[1], current, isDark),
                        const SizedBox(width: 58), // Reserved gap for floating scan button
                        _buildNavItem(context, navItems[2], current, isDark),
                        _buildNavItem(context, navItems[3], current, isDark),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Floating Center Scan Button (completely unclipped & vibrant)
            Positioned(
              top: 0,
              child: GestureDetector(
                onTap: () => context.go(AppRoutes.camera),
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: AppGradients.forestButton,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? const Color(0xFF2D6A4F) : Colors.white,
                      width: 3.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? const Color(0xFF1B4332).withValues(alpha: 0.8) : AppColors.forest.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                      if (isDark)
                        BoxShadow(
                          color: AppColors.mint.withValues(alpha: 0.22),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.qr_code_scanner_rounded,
                      color: AppColors.mint,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, Map<String, dynamic> item, String current, bool isDark) {
    final isActive = current == item['key'];

    // High contrast colors: In dark mode, active icon is bright mint on dark emerald pill
    final activeColor = isDark ? AppColors.mint : AppColors.forest;
    final inactiveColor = isDark ? Colors.white.withValues(alpha: 0.65) : AppColors.slate.withValues(alpha: 0.55);

    final activeBg = isDark ? const Color(0xFF1E3A2B) : null;
    final activeGradient = isDark ? null : AppGradients.mintPill;
    final activeBorder = isDark
        ? Border.all(color: AppColors.mint.withValues(alpha: 0.45), width: 1.2)
        : Border.all(color: AppColors.forest.withValues(alpha: 0.15), width: 1.0);

    return GestureDetector(
      onTap: () => context.go(item['route'] as String),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              gradient: isActive ? activeGradient : null,
              color: isActive ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: isActive ? activeBorder : null,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: isDark ? AppColors.mint.withValues(alpha: 0.15) : const Color(0x0C1B4332),
                        blurRadius: isDark ? 6 : 4,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              item['icon'] as IconData,
              color: isActive ? activeColor : inactiveColor,
              size: 20,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item['label'] as String,
            style: AppTextStyles.bodySmall.copyWith(
              color: isActive ? activeColor : inactiveColor,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
