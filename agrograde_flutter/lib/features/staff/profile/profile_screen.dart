import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../features/auth/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider) ?? const AsyncValue.data(null).value;
    final name = user?.name ?? 'Inspector John';
    final email = user?.email ?? 'inspector@agrograde.io';
    final role = user?.role.name.toUpperCase() ?? 'STAFF';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3ED), // Cream background
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(fontFamily: 'Serif', fontWeight: FontWeight.bold, color: AppColors.forest)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          children: [
            // User Avatar and info
            CircleAvatar(
              radius: 50,
              backgroundColor: AppColors.forest,
              child: Text(
                user?.initials ?? 'IJ',
                style: const TextStyle(fontSize: 32, color: AppColors.mint, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            Text(name, style: AppTextStyles.headlineMedium.copyWith(color: AppColors.forest, fontFamily: 'Serif')),
            const SizedBox(height: 4),
            Text(email, style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.6))),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(role, style: AppTextStyles.labelSmall.copyWith(color: AppColors.forest)),
            ),
            const SizedBox(height: 32),

            // Statistics Grid Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem('Total Scans', '1,284'),
                  Container(width: 1, height: 40, color: AppColors.border),
                  _statItem('Accuracy', '98.2%'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Settings List Options
            _buildSettingsOption(Icons.person_outline, 'Personal Information'),
            _buildSettingsOption(Icons.notifications_none_rounded, 'Notifications'),
            _buildSettingsOption(Icons.shield_outlined, 'Privacy & Security'),
            _buildSettingsOption(Icons.help_outline_rounded, 'Help Support'),
            const SizedBox(height: 32),

            // Sign out
            ElevatedButton.icon(
              onPressed: () async {
                await ref.read(authProvider.notifier).signOut();
                if (context.mounted) {
                  context.go(AppRoutes.login);
                }
              },
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              label: const Text('Sign Out'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626), // Premium red
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const _BottomNav(current: 'profile'),
    );
  }

  Widget _statItem(String label, String value) => Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.forest)),
          const SizedBox(height: 4),
          Text(label, style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.5))),
        ],
      );

  Widget _buildSettingsOption(IconData icon, String label) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: ListTile(
          leading: Icon(icon, color: AppColors.forest),
          title: Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate, fontWeight: FontWeight.w500)),
          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.slate),
          onTap: () {},
        ),
      );
}

// Minimal stub for navigation bar alignment with other views.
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
