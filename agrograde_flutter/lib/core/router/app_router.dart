import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:agrograde/features/auth/auth_provider.dart';
import 'package:agrograde/features/auth/login_screen.dart';
import 'package:agrograde/features/splash/splash_screen.dart';
import 'package:agrograde/features/staff/home/staff_home_screen.dart';
import 'package:agrograde/features/staff/camera/camera_screen.dart';
import 'package:agrograde/features/staff/analytics/staff_analytics_screen.dart';
import 'package:agrograde/features/staff/history/history_screen.dart';
import 'package:agrograde/features/staff/profile/profile_screen.dart';
import 'package:agrograde/features/admin/shell/admin_shell.dart';
import 'package:agrograde/features/admin/overview/executive_overview_screen.dart';
import 'package:agrograde/features/admin/suppliers/supplier_management_screen.dart';
import 'package:agrograde/features/admin/inventory/inventory_matrix_screen.dart';
import 'package:agrograde/features/admin/users/user_management_screen.dart';
import 'package:agrograde/features/admin/settings/system_settings_screen.dart';
import 'package:agrograde/features/admin/diagnostics/connection_diagnostics_screen.dart';
import 'package:agrograde/features/admin/quotation/quotation_generator_screen.dart';

// Named routes
class AppRoutes {
  static const splash    = '/';
  static const login     = '/login';
  static const staffHome = '/staff/home';
  static const camera    = '/staff/camera';
  static const analytics = '/staff/analytics';
  static const history   = '/staff/history';
  static const profile   = '/staff/profile';
  static const adminOverview   = '/admin/overview';
  static const adminSuppliers  = '/admin/suppliers';
  static const adminInventory  = '/admin/inventory';
  static const adminUsers      = '/admin/users';
  static const adminSettings   = '/admin/settings';
  static const adminDiagnostics = '/admin/diagnostics';
  static const adminQuotation  = '/admin/quotation';
}

// Helper to wrap pages with custom slide-and-fade transitions for tabs
CustomTransitionPage<T> slideTransitionPage<T>({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 150),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // 🚀 HARDWARE ACCELERATED TRANSITION:
      // Slide incoming page 2% from right to left, avoiding large layout shifts
      final slide = Tween<Offset>(
        begin: const Offset(0.02, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      ));

      // Fade animation to reduce opacity overhead on web
      final fade = CurvedAnimation(
        parent: animation,
        curve: Curves.easeIn,
      );

      return SlideTransition(
        position: slide,
        child: FadeTransition(
          opacity: fade,
          child: child,
        ),
      );
    },
  );
}

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(authProvider, (_, __) => notifyListeners());
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

// ── Router provider ────────────────────────────────────────────────────────

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.read(routerNotifierProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: notifier,

    redirect: (BuildContext context, GoRouterState state) {
      final authState = ref.read(authProvider);
      final loc = state.matchedLocation;

      final isLoading = authState.isLoading;
      final isAuth    = authState.isAuthenticated;
      final isAdmin   = authState.isAdmin;
      final isStaff   = authState.isStaff;
      final onLogin   = loc == AppRoutes.login;
      final onSplash  = loc == AppRoutes.splash;

      if (isLoading) return null;
      if (onSplash) return null; // let splash screen control its redirect timer

      if (!isAuth) {
        return onLogin ? null : AppRoutes.login;
      }

      // Authenticated: redirect login → correct home
      if (onLogin) {
        return isAdmin ? AppRoutes.adminOverview : AppRoutes.staffHome;
      }

      // Role guard: staff can't access /admin routes
      if (isStaff && loc.startsWith('/admin')) {
        return AppRoutes.staffHome;
      }

      // Role guard: admin can't access /staff routes
      if (isAdmin && loc.startsWith('/staff')) {
        return AppRoutes.adminOverview;
      }

      return null;
    },

    routes: [
      // ── Splash ────────────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashScreen(),
      ),

      // ── Auth ──────────────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginScreen(),
      ),

      // ── Staff routes ──────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.staffHome,
        pageBuilder: (context, state) => slideTransitionPage<void>(
          key: state.pageKey,
          child: const StaffHomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.camera,
        pageBuilder: (context, state) => slideTransitionPage<void>(
          key: state.pageKey,
          child: const CameraScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.analytics,
        pageBuilder: (context, state) => slideTransitionPage<void>(
          key: state.pageKey,
          child: const StaffAnalyticsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.history,
        pageBuilder: (context, state) => slideTransitionPage<void>(
          key: state.pageKey,
          child: const HistoryScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        pageBuilder: (context, state) => slideTransitionPage<void>(
          key: state.pageKey,
          child: const ProfileScreen(),
        ),
      ),

      // ── Admin shell with nested routes ────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.adminOverview,
            pageBuilder: (context, state) => slideTransitionPage<void>(
              key: state.pageKey,
              child: const ExecutiveOverviewScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminSuppliers,
            pageBuilder: (context, state) => slideTransitionPage<void>(
              key: state.pageKey,
              child: const SupplierManagementScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminInventory,
            pageBuilder: (context, state) => slideTransitionPage<void>(
              key: state.pageKey,
              child: const InventoryMatrixScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminUsers,
            pageBuilder: (context, state) => slideTransitionPage<void>(
              key: state.pageKey,
              child: const UserManagementScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminSettings,
            pageBuilder: (context, state) => slideTransitionPage<void>(
              key: state.pageKey,
              child: const SystemSettingsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminDiagnostics,
            pageBuilder: (context, state) => slideTransitionPage<void>(
              key: state.pageKey,
              child: const ConnectionDiagnosticsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminQuotation,
            pageBuilder: (context, state) => slideTransitionPage<void>(
              key: state.pageKey,
              child: const QuotationGeneratorScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});

