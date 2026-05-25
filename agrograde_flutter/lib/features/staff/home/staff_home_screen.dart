import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/firestore_service.dart';
import '../../../features/auth/auth_provider.dart';
import '../../../shared/models/inspection_model.dart';

import '../../../shared/models/user_model.dart';

class StaffHomeScreen extends ConsumerWidget {
  const StaffHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider) ?? UserModel(
      uid: 'mock_staff_uid',
      name: 'Mock Inspector',
      email: 'inspector@agrograde.io',
      role: UserRole.staff,
      createdAt: DateTime.now(),
    );
    final dateLabel = DateFormat('EEEE, MMM d').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3ED), // Cream background
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context, ref, user.name, dateLabel, user.initials),
            Expanded(
              child: _HomeBody(staffId: user.uid),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const _BottomNav(current: 'home'),
    );
  }

  Widget _buildTopBar(BuildContext ctx, WidgetRef ref, String name, String date, String initials) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(date, style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.55))),
                const SizedBox(height: 2),
                Text('Hello, ${name.split(' ').first} 👋',
                    style: AppTextStyles.headlineMedium.copyWith(color: AppColors.forest)),
              ],
            ),
            const Spacer(),
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.forest,
              child: Text(initials, style: AppTextStyles.titleMedium.copyWith(color: AppColors.mint)),
            ),
          ],
        ),
      );
}

class _HomeBody extends StatelessWidget {
  final String staffId;
  const _HomeBody({required this.staffId});

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, int>>(
        future: FirestoreService.todayStaffCounts(staffId),
        builder: (ctx, snap) {
          final c = snap.data ?? {'total': 0, 'good': 0, 'defective': 0};
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            children: [
              _SummaryBanner(counts: c),
              const SizedBox(height: 24),
              Text('Quick Actions', style: AppTextStyles.titleLarge.copyWith(color: AppColors.slate)),
              const SizedBox(height: 12),
              _QuickActionsGrid(),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Activity', style: AppTextStyles.titleLarge.copyWith(color: AppColors.slate)),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.history),
                    child: Text('View All', style: AppTextStyles.bodySmall.copyWith(color: AppColors.forest, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _RecentActivity(staffId: staffId),
            ],
          );
        },
      );
}

class _SummaryBanner extends StatelessWidget {
  final Map<String, int> counts;
  const _SummaryBanner({required this.counts});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1B4332), Color(0xFF2D6A4F)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: AppColors.forest.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Today's inspections", style: AppTextStyles.bodySmall.copyWith(color: AppColors.mint.withOpacity(0.8))),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('${counts['total']}', style: AppTextStyles.displayLarge.copyWith(color: Colors.white, fontSize: 36)),
                      const SizedBox(width: 8),
                      Text('total', style: AppTextStyles.bodySmall.copyWith(color: AppColors.mint.withOpacity(0.7))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _dot(const Color(0xFF7DD3A1)),
                      const SizedBox(width: 4),
                      Text('${counts['good']} Good', style: AppTextStyles.bodySmall.copyWith(color: AppColors.mint)),
                      const SizedBox(width: 12),
                      _dot(const Color(0xFFF08A8A)),
                      const SizedBox(width: 4),
                      Text('${counts['defective']} Defective', style: AppTextStyles.bodySmall.copyWith(color: AppColors.mint)),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: const Icon(Icons.trending_up_rounded, color: AppColors.mint, size: 28),
            ),
          ],
        ),
      );

  Widget _dot(Color c) => Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}

class _QuickActionsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Featured scan tile (full width)
        _ActionTile(
          title: 'New Scan',
          desc: 'Analyze produce quality',
          icon: Icons.qr_code_scanner_rounded,
          bg: AppColors.mint,
          fg: AppColors.forest,
          featured: true,
          onTap: () => context.go(AppRoutes.camera),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionTile(
                title: 'Analytics',
                desc: 'Statistics',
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
                title: 'History',
                desc: 'Past inspections',
                icon: Icons.history_rounded,
                bg: AppColors.white,
                fg: AppColors.slate,
                featured: false,
                onTap: () => context.go(AppRoutes.history),
              ),
            ),
          ],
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
  const _ActionTile({required this.title, required this.desc, required this.icon, required this.bg, required this.fg, required this.featured, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: featured ? 100 : 120,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: featured ? null : Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: featured ? AppColors.forest.withOpacity(0.22) : AppColors.slate.withOpacity(0.06),
                blurRadius: featured ? 20 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: featured ? Colors.white.withOpacity(0.18) : AppColors.surface,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: fg, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(title, style: AppTextStyles.titleMedium.copyWith(color: fg)),
                    const SizedBox(height: 2),
                    Text(desc, style: AppTextStyles.bodySmall.copyWith(color: fg.withOpacity(0.65))),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: fg.withOpacity(0.5), size: 20),
            ],
          ),
        ),
      );
}

class _RecentActivity extends StatelessWidget {
  final String staffId;
  const _RecentActivity({required this.staffId});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<InspectionModel>>(
        stream: FirestoreService.staffInspectionStream(staffId),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return Column(
              children: List.generate(3, (_) => Container(
                margin: const EdgeInsets.only(bottom: 8), height: 64,
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
              )),
            );
          }
          final items = snap.data?.take(5).toList() ?? [];
          if (items.isEmpty) return _EmptyState();
          return Column(children: items.map((i) => _InspectionTile(inspection: i)).toList());
        },
      );
}

class _InspectionTile extends StatelessWidget {
  final InspectionModel inspection;
  const _InspectionTile({required this.inspection});

  @override
  Widget build(BuildContext context) {
    final ok = inspection.isGood;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF1F3)),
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
                Text(inspection.fruit, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w500)),
                Text(DateFormat('h:mm a').format(inspection.timestamp),
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.55))),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: ok ? AppColors.forest : const Color(0xFFB23A3A),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(inspection.statusLabel.toUpperCase(),
                style: AppTextStyles.labelSmall.copyWith(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 48, color: AppColors.slate.withOpacity(0.3)),
            const SizedBox(height: 12),
            Text('No inspections yet today', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate.withOpacity(0.5))),
          ],
        ),
      );
}

class _BottomNav extends StatelessWidget {
  final String current;
  const _BottomNav({required this.current});

  @override
  Widget build(BuildContext context) {
    final items = [
      ['home', 'Home', AppRoutes.staffHome],
      ['history', 'History', AppRoutes.history],
      ['scan', 'Scan', AppRoutes.camera],
      ['reports', 'Reports', AppRoutes.analytics],
      ['profile', 'Profile', AppRoutes.profile],
    ];
    final icons = {
      'home': Icons.home_rounded,
      'history': Icons.history_rounded,
      'scan': Icons.qr_code_scanner_rounded,
      'reports': Icons.bar_chart_rounded,
      'profile': Icons.person_rounded,
    };

    return Container(
      height: 72 + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((item) {
          final isScan = item[0] == 'scan';
          final isActive = current == item[0];
          if (isScan) {
            return GestureDetector(
              onTap: () => context.go(item[2]),
              child: Container(
                transform: Matrix4.translationValues(0, -16, 0),
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.forest,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.forest.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                      spreadRadius: 2,
                    )
                  ],
                ),
                child: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.mint, size: 32),
              ),
            );
          }

          return GestureDetector(
            onTap: () => context.go(item[2]),
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.mint : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icons[item[0]], color: isActive ? AppColors.forest : AppColors.slate.withOpacity(0.45), size: 22),
                ),
                const SizedBox(height: 2),
                Text(item[1],
                    style: AppTextStyles.bodySmall.copyWith(
                        color: isActive ? AppColors.forest : AppColors.slate.withOpacity(0.45),
                        fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                        fontSize: 10)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
