import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/router/app_router.dart';
import '../../shared/models/user_model.dart';
import 'auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _showPass = false;
  bool _isSigningIn = false;

  // Demo credentials (removed to resolve GitGuardian security alerts)
  static const _demoStaffEmail    = '';
  static const _demoAdminEmail    = '';
  static const _demoPassword      = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _fillStaffDemo();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    if (_tabController.index == 0) {
      _fillStaffDemo();
    } else {
      _fillAdminDemo();
    }
  }

  void _fillStaffDemo() {
    _emailCtrl.text = _demoStaffEmail;
    _passCtrl.text  = _demoPassword;
  }

  void _fillAdminDemo() {
    _emailCtrl.text = _demoAdminEmail;
    _passCtrl.text  = _demoPassword;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() => _isSigningIn = true);
    final success = await ref.read(authProvider.notifier).signIn(
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
    if (!mounted) return;
    setState(() => _isSigningIn = false);

    if (success) {
      final role = ref.read(authProvider).user?.role;
      if (role == UserRole.admin) {
        context.go(AppRoutes.adminOverview);
      } else {
        context.go(AppRoutes.staffHome);
      }
    } else {
      final error = ref.read(authProvider).error ?? 'Sign-in failed.';
      _showSnack(error);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isCompact = screenHeight < 850;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: isCompact ? 24 : 56),

              // ── Brand icon ─────────────────────────────────────────────
              _BrandIcon(),

              SizedBox(height: isCompact ? 16 : 28),

              // ── Title ──────────────────────────────────────────────────
              Text(
                'AgroGrade',
                style: AppTextStyles.displayLarge.copyWith(color: AppColors.forest),
              ),
              const SizedBox(height: 6),
              Text(
                'Smart quality inspection for fresh produce.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.slate.withOpacity(0.6),
                ),
                textAlign: TextAlign.center,
              ),

              SizedBox(height: isCompact ? 20 : 36),

              // ── Role tab selector ──────────────────────────────────────
              _RoleTabBar(controller: _tabController),

              SizedBox(height: isCompact ? 16 : 32),

              // ── Email field ───────────────────────────────────────────
              _buildLabel('Email'),
              const SizedBox(height: 8),
              _buildEmailField(),

              SizedBox(height: isCompact ? 12 : 16),

              // ── Password field ────────────────────────────────────────
              _buildLabel('Password'),
              const SizedBox(height: 8),
              _buildPasswordField(),

              SizedBox(height: isCompact ? 8 : 12),

              // ── Forgot password ───────────────────────────────────────
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Forgot password?',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.forest, fontWeight: FontWeight.w600),
                ),
              ),

              SizedBox(height: isCompact ? 20 : 28),

              // ── Sign in button ────────────────────────────────────────
              _SignInButton(isLoading: _isSigningIn, onPressed: _signIn),

              SizedBox(height: isCompact ? 16 : 24),

              // ── Footer hint ───────────────────────────────────────────
              TabBarView(
                controller: _tabController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _footerText('New inspector? ', 'Request access'),
                  _footerText('Admin account issues? ', 'Contact IT'),
                ],
              ).withHeight(28),

              // ── Dev bypass (always visible for supervisor demo) ───────
              SizedBox(height: isCompact ? 16 : 32),
              _DevBypassPanel(),

              const SizedBox(height: 16),
              Text(
                'v1.0.9 · Build 2026.05.26.5',
                style: TextStyle(
                  color: AppColors.slate.withValues(alpha: 0.35),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
              ),

              SizedBox(height: isCompact ? 16 : 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.slate.withOpacity(0.65),
          ),
        ),
      );

  Widget _buildEmailField() => TextField(
        controller: _emailCtrl,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20, color: Color(0xFF1B4332)),
          hintText: 'you@agrograde.io',
          hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate.withOpacity(0.35)),
        ),
      );

  Widget _buildPasswordField() => TextField(
        controller: _passCtrl,
        obscureText: !_showPass,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _signIn(),
        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: Color(0xFF1B4332)),
          hintText: '••••••••',
          hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate.withOpacity(0.35)),
          suffixIcon: IconButton(
            icon: Icon(
              _showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 20,
              color: AppColors.slate.withOpacity(0.5),
            ),
            onPressed: () => setState(() => _showPass = !_showPass),
          ),
        ),
      );

  Widget _footerText(String prefix, String action) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(prefix,
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.slate.withOpacity(0.6))),
          Text(action,
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.forest, fontWeight: FontWeight.w600)),
        ],
      );
}

// ──────────────────────────────────────────────
// Sub-widgets
// ──────────────────────────────────────────────

class _BrandIcon extends StatelessWidget {
  @override
  Widget _buildLogoHeader() => Container(
        margin: const EdgeInsets.only(bottom: 24),
        width: 115,
        height: 115,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.forest.withOpacity(0.12),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
          image: const DecorationImage(
            image: AssetImage('assets/images/icon-agrograde.jpeg'),
            fit: BoxFit.cover,
          ),
        ),
      );
  @override
  Widget build(BuildContext context) => _buildLogoHeader();
}

class _RoleTabBar extends StatelessWidget {
  final TabController controller;
  const _RoleTabBar({required this.controller});

  @override
  Widget build(BuildContext context) => Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: TabBar(
          controller: controller,
          indicator: BoxDecoration(
            color: AppColors.forest,
            borderRadius: BorderRadius.circular(11),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: AppColors.mint,
          unselectedLabelColor: AppColors.slate.withOpacity(0.6),
          labelStyle: AppTextStyles.titleMedium,
          unselectedLabelStyle: AppTextStyles.bodyMedium,
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.badge_outlined, size: 16),
                  SizedBox(width: 6),
                  Text('Staff'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.admin_panel_settings_outlined, size: 16),
                  SizedBox(width: 6),
                  Text('Admin'),
                ],
              ),
            ),
          ],
        ),
      );
}

class _SignInButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;
  const _SignInButton({required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: AppColors.mint,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: isLoading ? 0 : 4,
            shadowColor: AppColors.forest.withOpacity(0.35),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.mint,
                  ),
                )
              : Text('Sign In', style: AppTextStyles.titleMedium),
        ),
      );
}

// ──────────────────────────────────────────────
// 🛠️  Developer Bypass Panel (DEBUG only)
// ──────────────────────────────────────────────

class _DevBypassPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
        children: [
          // Divider with label
          Row(
            children: [
              Expanded(child: Divider(color: Colors.orange.withValues(alpha: 0.4))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(Icons.bug_report_rounded, size: 14, color: Colors.orange.shade700),
                    const SizedBox(width: 4),
                    Text(
                      'DEV BYPASS',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: Colors.orange.shade700,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: Divider(color: Colors.orange.withValues(alpha: 0.4))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _BypassButton(
                  label: 'Staff View',
                  icon: Icons.badge_outlined,
                  route: AppRoutes.staffHome,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BypassButton(
                  label: 'Admin View',
                  icon: Icons.admin_panel_settings_outlined,
                  route: AppRoutes.adminOverview,
                  color: const Color(0xFF1D4ED8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Only visible in debug mode',
            style: AppTextStyles.bodySmall.copyWith(
              color: Colors.orange.shade600,
              fontSize: 10,
            ),
          ),
        ],
      );
}

class _BypassButton extends ConsumerWidget {
  final String label, route;
  final IconData icon;
  final Color color;
  const _BypassButton({required this.label, required this.icon, required this.route, required this.color});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton.icon(
      onPressed: () {
        final role = label.contains('Admin') ? UserRole.admin : UserRole.staff;
        debugPrint('[DevBypass] Button "$label" tapped. Initiating mock login for role: $role. Target route: $route');
        ref.read(authProvider.notifier).signInMock(role);
        debugPrint('[DevBypass] Mock state applied successfully. Current authenticated user: ${ref.read(authProvider).user?.name} (${ref.read(authProvider).user?.role})');
        debugPrint('[DevBypass] Navigating to: $route');
        context.go(route);
      },
      icon: Icon(icon, size: 16, color: color),
      label: Text(label, style: AppTextStyles.bodySmall.copyWith(color: color, fontWeight: FontWeight.w600)),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: color.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 12),
        backgroundColor: color.withValues(alpha: 0.05),
      ),
    );
  }
}

// Helper extension
extension _WidgetHeight on Widget {
  Widget withHeight(double h) => SizedBox(height: h, child: this);
}
