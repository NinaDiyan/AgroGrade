import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/localization/translations.dart';
import '../../../features/auth/auth_provider.dart';
import '../../../shared/models/inspection_model.dart';

import '../../../core/providers/inspection_providers.dart';
import '../../../shared/models/user_model.dart';
import '../widgets/staff_bottom_nav.dart';

class StaffHomeScreen extends ConsumerWidget {
  const StaffHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final t = ref.watch(translationsProvider);
    final user = ref.watch(currentUserProvider) ?? UserModel(
      uid: 'mock_staff_uid',
      name: 'Mock Inspector',
      email: 'inspector@agrograde.io',
      role: UserRole.staff,
      createdAt: DateTime.now(),
    );
    final dateLabel = DateFormat('EEEE, MMM d').format(DateTime.now());

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1612) : AppColors.beige,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context, ref, user.name, dateLabel, user.initials, isDark, t),
            const Expanded(
              child: _HomeBody(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const StaffBottomNav(current: 'home'),
    );
  }

  Widget _buildTopBar(BuildContext ctx, WidgetRef ref, String name, String date, String initials, bool isDark, AppTranslations t) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t.pick('Hello, ${name.split(' ').first} 👋', 'Hai, ${name.split(' ').first} 👋'),
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: isDark ? Colors.white : AppColors.forest,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            CircleAvatar(
              radius: 22,
              backgroundColor: isDark ? const Color(0xFF1E3A2B) : AppColors.forest,
              child: Text(initials, style: AppTextStyles.titleMedium.copyWith(color: AppColors.mint)),
            ),
          ],
        ),
      );
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final countsAsync = ref.watch(todayCountsProvider);
    final t = ref.watch(translationsProvider);

    return countsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('${t.pick('Error loading dashboard', 'Ralat memuatkan papan pemuka')}: $err')),
      data: (c) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          children: [
            _SummaryBanner(counts: c),
            const SizedBox(height: 24),
            Text(
              t.pick('Quick Actions', 'Tindakan Pantas'),
              style: AppTextStyles.titleLarge.copyWith(
                color: isDark ? Colors.white : AppColors.slate,
              ),
            ),
            const SizedBox(height: 12),
            _QuickActionsGrid(),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  t.pick('Recent Activity', 'Aktiviti Terkini'),
                  style: AppTextStyles.titleLarge.copyWith(
                    color: isDark ? Colors.white : AppColors.slate,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.history),
                  child: Text(
                    t.pick('View All', 'Lihat Semua'),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? AppColors.mint : AppColors.forest,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const _RecentActivity(),
          ],
        );
      },
    );
  }
}

class _SummaryBanner extends ConsumerWidget {
  final Map<String, int> counts;
  const _SummaryBanner({required this.counts});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider);
    return Container(
        decoration: BoxDecoration(
          gradient: AppGradients.heroCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1),
          boxShadow: [
            BoxShadow(
              color: AppColors.forest.withValues(alpha: 0.35),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 20,
                right: 20,
                height: 1.5,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: AppGradients.specularLine,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick("Today's inspections", 'Pemeriksaan hari ini'),
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.mint.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${counts['total'] ?? 0}',
                                style: AppTextStyles.displayLarge.copyWith(
                                  color: Colors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                t.pick('total', 'jumlah'),
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.mint.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              _statusItem(const Color(0xFF4ADE80), '${counts['ripe'] ?? 0} ${t.ripe}'),
                              _statusItem(const Color(0xFFFBBF24), '${counts['unripe'] ?? 0} ${t.unripe}'),
                              _statusItem(
                                const Color(0xFF38BDF8),
                                '${(counts['good'] ?? 0) + (counts['ripe'] ?? 0) + (counts['unripe'] ?? 0)} ${t.pick('Total Good', 'Jumlah Elok')}',
                              ),
                              _statusItem(const Color(0xFFF87171), '${counts['rotten'] ?? 0} ${t.rotten}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.trending_up_rounded, color: AppColors.mint, size: 28),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _statusItem(Color c, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dot(c),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.mint,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );

  Widget _dot(Color c) => Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}

class _QuickActionsGrid extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider);
    return Column(
      children: [
        // Featured scan tile (full width)
        _ActionTile(
          title: t.pick('New Scan', 'Imbasan Baharu'),
          desc: t.pick('Analyze produce quality', 'Analisis kualiti hasil'),
          icon: Icons.qr_code_scanner_rounded,
          bg: AppColors.mint,
          fg: AppColors.forest,
          featured: true,
          onTap: () => context.go(AppRoutes.camera),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ActionTile(
                  title: t.pick('Analytics', 'Analitik'),
                  desc: t.pick('Statistics', 'Statistik'),
                  icon: Icons.bar_chart_rounded,
                  bg: AppColors.white,
                  fg: AppColors.slate,
                  featured: false,
                  onTap: () => context.go(AppRoutes.analytics),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionTile(
                  title: t.history,
                  desc: t.pick('Past inspections', 'Pemeriksaan lepas'),
                  icon: Icons.history_rounded,
                  bg: AppColors.white,
                  fg: AppColors.slate,
                  featured: false,
                  onTap: () => context.go(AppRoutes.history),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String title, desc;
  final IconData icon;
  final Color bg, fg;
  final bool featured;
  final VoidCallback onTap;
  const _ActionTile({
    required this.title,
    required this.desc,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.featured,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (featured) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            gradient: isDark
                ? const LinearGradient(
                    colors: [Color(0xFF1E3D2F), Color(0xFF162D22)],
                  )
                : AppGradients.mintPill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? AppColors.mint.withValues(alpha: 0.3) : AppColors.forest.withValues(alpha: 0.2),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black.withValues(alpha: 0.3) : const Color(0x1C1B4332),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF234434) : Colors.white.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: isDark ? AppColors.mint.withValues(alpha: 0.4) : Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                child: Icon(icon, color: isDark ? AppColors.mint : fg, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isDark ? Colors.white : fg,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? Colors.white70 : fg.withValues(alpha: 0.75),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: isDark ? Colors.white70 : fg.withValues(alpha: 0.6), size: 22),
            ],
          ),
        ),
      );
    }

    // Non-featured tiles (Analytics, History): Vertical layout fits phone screens cleanly
    final cardTitleColor = isDark ? Colors.white : fg;
    final cardDescColor = isDark ? Colors.white70 : fg.withValues(alpha: 0.6);
    final cardIconBg = isDark ? const Color(0xFF223E30) : AppColors.surface;
    final cardIconColor = isDark ? AppColors.mint : fg;
    final cardArrowColor = isDark ? Colors.white54 : fg.withValues(alpha: 0.35);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppDecorations.glossyCard(
          borderRadius: BorderRadius.circular(20),
          borderColor: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.beigeBorder,
          elevated: true,
          isDark: isDark,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cardIconBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? AppColors.mint.withValues(alpha: 0.25) : Colors.transparent,
                    ),
                  ),
                  child: Icon(icon, color: cardIconColor, size: 20),
                ),
                Icon(Icons.arrow_forward_rounded, color: cardArrowColor, size: 18),
              ],
            ),
            const SizedBox(height: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: cardTitleColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: cardDescColor,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivity extends ConsumerWidget {
  const _RecentActivity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspectionsAsync = ref.watch(staffInspectionsProvider);
    final t = ref.watch(translationsProvider);

    return inspectionsAsync.when(
      loading: () => Column(
        children: List.generate(3, (_) => Container(
          margin: const EdgeInsets.only(bottom: 8), height: 64,
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
        )),
      ),
      error: (err, stack) => Center(child: Text('${t.pick('Error', 'Ralat')}: $err')),
      data: (items) {
        final recentItems = items.take(5).toList();
        if (recentItems.isEmpty) return _EmptyState();
        return Column(
          children: recentItems.map((i) => _InspectionTile(inspection: i)).toList(),
        );
      },
    );
  }
}

class _InspectionTile extends ConsumerWidget {
  final InspectionModel inspection;
  const _InspectionTile({required this.inspection});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ok = inspection.isGood;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final badgeColors = _statusBadgeColors(inspection.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16271F) : AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFEEF1F3)),
      ),
      child: Row(
        children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: ok ? AppColors.mint : const Color(0xFFFBE4E4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                color: ok ? AppColors.forest : const Color(0xFFB23A3A), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inspection.fruit,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : AppColors.slate,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  DateFormat('h:mm a').format(inspection.timestamp),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColors.bg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              t.translateGrade(inspection.statusLabel).toUpperCase(),
              style: AppTextStyles.labelSmall.copyWith(
                color: badgeColors.fg,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  ({Color bg, Color fg}) _statusBadgeColors(InspectionStatus status) {
    switch (status) {
      case InspectionStatus.rotten:
        return (bg: const Color(0xFFB23A3A), fg: Colors.white); // Red (Rosak)
      case InspectionStatus.ripe:
        return (bg: const Color(0xFFFACC15), fg: const Color(0xFF422006)); // Yellow (Matang)
      case InspectionStatus.unripe:
        return (bg: const Color(0xFF15803D), fg: Colors.white); // Green (Belum Matang)
      case InspectionStatus.good:
        return (bg: const Color(0xFF0284C7), fg: Colors.white); // Blue (Elok)
    }
  }
}

class _EmptyState extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16271F) : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.border),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 48, color: isDark ? Colors.white38 : AppColors.slate.withValues(alpha: 0.3)),
          const SizedBox(height: 12),
          Text(
            t.pick('No inspections yet today', 'Tiada pemeriksaan lagi hari ini'),
            style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.5)),
          ),
        ],
      ),
    );
  }
}
