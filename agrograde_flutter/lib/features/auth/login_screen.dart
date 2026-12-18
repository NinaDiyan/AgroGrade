import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/router/app_router.dart';
import '../../core/localization/language_provider.dart';
import '../../core/localization/translations.dart';
import '../../shared/models/user_model.dart';
import 'auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  static const String itWhatsAppPhone = '60172834833';

  static Uri buildItWhatsAppUri({required bool isMalay, String? accountHint}) {
    final trimmedHint = (accountHint ?? '').trim();
    final baseMsg = isMalay
        ? 'Assalamualaikum / Hai IT Support AgroGrade, saya perlukan bantuan berkaitan akaun log masuk saya.'
        : 'Hello AgroGrade IT Support, I need assistance with my AgroGrade account.';
    final text = trimmedHint.isEmpty ? baseMsg : '$baseMsg ($trimmedHint)';
    return Uri.https('wa.me', '/$itWhatsAppPhone', {'text': text});
  }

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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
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

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  String _localizeAuthError(String raw, AppTranslations t) {
    if (!t.isMalay) return raw;
    final lower = raw.toLowerCase();
    if (lower.contains('registered as admin')) {
      return 'Akaun ini didaftarkan sebagai Admin. Sila tukar ke tab Admin.';
    }
    if (lower.contains('registered as staff')) {
      return 'Akaun ini didaftarkan sebagai Staf. Sila tukar ke tab Staf.';
    }
    if (lower.contains('no account found')) {
      return 'Tiada akaun dijumpai dengan emel atau nama pengguna ini.';
    }
    if (lower.contains('incorrect email or password')) {
      return 'Emel atau kata laluan tidak tepat.';
    }
    if (lower.contains('valid email')) {
      return 'Sila masukkan alamat emel yang sah.';
    }
    if (lower.contains('profile not found')) {
      return 'Profil pengguna tidak dijumpai dalam pangkalan data. Hubungi admin.';
    }
    if (lower.contains('deactivated')) {
      return 'Akaun dinyahaktifkan. Hubungi admin.';
    }
    if (lower.contains('disabled')) {
      return 'Akaun telah disekat. Hubungi admin.';
    }
    if (lower.contains('placeholder email') || lower.contains('non-deliverable')) {
      return 'Akaun ini menggunakan emel dalaman (contoh: @agrograde.com) yang tidak mempunyai peti masuk untuk menerima pautan reset. Sila hubungi IT melalui WhatsApp.';
    }
    if (lower.contains('disabled in firebase auth') || lower.contains('operation-not-allowed')) {
      return 'Fungsi tetapan semula kata laluan dinyahaktifkan dalam Firebase Auth. Sila hubungi IT.';
    }
    if (lower.contains('quota exceeded') || lower.contains('quota-exceeded')) {
      return 'Had penghantaran emel reset telah dicapai. Sila cuba lagi nanti atau hubungi IT.';
    }
    if (lower.contains('too many attempts')) {
      return 'Terlalu banyak percubaan. Sila cuba sebentar lagi.';
    }
    if (lower.contains('no internet')) {
      return 'Tiada sambungan internet.';
    }
    if (lower.contains('user not found in database')) {
      return 'Pengguna tidak dijumpai dalam pangkalan data.';
    }
    return 'Log masuk gagal. Sila cuba lagi.';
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
    } else if (email.contains('@') && !_emailRegex.hasMatch(email)) {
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

    final expectedRole = _tabController.index == 1 ? UserRole.admin : UserRole.staff;
    debugPrint('[LoginScreen] Action: Sign In clicked for "$email" (role=${expectedRole.name}).');

    setState(() => _isSigningIn = true);
    final success = await ref
        .read(authProvider.notifier)
        .signIn(email: email, password: pass, expectedRole: expectedRole);
    if (!mounted) return;
    setState(() => _isSigningIn = false);

    if (success) {
      final role = ref.read(authProvider).user?.role;
      debugPrint('[LoginScreen] Success: Signed in as ${role?.name}.');
      if (role == UserRole.admin) {
        context.go(AppRoutes.adminOverview);
      } else {
        context.go(AppRoutes.staffHome);
      }
    } else {
      final rawError = ref.read(authProvider).error ?? 'Sign-in failed. Please try again.';
      debugPrint('[LoginScreen] Error: Sign-in failed. Message: $rawError');
      _showSnack(_localizeAuthError(rawError, t));
    }
  }

  Future<void> _openItWhatsApp({String? accountHint}) async {
    final t = ref.read(translationsProvider);
    final uri = LoginScreen.buildItWhatsAppUri(
      isMalay: t.isMalay,
      accountHint: accountHint ?? _emailCtrl.text,
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showSnack(
          t.pick(
            'Unable to open WhatsApp. Please message IT Support at 017-283 4833.',
            'Tidak dapat membuka WhatsApp. Sila mesej Sokongan IT di 017-283 4833.',
          ),
        );
      }
    } catch (e) {
      debugPrint('[LoginScreen] Failed to launch WhatsApp: $e');
      if (mounted) {
        _showSnack(
          t.pick(
            'Unable to open WhatsApp. Please message IT Support at 017-283 4833.',
            'Tidak dapat membuka WhatsApp. Sila mesej Sokongan IT di 017-283 4833.',
          ),
        );
      }
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    debugPrint('[LoginScreen] Action: "Forgot password?" clicked.');
    final t = ref.read(translationsProvider);
    final langCode = ref.read(languageProvider).code;
    final sentEmail = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialInput: _emailCtrl.text.trim(),
        t: t,
        languageCode: langCode,
        localizeError: _localizeAuthError,
        onContactIt: (hint) => _openItWhatsApp(accountHint: hint),
      ),
    );
    if (!mounted || sentEmail == null) return;
    _showSnack(
      t.pick(
        'Password reset link sent to $sentEmail. Please check your inbox and Spam/Junk folder.',
        'Pautan tetapan semula kata laluan telah dihantar ke $sentEmail. Sila semak peti masuk dan folder Spam/Junk.',
      ),
      isError: false,
    );
  }

  void _showSnack(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? AppColors.error : AppColors.forest,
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
                            child: InkWell(
                              onTap: _showForgotPasswordDialog,
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                child: Text(
                                  t.pick('Forgot password?', 'Lupa kata laluan?'),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: isDark ? AppColors.mint : AppColors.forest,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: isCompact ? 16 : 22),

                          // ── Sign in button ────────────────────────────────────────
                          _SignInButton(isLoading: _isSigningIn, onPressed: _signIn, t: t),

                          // ── Footer hint (Admin tab only) ──────────────────────────
                          if (_tabController.index == 1) ...[
                            SizedBox(height: isCompact ? 14 : 18),
                            SizedBox(
                              height: 26,
                              child: _footerText(
                                t.pick('Admin account issues? ', 'Masalah akaun admin? '),
                                t.pick('Contact IT', 'Hubungi IT'),
                              ),
                            ),
                          ],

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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              prefix,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.6),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
              key: const ValueKey('contact_it_button'),
              onTap: () => _openItWhatsApp(),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                child: Text(
                  action,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? AppColors.mint : AppColors.forest,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: isDark ? AppColors.mint : AppColors.forest,
                  ),
                ),
              ),
            ),
          ),
        ],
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

class _ForgotPasswordDialog extends ConsumerStatefulWidget {
  final String initialInput;
  final AppTranslations t;
  final String languageCode;
  final String Function(String raw, AppTranslations t) localizeError;
  final Future<void> Function(String accountHint) onContactIt;

  const _ForgotPasswordDialog({
    required this.initialInput,
    required this.t,
    required this.languageCode,
    required this.localizeError,
    required this.onContactIt,
  });

  @override
  ConsumerState<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<_ForgotPasswordDialog> {
  late final TextEditingController _resetCtrl;
  String? _dialogError;
  String? _sentEmail;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _resetCtrl = TextEditingController(text: widget.initialInput);
  }

  @override
  void dispose() {
    _resetCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitReset() async {
    final t = widget.t;
    final input = _resetCtrl.text.trim();
    if (input.isEmpty) {
      setState(() {
        _dialogError = t.pick(
          'Username or Email is required',
          'Nama pengguna atau Emel diperlukan',
        );
      });
      return;
    }
    if (input.contains('@') && !_LoginScreenState._emailRegex.hasMatch(input)) {
      setState(() {
        _dialogError = t.pick(
          'Please enter a valid email address',
          'Sila masukkan alamat emel yang sah',
        );
      });
      return;
    }

    setState(() {
      _dialogError = null;
      _isSending = true;
    });

    final result = await ref.read(authProvider.notifier).sendPasswordResetEmail(
          input,
          languageCode: widget.languageCode,
        );
    if (!mounted) return;

    if (result.success) {
      debugPrint('[LoginScreen] Success: Password reset link sent to ${result.email}.');
      setState(() {
        _isSending = false;
        _sentEmail = result.email;
      });
    } else {
      final errMsg = result.error ?? 'Failed to send reset email.';
      debugPrint('[LoginScreen] Error: Password reset failed. Message: $errMsg');
      setState(() {
        _isSending = false;
        _dialogError = widget.localizeError(errMsg, t);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = widget.t;
    final isSent = _sentEmail != null;

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(
            isSent ? Icons.mark_email_read_rounded : Icons.lock_reset_rounded,
            color: isDark ? AppColors.mint : AppColors.forest,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isSent
                  ? t.pick('Reset Link Sent', 'Pautan Reset Dihantar')
                  : t.pick('Reset Password', 'Tetapkan Semula Kata Laluan'),
              style: AppTextStyles.titleMedium.copyWith(
                color: isDark ? Colors.white : AppColors.forest,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: isSent
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.mint.withValues(alpha: 0.12)
                        : AppColors.mintLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? AppColors.mint.withValues(alpha: 0.35)
                          : AppColors.forest.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.pick(
                          'Password reset link has been sent to:',
                          'Pautan tetapan semula kata laluan telah dihantar ke:',
                        ),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white70 : AppColors.slate,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _sentEmail!,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark ? AppColors.mint : AppColors.forest,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  t.pick(
                    'Please check your Inbox and Spam / Junk folder (sender: noreply@agrograde-d5004.firebaseapp.com). Delivery may take 1–2 minutes.',
                    'Sila semak peti masuk (Inbox) serta folder Spam / Junk anda (pengirim: noreply@agrograde-d5004.firebaseapp.com). Penghantaran mungkin mengambil masa 1–2 minit.',
                  ),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.78),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('forgot_contact_it_button'),
                    onPressed: () => widget.onContactIt(_sentEmail ?? _resetCtrl.text.trim()),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.chat_rounded, size: 16),
                    label: Text(
                      t.pick('Still no email? Contact IT (WhatsApp)', 'Masih tiada emel? Hubungi IT (WhatsApp)'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.pick(
                    'Enter your registered email or username and we will send a password reset link.',
                    'Masukkan emel atau nama pengguna yang berdaftar dan kami akan menghantar pautan tetapan semula kata laluan.',
                  ),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _resetCtrl,
                  enabled: !_isSending,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _isSending ? null : _submitReset(),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.slate,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    prefixIcon: Icon(
                      Icons.mail_outline_rounded,
                      size: 19,
                      color: isDark ? AppColors.mint : AppColors.forest,
                    ),
                    hintText: t.pick('Enter Email or Username', 'Masukkan Emel atau Nama Pengguna'),
                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                      color: isDark ? Colors.white38 : AppColors.slate.withValues(alpha: 0.35),
                    ),
                    errorText: _dialogError,
                    errorMaxLines: 4,
                  ),
                ),
                if (_dialogError != null &&
                    (_dialogError!.toLowerCase().contains('placeholder') ||
                        _dialogError!.toLowerCase().contains('dalaman') ||
                        _dialogError!.toLowerCase().contains('no account') ||
                        _dialogError!.toLowerCase().contains('tiada akaun'))) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    key: const ValueKey('forgot_error_contact_it_button'),
                    onPressed: () => widget.onContactIt(_resetCtrl.text.trim()),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.chat_rounded, size: 16),
                    label: Text(
                      t.pick('Contact IT via WhatsApp', 'Hubungi IT melalui WhatsApp'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actions: isSent
          ? [
              TextButton(
                onPressed: _isSending ? null : _submitReset,
                child: Text(
                  t.pick('Resend', 'Hantar Semula'),
                  style: TextStyle(
                    color: isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.75),
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_sentEmail),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                  foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                child: Text(
                  t.pick('Close', 'Tutup'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ]
          : [
              TextButton(
                onPressed: _isSending ? null : () => Navigator.of(context).pop(),
                child: Text(
                  t.pick('Cancel', 'Batal'),
                  style: TextStyle(
                    color: isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.7),
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: _isSending ? null : _submitReset,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                  foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
                child: _isSending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.mint,
                        ),
                      )
                    : Text(
                        t.pick('Send Reset Link', 'Hantar Pautan'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
              ),
            ],
    );
  }
}
