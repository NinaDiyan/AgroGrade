import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/router/app_router.dart';
import '../../core/localization/language_provider.dart';
import '../../core/localization/translations.dart';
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
  String? _emailError;
  String? _passError;

  // Demo credentials (removed to resolve GitGuardian security alerts)
  static const _demoStaffEmail = '';
  static const _demoAdminEmail = '';
  static const _demoPassword = '';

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
    _passCtrl.text = _demoPassword;
    setState(() {
      _emailError = null;
      _passError = null;
    });
  }

  void _fillAdminDemo() {
    _emailCtrl.text = _demoAdminEmail;
    _passCtrl.text = _demoPassword;
    setState(() {
      _emailError = null;
      _passError = null;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _emailError = null;
      _passError = null;
    });

    final t = ref.read(translationsProvider);
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;

    bool hasError = false;

    if (email.isEmpty) {
      setState(() => _emailError = t.pick('Username or Email is required', 'Nama pengguna atau Emel diperlukan'));
      hasError = true;
    } else if (email.contains('@') &&
        !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      setState(() => _emailError = t.pick('Please enter a valid email address', 'Sila masukkan alamat emel yang sah'));
      hasError = true;
    }

    if (pass.isEmpty) {
      setState(() => _passError = t.pick('Password is required', 'Kata laluan diperlukan'));
      hasError = true;
    } else if (pass.length < 6) {
      setState(() => _passError = t.pick('Password must be at least 6 characters', 'Kata laluan mesti sekurang-kurangnya 6 aksara'));
      hasError = true;
    }

    if (hasError) return;

    setState(() => _isSigningIn = true);
    final success = await ref
        .read(authProvider.notifier)
        .signIn(email: email, password: pass);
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
      final error = ref.read(authProvider).error ?? t.pick('Sign-in failed.', 'Log masuk gagal.');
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
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    final isDesktop = screenWidth >= 600;
    final isCompact = screenHeight < 760;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final currentLang = ref.watch(languageProvider);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1612) : AppColors.beige,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: 24,
              vertical: isDesktop ? 32 : 16,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: isDesktop
                      ? const EdgeInsets.symmetric(horizontal: 32, vertical: 32)
                      : const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
                  decoration: AppDecorations.glossyCard(
                    borderRadius: BorderRadius.circular(24),
                    borderColor: AppColors.beigeBorder,
                    elevated: true,
                  ),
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
                      Positioned(
                        top: 4,
                        right: 0,
                        child: InkWell(
                          onTap: () => ref.read(languageProvider.notifier).toggleLanguage(),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : AppColors.beigeDark.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.14)
                                    : AppColors.beigeBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(currentLang.flag, style: const TextStyle(fontSize: 13)),
                                const SizedBox(width: 5),
                                Text(
                                  currentLang == AppLanguage.english ? 'EN' : 'BM',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: isDark ? AppColors.mint : AppColors.forest,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (!isDesktop) SizedBox(height: isCompact ? 8 : 14),

                          // ── Brand icon ─────────────────────────────────────────────
                          _BrandIcon(size: isCompact ? 84 : 96),

                          SizedBox(height: isCompact ? 12 : 18),

                          // ── Title ──────────────────────────────────────────────────
                          Text(
                            'AgroGrade',
                            style: AppTextStyles.displayLarge.copyWith(
                              color: isDark ? Colors.white : AppColors.forest,
                              fontSize: isCompact ? 24 : 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.pick('Smart quality inspection for fresh produce.', 'Pemeriksaan kualiti pintar untuk hasil segar.'),
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.6),
                              fontSize: 13,
                            ),
                            textAlign: TextAlign.center,
                          ),

                          SizedBox(height: isCompact ? 16 : 24),

                          // ── Role tab selector ──────────────────────────────────────
                          _RoleTabBar(controller: _tabController, t: t),

                          SizedBox(height: isCompact ? 14 : 20),

                          // ── Email field ───────────────────────────────────────────
                          _buildLabel(t.pick('Email', 'Emel')),
                          const SizedBox(height: 6),
                          _buildEmailField(t),

                          SizedBox(height: isCompact ? 10 : 14),

                          // ── Password field ────────────────────────────────────────
                          _buildLabel(t.pick('Password', 'Kata Laluan')),
                          const SizedBox(height: 6),
                          _buildPasswordField(t),

                          const SizedBox(height: 8),

                          // ── Forgot password ───────────────────────────────────────
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              t.pick('Forgot password?', 'Lupa kata laluan?'),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.forest,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),

                          SizedBox(height: isCompact ? 16 : 22),

                          // ── Sign in button ────────────────────────────────────────
                          _SignInButton(isLoading: _isSigningIn, onPressed: _signIn, t: t),

                          SizedBox(height: isCompact ? 14 : 18),

                          // ── Footer hint ───────────────────────────────────────────
                          TabBarView(
                            controller: _tabController,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              _footerText(
                                t.pick('New inspector? ', 'Pemeriksa baharu? '),
                                t.pick('Request access', 'Mohon akses'),
                              ),
                              _footerText(
                                t.pick('Admin account issues? ', 'Masalah akaun admin? '),
                                t.pick('Contact IT', 'Hubungi IT'),
                              ),
                            ],
                          ).withHeight(26),

                          const SizedBox(height: 16),
                          Text(
                            'v1.1.10 · Build 2026.05.27 22:53 (16)',
                            style: TextStyle(
                              color: AppColors.slate.withValues(alpha: 0.35),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white70
            : AppColors.slate.withValues(alpha: 0.75),
        fontWeight: FontWeight.w500,
      ),
    ),
  );

  Widget _buildEmailField(AppTranslations t) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextField(
      controller: _emailCtrl,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.slate),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        prefixIcon: Icon(
          Icons.mail_outline_rounded,
          size: 19,
          color: isDark ? AppColors.mint : const Color(0xFF1B4332),
        ),
        hintText: t.pick('Enter Email or Username', 'Masukkan Emel atau Nama Pengguna'),
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: isDark ? Colors.white38 : AppColors.slate.withValues(alpha: 0.35),
        ),
        errorText: _emailError,
      ),
    );
  }

  Widget _buildPasswordField(AppTranslations t) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextField(
      controller: _passCtrl,
      obscureText: !_showPass,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _signIn(),
      style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.slate),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        prefixIcon: Icon(
          Icons.lock_outline_rounded,
          size: 19,
          color: isDark ? AppColors.mint : const Color(0xFF1B4332),
        ),
        hintText: t.pick('Enter Password', 'Masukkan Kata Laluan'),
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: isDark ? Colors.white38 : AppColors.slate.withValues(alpha: 0.35),
        ),
        errorText: _passError,
        suffixIcon: IconButton(
          icon: Icon(
            _showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 19,
            color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.5),
          ),
          onPressed: () => setState(() => _showPass = !_showPass),
        ),
      ),
    );
  }

  Widget _footerText(String prefix, String action) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: prefix,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.6),
              ),
            ),
            TextSpan(
              text: action,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? AppColors.mint : AppColors.forest,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Sub-widgets
// ──────────────────────────────────────────────

class _BrandIcon extends StatelessWidget {
  final double size;
  const _BrandIcon({this.size = 96});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: AppColors.forest.withValues(alpha: 0.16),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
      border: Border.all(color: Colors.white, width: 3.5),
      image: const DecorationImage(
        image: AssetImage('assets/images/icon-agrograde.jpeg'),
        fit: BoxFit.cover,
      ),
    ),
  );
}

class _RoleTabBar extends StatelessWidget {
  final TabController controller;
  final AppTranslations t;
  const _RoleTabBar({required this.controller, required this.t});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF13221A) : AppColors.beigeDark.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder),
      ),
      child: TabBar(
        controller: controller,
        indicator: BoxDecoration(
          gradient: AppGradients.forestButton,
          borderRadius: BorderRadius.circular(11),
          boxShadow: const [
            BoxShadow(
              color: Color(0x281B4332),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.mint,
        unselectedLabelColor: isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.65),
        labelStyle: AppTextStyles.titleMedium.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppTextStyles.bodyMedium.copyWith(fontSize: 14),
        dividerColor: Colors.transparent,
      tabs: [
        Tab(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.badge_outlined, size: 16),
              const SizedBox(width: 6),
              Text(t.translateRole('staff')),
            ],
          ),
        ),
        Tab(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.admin_panel_settings_outlined, size: 16),
              const SizedBox(width: 6),
              Text(t.translateRole('admin')),
            ],
          ),
        ),
      ],
    ),
  );
  }
}

class _SignInButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;
  final AppTranslations t;
  const _SignInButton({required this.isLoading, required this.onPressed, required this.t});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: 50,
    decoration: BoxDecoration(
      gradient: AppGradients.forestButton,
      borderRadius: BorderRadius.circular(14),
      boxShadow: AppShadows.button,
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(14),
        splashColor: AppColors.mint.withValues(alpha: 0.2),
        highlightColor: AppColors.mint.withValues(alpha: 0.1),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.mint,
                  ),
                )
              : Text(
                  t.pick('Sign In', 'Log Masuk'),
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.mint,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    ),
  );
}

// Helper extension
extension _WidgetHeight on Widget {
  Widget withHeight(double h) => SizedBox(height: h, child: this);
}
