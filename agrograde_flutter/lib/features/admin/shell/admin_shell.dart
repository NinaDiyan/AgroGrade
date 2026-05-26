import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../features/auth/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminShell extends ConsumerStatefulWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final isWide = w >= 900;

    return Scaffold(
      backgroundColor: AppColors.adminBg,
      appBar: isWide ? null : const _MobileTopBar(),
      drawer: isWide
          ? null
          : Drawer(
              child: _AdminSidebar(
                currentPath: GoRouterState.of(context).matchedLocation,
                onNavigate: (route) {
                  Navigator.pop(context); // Close drawer
                  _navigate(route);
                },
                onSignOut: () {
                  Navigator.pop(context); // Close drawer
                  _signOut();
                },
              ),
            ),
      body: Row(
        children: [
          if (isWide)
            _AdminSidebar(
              currentPath: GoRouterState.of(context).matchedLocation,
              onNavigate: _navigate,
              onSignOut: _signOut,
            ),
          Expanded(
            child: SafeArea(
              top: false, // AppBar handles top safe area on mobile
              bottom: !isWide, // Handle the bottom home indicator on mobile
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }

  void _navigate(String route) => context.go(route);

  Future<void> _signOut() async {
    await ref.read(authProvider.notifier).signOut();
    if (mounted) context.go(AppRoutes.login);
  }
}

// ── Sidebar ────────────────────────────────────────────────────────────────

class _AdminSidebar extends StatelessWidget {
  final String currentPath;
  final void Function(String) onNavigate;
  final VoidCallback onSignOut;
  const _AdminSidebar({required this.currentPath, required this.onNavigate, required this.onSignOut});

  static const _navItems = [
    _NavEntry('Executive Overview', Icons.dashboard_rounded,         AppRoutes.adminOverview),
    _NavEntry('Supplier Management', Icons.local_shipping_rounded,   AppRoutes.adminSuppliers),
    _NavEntry('Inventory Matrix',    Icons.inventory_2_rounded,      AppRoutes.adminInventory),
    _NavEntry('User Permissions',    Icons.manage_accounts_rounded,  AppRoutes.adminUsers),
    _NavEntry('System Settings',     Icons.settings_rounded,         AppRoutes.adminSettings),
    _NavEntry('Diagnostics',         Icons.analytics_rounded,        AppRoutes.adminDiagnostics),
  ];

  @override
  Widget build(BuildContext context) => Container(
        width: 240,
        color: AppColors.white,
        child: SafeArea(
          child: Column(
            children: [
              // Logo
              Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.adminBorder))),
                child: Row(
                  children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        image: const DecorationImage(
                          image: AssetImage('assets/images/icon-agrograde.jpeg'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('AgroGrade', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: AppColors.successLight, borderRadius: BorderRadius.circular(12)),
                      child: Text('Admin', style: AppTextStyles.labelSmall.copyWith(color: const Color(0xFF065F46))),
                    ),
                  ],
                ),
              ),
              // Nav items
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                  children: _navItems.map((e) {
                    final isActive = currentPath == e.route;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _SidebarItem(entry: e, isActive: isActive, onTap: () => onNavigate(e.route)),
                    );
                  }).toList(),
                ),
              ),
              // Sign out
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.adminBorder))),
                child: ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppColors.adminTextMuted, size: 20),
                  title: Text('Sign Out', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminTextMuted)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  onTap: onSignOut,
                  dense: true,
                ),
              ),
            ],
          ),
        ),
      );
}

class _SidebarItem extends StatelessWidget {
  final _NavEntry entry;
  final bool isActive;
  final VoidCallback onTap;
  const _SidebarItem({required this.entry, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: isActive ? AppColors.mintLight : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(entry.icon, color: isActive ? AppColors.forest : AppColors.adminTextMuted, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text(entry.label, style: AppTextStyles.bodyMedium.copyWith(
                    color: isActive ? AppColors.forest : AppColors.adminTextMuted,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400))),
                if (isActive) Container(width: 4, height: 4, decoration: const BoxDecoration(color: AppColors.forest, shape: BoxShape.circle)),
              ],
            ),
          ),
        ),
      );
}

class _NavEntry {
  final String label, route;
  final IconData icon;
  const _NavEntry(this.label, this.icon, this.route);
}

// ── Mobile top bar ─────────────────────────────────────────────────────────

class _MobileTopBar extends StatelessWidget implements PreferredSizeWidget {
  const _MobileTopBar({super.key});

  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: AppColors.adminBorder)),
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: AppColors.adminTextMuted),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: const DecorationImage(
                  image: AssetImage('assets/images/icon-agrograde.jpeg'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text('AgroGrade', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText)),
          ],
        ),
        actions: const [
          Icon(Icons.notifications_outlined, color: AppColors.adminTextMuted, size: 22),
          SizedBox(width: 16),
        ],
      );

  @override
  Size get preferredSize => const Size.fromHeight(56);
}
