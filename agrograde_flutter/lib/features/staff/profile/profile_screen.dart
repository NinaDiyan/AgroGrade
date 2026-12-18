import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/providers/inspection_providers.dart';
import '../../../features/auth/auth_provider.dart';
import '../../../core/localization/language_provider.dart';
import '../../../core/localization/translations.dart';
import '../../../shared/widgets/user_manual_dialog.dart';
import '../../../shared/widgets/video_manual_dialog.dart';
import '../widgets/staff_bottom_nav.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final t = ref.watch(translationsProvider);
    final currentLang = ref.watch(languageProvider);

    final user = ref.watch(currentUserProvider) ?? const AsyncValue.data(null).value;
    final name = user?.name ?? 'Inspector John';
    final email = user?.email ?? 'inspector@agrograde.io';
    final role = t.translateRole(user?.role.name ?? 'staff').toUpperCase();

    // Real-time inspections stream for Total Scans & Accuracy
    final inspectionsAsync = ref.watch(staffInspectionsProvider);
    final inspections = inspectionsAsync.value ?? [];
    final totalScans = inspections.length;
    final accuracy = inspections.isEmpty
        ? 0.0
        : (inspections.fold<double>(0.0, (acc, item) {
            final c = item.aiConfidence > 1.0 ? item.aiConfidence / 100.0 : item.aiConfidence;
            return acc + c;
          }) / totalScans) * 100.0;

    final totalScansDisplay = inspectionsAsync.isLoading && inspections.isEmpty
        ? '...'
        : NumberFormat('#,###').format(totalScans);
    final accuracyDisplay = inspectionsAsync.isLoading && inspections.isEmpty
        ? '...'
        : '${accuracy.toStringAsFixed(1)}%';

    final bgColor = isDark ? const Color(0xFF0D1612) : AppColors.beige;
    final titleColor = isDark ? Colors.white : AppColors.forest;
    final subtitleColor = isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.6);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          t.profile,
          style: TextStyle(
            fontFamily: 'Serif',
            fontWeight: FontWeight.bold,
            color: titleColor,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              children: [
                // ── User Avatar and info ─────────────────────────────────
                CircleAvatar(
                  radius: 40,
                  backgroundColor: isDark ? const Color(0xFF224333) : AppColors.forest,
                  child: Text(
                    user?.initials ?? 'IJ',
                    style: const TextStyle(fontSize: 26, color: AppColors.mint, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: titleColor,
                    fontFamily: 'Serif',
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: subtitleColor,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: isDark
                        ? const LinearGradient(
                            colors: [Color(0xFF1E382B), Color(0xFF2A523E)],
                          )
                        : AppGradients.mintPill,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? AppColors.mint.withValues(alpha: 0.25) : AppColors.forest.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Text(
                    role,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: isDark ? AppColors.mint : AppColors.forest,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // ── Real-time Statistics Card (Total Scans & Accuracy) ───
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: AppDecorations.glossyCard(
                    borderRadius: BorderRadius.circular(16),
                    isDark: isDark,
                    elevated: true,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statItem(t.totalScans, totalScansDisplay, isDark),
                      Container(
                        width: 1,
                        height: 34,
                        color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.beigeBorder,
                      ),
                      _statItem(t.accuracy, accuracyDisplay, isDark),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Language Selection Card (Pilihan Bahasa) ─────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppDecorations.glossyCard(
                    borderRadius: BorderRadius.circular(16),
                    isDark: isDark,
                    elevated: true,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.mintLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.language_rounded,
                              color: isDark ? AppColors.mint : AppColors.forest,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.languageTitle,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    color: isDark ? Colors.white : AppColors.slate,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t.selectLanguage,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: subtitleColor,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Segmented language toggle
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0D1612) : const Color(0xFFEDE8DD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.beigeBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ThemeOptionButton(
                                label: '🇲🇾 Melayu',
                                icon: Icons.translate_rounded,
                                isSelected: currentLang == AppLanguage.malay,
                                isDark: isDark,
                                onTap: () {
                                  ref.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _ThemeOptionButton(
                                label: '🇬🇧 English',
                                icon: Icons.g_translate_rounded,
                                isSelected: currentLang == AppLanguage.english,
                                isDark: isDark,
                                onTap: () {
                                  ref.read(languageProvider.notifier).setLanguage(AppLanguage.english);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Theme Mode Selector (Dark Mode / Light Mode) ─────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppDecorations.glossyCard(
                    borderRadius: BorderRadius.circular(16),
                    isDark: isDark,
                    elevated: true,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.mintLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                              color: isDark ? AppColors.mint : AppColors.forest,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.themeMode,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    color: isDark ? Colors.white : AppColors.slate,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isDark ? t.darkModeActive : t.lightModeActive,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: subtitleColor,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Segmented toggle
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0D1612) : const Color(0xFFEDE8DD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.beigeBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ThemeOptionButton(
                                label: t.lightMode,
                                icon: Icons.light_mode_rounded,
                                isSelected: !isDark,
                                isDark: isDark,
                                onTap: () {
                                  ref.read(themeModeProvider.notifier).setTheme(ThemeMode.light);
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _ThemeOptionButton(
                                label: t.darkMode,
                                icon: Icons.dark_mode_rounded,
                                isSelected: isDark,
                                isDark: isDark,
                                onTap: () {
                                  ref.read(themeModeProvider.notifier).setTheme(ThemeMode.dark);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Staff User Manual Card ───────────────────────────────
                Container(
                  decoration: AppDecorations.glossyCard(
                    borderRadius: BorderRadius.circular(16),
                    isDark: isDark,
                    elevated: true,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('staff_user_manual_card'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        debugPrint('[ProfileScreen] Action: Opened Staff User Manual.');
                        showUserManualDialog(context, role: UserManualRole.staff);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.mint.withValues(alpha: 0.15)
                                    : AppColors.mintLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.menu_book_rounded,
                                color: isDark ? AppColors.mint : AppColors.forest,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.pick('User Manual', 'Manual Pengguna'),
                                    style: AppTextStyles.titleMedium.copyWith(
                                      color: isDark ? Colors.white : AppColors.slate,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    t.pick(
                                      'View step-by-step inspector guide',
                                      'Lihat panduan langkah demi langkah pemeriksa',
                                    ),
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: subtitleColor,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: subtitleColor,
                              size: 22,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ── Staff Video User Manual Card ─────────────────────────
                Container(
                  decoration: AppDecorations.glossyCard(
                    borderRadius: BorderRadius.circular(16),
                    isDark: isDark,
                    elevated: true,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('staff_video_manual_card'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        debugPrint('[ProfileScreen] Action: Opened Staff Video User Manual.');
                        showVideoManualDialog(context, role: UserManualRole.staff);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.mint.withValues(alpha: 0.15)
                                    : AppColors.mintLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.play_circle_fill_rounded,
                                color: isDark ? AppColors.mint : AppColors.forest,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.pick('Video User Manual', 'Video Manual Pengguna'),
                                    style: AppTextStyles.titleMedium.copyWith(
                                      color: isDark ? Colors.white : AppColors.slate,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    t.pick(
                                      'Watch step-by-step video tutorial',
                                      'Tonton tutorial video langkah demi langkah',
                                    ),
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: subtitleColor,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: subtitleColor,
                              size: 22,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Sign Out Button ──────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await ref.read(authProvider.notifier).signOut();
                      if (context.mounted) {
                        context.go(AppRoutes.login);
                      }
                    },
                    icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 16),
                    label: Text(t.signOut, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626), // Premium red
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const StaffBottomNav(current: 'profile'),
    );
  }

  Widget _statItem(String label, String value, bool isDark) => Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.mint : AppColors.forest,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.55),
              fontSize: 11,
            ),
          ),
        ],
      );
}

class _ThemeOptionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _ThemeOptionButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? const Color(0xFF213B2E) : Colors.white;
    final activeTextColor = isDark ? AppColors.mint : AppColors.forest;
    final inactiveTextColor = isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.6);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: isSelected
                ? Border.all(
                    color: isDark ? AppColors.mint.withValues(alpha: 0.3) : AppColors.forest.withValues(alpha: 0.15),
                    width: 1,
                  )
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? activeTextColor : inactiveTextColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? activeTextColor : inactiveTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
