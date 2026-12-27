import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/localization/language_provider.dart';
import '../../../core/localization/translations.dart';
import '../../../core/providers/stock_alert_providers.dart';
import '../../../features/auth/auth_provider.dart';
import '../widgets/stock_alerts_panel.dart';

const String kAdminWebPortalUrl =
    'https://agrograde-d5004.web.app/#/admin/overview';

Future<void> openAdminWebPortal(BuildContext context, AppTranslations t) async {
  final uri = Uri.parse(kAdminWebPortalUrl);
  try {
    final launchedExternal = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launchedExternal) {
      final launchedDefault = await launchUrl(
        uri,
        mode: LaunchMode.platformDefault,
      );
      if (!launchedDefault && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t.pick(
                'Unable to open web browser. Please copy the link instead.',
                'Tidak dapat membuka pelayar web. Sila salin pautan ini.',
              ),
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  } catch (e) {
    debugPrint('[AdminWebPortal] Failed to launch browser: $e');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.pick(
              'Unable to open web browser. Please copy the link instead.',
              'Tidak dapat membuka pelayar web. Sila salin pautan ini.',
            ),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

Future<void> copyAdminWebPortalLink(
  BuildContext context,
  AppTranslations t,
) async {
  await Clipboard.setData(const ClipboardData(text: kAdminWebPortalUrl));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        t.pick(
          'Admin portal link copied to clipboard.',
          'Pautan portal Admin disalin ke papan keratan.',
        ),
      ),
      backgroundColor: AppColors.forest,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class AdminShell extends ConsumerStatefulWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  bool _dismissedBrowserBanner = false;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final isWide = w >= 900;
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1612) : AppColors.adminBg,
      appBar: isWide ? null : const _MobileTopBar(),
      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: isDark ? const Color(0xFF112017) : AppColors.beigeSurface,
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
              child: (!isWide && !_dismissedBrowserBanner)
                  ? Column(
                      children: [
                        _AdminBrowserSuggestionBanner(
                          onDismiss: () {
                            setState(() => _dismissedBrowserBanner = true);
                          },
                        ),
                        Expanded(child: widget.child),
                      ],
                    )
                  : widget.child,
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

class _AdminSidebar extends ConsumerWidget {
  final String currentPath;
  final void Function(String) onNavigate;
  final VoidCallback onSignOut;
  const _AdminSidebar({required this.currentPath, required this.onNavigate, required this.onSignOut});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final t = ref.watch(translationsProvider);
    final currentLang = ref.watch(languageProvider);
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder;

    final navItems = [
      _NavEntry(t.executiveOverview, Icons.dashboard_rounded, AppRoutes.adminOverview),
      _NavEntry(t.supplierManagement, Icons.local_shipping_rounded, AppRoutes.adminSuppliers),
      _NavEntry(t.quotationGenerator, Icons.request_quote_rounded, AppRoutes.adminQuotation),
      _NavEntry(t.inventoryMatrix, Icons.inventory_2_rounded, AppRoutes.adminInventory),
      _NavEntry(t.userPermissions, Icons.manage_accounts_rounded, AppRoutes.adminUsers),
      _NavEntry(t.systemSettings, Icons.settings_rounded, AppRoutes.adminSettings),
      _NavEntry(t.diagnostics, Icons.analytics_rounded, AppRoutes.adminDiagnostics),
    ];

    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF112017) : AppColors.beigeSurface,
        border: Border(right: BorderSide(color: borderColor)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Logo (AgroGrade is Kata Nama Khas - untranslated)
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: borderColor))),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x121B4332),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                      image: const DecorationImage(
                        image: AssetImage('assets/images/icon-agrograde.jpeg'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'AgroGrade',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isDark ? Colors.white : AppColors.forest,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      gradient: isDark
                          ? const LinearGradient(colors: [Color(0xFF1E382B), Color(0xFF2A523E)])
                          : AppGradients.mintPill,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? AppColors.mint.withValues(alpha: 0.25) : AppColors.forest.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Text(
                      'Admin',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: isDark ? AppColors.mint : AppColors.forest,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Nav items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                children: navItems.map((e) {
                  final isActive = currentPath == e.route;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _SidebarItem(
                      entry: e,
                      isActive: isActive,
                      isDark: isDark,
                      onTap: () => onNavigate(e.route),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Stock & Monthly Order Alerts Button in Sidebar
            Builder(
              builder: (sidebarContext) {
                final unreadCount = ref.watch(unreadStockAlertsCountProvider);
                final hasUnread = unreadCount > 0;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF182D22) : const Color(0xFFEBE5D8),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: hasUnread
                          ? AppColors.error.withValues(alpha: 0.45)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : AppColors.beigeBorder),
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('admin_notifications_button_sidebar'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        final scaffold = Scaffold.maybeOf(sidebarContext);
                        if (scaffold?.isDrawerOpen ?? false) {
                          final rootNavigator = Navigator.of(sidebarContext);
                          Navigator.pop(sidebarContext);
                          showStockAlertsPanel(
                            rootNavigator.context,
                            onNavigate: onNavigate,
                          );
                        } else {
                          showStockAlertsPanel(
                            sidebarContext,
                            onNavigate: onNavigate,
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              hasUnread
                                  ? Icons.notifications_active_rounded
                                  : Icons.notifications_outlined,
                              color: hasUnread
                                  ? AppColors.error
                                  : (isDark ? AppColors.mint : AppColors.forest),
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                t.notifications,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : AppColors.slate,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: hasUnread
                                    ? AppColors.error
                                    : (isDark
                                        ? AppColors.mint.withValues(alpha: 0.18)
                                        : AppColors.forest.withValues(alpha: 0.1)),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                unreadCount > 99 ? '99+' : '$unreadCount',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  color: hasUnread
                                      ? Colors.white
                                      : (isDark ? AppColors.mint : AppColors.forest),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            // Language Quick Switcher in Sidebar
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF182D22) : const Color(0xFFEBE5D8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    ref.read(languageProvider.notifier).toggleLanguage();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Text(currentLang.flag, style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            currentLang.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : AppColors.slate,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.mint.withValues(alpha: 0.2) : AppColors.forest.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            currentLang.code.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.mint : AppColors.forest,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Theme Mode switcher for Admin
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF182D22) : const Color(0xFFEBE5D8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    ref.read(themeModeProvider.notifier).toggleTheme();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    child: Row(
                      children: [
                        Icon(
                          isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                          color: isDark ? AppColors.mint : AppColors.forest,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isDark ? t.darkMode : t.lightMode,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : AppColors.slate,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.mint.withValues(alpha: 0.2) : AppColors.forest.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isDark ? 'ON' : 'OFF',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.mint : AppColors.forest,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Sign out
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: borderColor))),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: Icon(
                    Icons.logout_rounded,
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                    size: 20,
                  ),
                  title: Text(
                    t.signOut,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                    ),
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  onTap: onSignOut,
                  dense: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final _NavEntry entry;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;
  const _SidebarItem({
    required this.entry,
    required this.isActive,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? const Color(0xFF1E3A2B) : null;
    final activeGradient = isDark ? null : AppGradients.mintPill;
    final activeBorder = isDark
        ? Border.all(color: AppColors.mint.withValues(alpha: 0.35), width: 1.0)
        : Border.all(color: AppColors.forest.withValues(alpha: 0.18), width: 1.0);
    final activeColor = isDark ? AppColors.mint : AppColors.forest;
    final inactiveColor = isDark ? Colors.white70 : AppColors.adminTextMuted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInOut,
      decoration: isActive
          ? BoxDecoration(
              gradient: activeGradient,
              color: activeBg,
              borderRadius: BorderRadius.circular(12),
              border: activeBorder,
              boxShadow: [
                BoxShadow(
                  color: isDark ? AppColors.mint.withValues(alpha: 0.12) : const Color(0x0C1B4332),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            )
          : BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: AppColors.mint.withValues(alpha: 0.3),
          highlightColor: AppColors.mintLight.withValues(alpha: 0.2),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(
                  entry.icon,
                  color: isActive ? activeColor : inactiveColor,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entry.label,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isActive ? (isDark ? Colors.white : AppColors.forest) : inactiveColor,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (isActive)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.mint : AppColors.forest,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (isDark ? AppColors.mint : AppColors.forest).withValues(alpha: 0.4),
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavEntry {
  final String label, route;
  final IconData icon;
  const _NavEntry(this.label, this.icon, this.route);
}

// ── Mobile top bar ─────────────────────────────────────────────────────────

class _MobileTopBar extends ConsumerWidget implements PreferredSizeWidget {
  const _MobileTopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final t = ref.watch(translationsProvider);
    final barBg = isDark
        ? const Color(0xFF112017).withValues(alpha: 0.95)
        : AppColors.beigeSurface.withValues(alpha: 0.92);
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder;

    return AppBar(
      backgroundColor: barBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: borderColor)),
      leading: IconButton(
        icon: Icon(Icons.menu_rounded, color: isDark ? Colors.white70 : AppColors.adminTextMuted),
        onPressed: () => Scaffold.of(context).openDrawer(),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x101B4332),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
              image: const DecorationImage(
                image: AssetImage('assets/images/icon-agrograde.jpeg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'AgroGrade',
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleMedium.copyWith(
                color: isDark ? Colors.white : AppColors.forest,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          padding: const EdgeInsets.all(6),
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          tooltip: t.pick('Switch to Bahasa Melayu', 'Tukar ke Bahasa Inggeris'),
          icon: Text(
            ref.watch(languageProvider) == AppLanguage.english ? '🇲🇾' : '🇬🇧',
            style: const TextStyle(fontSize: 18),
          ),
          onPressed: () => ref.read(languageProvider.notifier).toggleLanguage(),
        ),
        IconButton(
          padding: const EdgeInsets.all(6),
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          tooltip: isDark
              ? t.pick('Switch to Light Mode', 'Tukar ke Mod Cerah')
              : t.pick('Switch to Dark Mode', 'Tukar ke Mod Gelap'),
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            color: isDark ? AppColors.mint : AppColors.adminTextMuted,
            size: 20,
          ),
          onPressed: () => ref.read(themeModeProvider.notifier).toggleTheme(),
        ),
        Builder(
          builder: (ctx) {
            final unreadCount = ref.watch(unreadStockAlertsCountProvider);
            return IconButton(
              key: const ValueKey('admin_notifications_button_mobile'),
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
              tooltip: t.notifications,
              onPressed: () => showStockAlertsPanel(
                ctx,
                onNavigate: (route) => ctx.go(route),
              ),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    unreadCount > 0
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_outlined,
                    color: unreadCount > 0
                        ? (isDark ? AppColors.mint : AppColors.forest)
                        : (isDark ? Colors.white70 : AppColors.adminTextMuted),
                    size: 22,
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: -5,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Center(
                          child: Text(
                            unreadCount > 99 ? '99+' : '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(56);
}

// ── Mobile Browser Suggestion Banner ──────────────────────────────────────

class _AdminBrowserSuggestionBanner extends ConsumerWidget {
  final VoidCallback onDismiss;
  const _AdminBrowserSuggestionBanner({required this.onDismiss});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final t = ref.watch(translationsProvider);

    final bgColor = isDark ? const Color(0xFF162C21) : AppColors.mintLight;
    final borderColor = isDark
        ? AppColors.mint.withValues(alpha: 0.28)
        : AppColors.forest.withValues(alpha: 0.2);
    final headingColor = isDark ? Colors.white : AppColors.forest;
    final bodyColor = isDark ? Colors.white70 : AppColors.adminTextMuted;
    final accentColor = isDark ? AppColors.mint : AppColors.forest;

    return Container(
      key: const ValueKey('admin_browser_suggestion_banner'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.mint.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.open_in_browser_rounded,
              size: 18,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.pick(
                    'Best Viewed on Desktop Browser',
                    'Lebih Sesuai di Pelayar Komputer',
                  ),
                  style: AppTextStyles.titleMedium.copyWith(
                    color: headingColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.pick(
                    'For full charts, inventory tables, and exports, open the Admin portal in a web browser.',
                    'Untuk paparan penuh carta, jadual inventori, dan eksport, buka portal Admin di pelayar web.',
                  ),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: bodyColor,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ElevatedButton.icon(
                      key: const ValueKey('admin_banner_open_browser_button'),
                      onPressed: () => openAdminWebPortal(context, t),
                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: Text(
                        t.pick('Open in Browser', 'Buka di Pelayar'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isDark ? AppColors.mint : AppColors.forest,
                        foregroundColor:
                            isDark ? AppColors.forestDark : Colors.white,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('admin_banner_copy_link_button'),
                      onPressed: () => copyAdminWebPortalLink(context, t),
                      icon: const Icon(Icons.copy_rounded, size: 14),
                      label: Text(
                        t.pick('Copy Link', 'Salin Pautan'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accentColor,
                        side: BorderSide(color: borderColor),
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('admin_banner_dismiss_button'),
            tooltip: t.pick('Dismiss', 'Tutup'),
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded, size: 18, color: bodyColor),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
    );
  }
}
