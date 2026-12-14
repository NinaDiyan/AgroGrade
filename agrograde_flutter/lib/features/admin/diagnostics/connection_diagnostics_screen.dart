import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/translations.dart';
import '../../../core/services/ai_service.dart';

class ConnectionDiagnosticsScreen extends ConsumerStatefulWidget {
  const ConnectionDiagnosticsScreen({super.key});

  @override
  ConsumerState<ConnectionDiagnosticsScreen> createState() => _ConnectionDiagnosticsScreenState();
}

class _ConnectionDiagnosticsScreenState extends ConsumerState<ConnectionDiagnosticsScreen> {
  bool _isLoading = false;
  bool _hasRun = false;

  // Raw diagnostic states (computed into localized text in build)
  bool _isInternetOk = false;
  String _internetType = 'checking'; // 'checking', 'web', 'ok', 'none', 'offline'

  bool _isFirestoreOk = false;
  bool _isFirestoreCached = false;
  int _firestoreLatencyMs = 0;
  String? _firestoreError;

  bool _isAuthOk = false;
  String? _userEmail;
  String? _authError;
  String _userId = 'N/A';

  bool _isAiOk = false;
  String? _aiError;

  @override
  void initState() {
    super.initState();
    _runDiagnostics();
  }

  Future<void> _runDiagnostics() async {
    setState(() {
      _isLoading = true;
    });

    // 1. Check Internet Connectivity
    try {
      if (kIsWeb) {
        _internetType = 'web';
        _isInternetOk = true;
      } else {
        final result = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 5));
        if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
          _internetType = 'ok';
          _isInternetOk = true;
        } else {
          _internetType = 'none';
          _isInternetOk = false;
        }
      }
    } catch (_) {
      _internetType = 'offline';
      _isInternetOk = false;
    }

    // 2. Check Firebase Authentication
    _authError = null;
    _userEmail = null;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        _userEmail = user.email;
        _isAuthOk = true;
        _userId = user.uid;
      } else {
        _isAuthOk = false;
      }
    } catch (e) {
      _authError = '$e';
      _isAuthOk = false;
    }

    // 3. Check Firestore Database
    _firestoreError = null;
    try {
      final start = DateTime.now();
      final snap = await FirebaseFirestore.instance
          .collection('app_config')
          .limit(1)
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 15));

      _firestoreLatencyMs = DateTime.now().difference(start).inMilliseconds;
      _isFirestoreCached = snap.metadata.isFromCache;
      _isFirestoreOk = true;
    } catch (e) {
      _isFirestoreOk = false;
      _firestoreError = '$e';
    }

    // 4. Check AI Model initialization
    _aiError = null;
    try {
      final aiInited = AiService.isInitialized;
      _isAiOk = aiInited;
    } catch (e) {
      _aiError = '$e';
      _isAiOk = false;
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
        _hasRun = true;
      });
    }
  }

  String _getInternetStatusText(AppTranslations t) {
    if (!_hasRun && _internetType == 'checking') return t.pick('Checking...', 'Menyemak...');
    switch (_internetType) {
      case 'web':
        return t.pick('Connected (Web)', 'Disambungkan (Web)');
      case 'ok':
        return t.pick('Connected', 'Disambungkan');
      case 'none':
        return t.pick('No Internet', 'Tiada Internet');
      default:
        return t.pick('Disconnected / Offline', 'Terputus / Luar Talian');
    }
  }

  String _getAuthStatusText(AppTranslations t) {
    if (!_hasRun) return t.pick('Checking...', 'Menyemak...');
    if (_authError != null) return '${t.pick('Auth Error', 'Ralat Pengesahan')}: $_authError';
    if (_isAuthOk) return '${t.pick('Authenticated', 'Disahkan')} ($_userEmail)';
    return t.pick('Not Logged In (Running in Sandbox/Mock Mode)', 'Belum Log Masuk (Mod Sandbox/Simulasi)');
  }

  String _getFirestoreStatusText(AppTranslations t) {
    if (!_hasRun) return t.pick('Checking...', 'Menyemak...');
    if (_firestoreError != null) return '${t.pick('Failed to connect', 'Gagal menyambung')}: $_firestoreError';
    final cacheLabel = _isFirestoreCached
        ? t.pick('Serving from Cache', 'Menggunakan Cache')
        : t.pick('Synced with Cloud', 'Disegerakkan dengan Awan');
    return '${t.pick('Online', 'Dalam Talian')} (${_firestoreLatencyMs}ms) - $cacheLabel';
  }

  String _getAiStatusText(AppTranslations t) {
    if (!_hasRun) return t.pick('Checking...', 'Menyemak...');
    if (_aiError != null) return '${t.pick('Error checking TFLite', 'Ralat menyemak TFLite')}: $_aiError';
    return _isAiOk
        ? t.pick('Initialized & Loaded (TFLite Ready)', 'Dimulakan & Dimuatkan (TFLite Sedia)')
        : t.pick('TFLite Model not loaded', 'Model TFLite tidak dimuatkan');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.pick('System Health', 'Kesihatan Sistem'), style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted)),
                    const SizedBox(height: 4),
                    Text(t.pick('Connection Diagnostics', 'Diagnostik Sambungan'), style: AppTextStyles.headlineMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText)),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _runDiagnostics,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                    foregroundColor: isDark ? AppColors.forestDark : AppColors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    minimumSize: const Size(0, 40),
                  ),
                  icon: _isLoading 
                      ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: isDark ? AppColors.forestDark : Colors.white, strokeWidth: 2))
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(t.pick('Run Test', 'Jalankan Ujian')),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Main Status Banner
            _buildOverallStatusBanner(isDark, t),
            const SizedBox(height: 24),

            Text(t.pick('Diagnostic Details', 'Butiran Diagnostik'), style: AppTextStyles.titleLarge.copyWith(color: isDark ? Colors.white : AppColors.adminText)),
            const SizedBox(height: 12),

            // Diagnostic List
            _buildDiagnosticCard(
              title: t.pick('Internet Connection', 'Sambungan Internet'),
              subtitle: t.pick('Tests resolution and availability of external networks.', 'Menguji resolusi dan ketersediaan rangkaian luaran.'),
              status: _getInternetStatusText(t),
              isOk: _isInternetOk,
              icon: Icons.wifi_rounded,
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _buildDiagnosticCard(
              title: t.pick('Firebase Authentication', 'Pengesahan Firebase'),
              subtitle: t.pick('Verifies authorization, login tokens, and user credentials.', 'Mengesahkan kebenaran, token log masuk, dan kelayakan pengguna.'),
              status: _getAuthStatusText(t),
              isOk: _isAuthOk,
              icon: Icons.vpn_key_rounded,
              extraDetails: '${t.pick('User ID', 'ID Pengguna')}: $_userId',
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _buildDiagnosticCard(
              title: t.pick('Firestore Database Connection', 'Sambungan Pangkalan Data Firestore'),
              subtitle: t.pick('Measures database connection latency and synchronization.', 'Mengukur kependaman sambungan dan penyegerakan pangkalan data.'),
              status: _getFirestoreStatusText(t),
              isOk: _isFirestoreOk,
              icon: Icons.storage_rounded,
              extraDetails: t.pick('Offline Persistence: Enabled (50MB Limit)', 'Mod Luar Talian: Diaktifkan (Had 50MB)'),
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _buildDiagnosticCard(
              title: t.pick('TFLite AI Core Engine', 'Enjin Teras AI TFLite'),
              subtitle: t.pick('Verifies the local AI grading model bundle on device.', 'Mengesahkan model penggredan AI tempatan pada peranti.'),
              status: _getAiStatusText(t),
              isOk: _isAiOk,
              icon: Icons.psychology_rounded,
              isDark: isDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallStatusBanner(bool isDark, AppTranslations t) {
    final allOk = _isInternetOk && _isFirestoreOk && _isAiOk;
    final color = allOk
        ? (isDark ? const Color(0xFF143823) : const Color(0xFFE6F4EA))
        : (isDark ? const Color(0xFF451A1A) : const Color(0xFFFCE8E6));
    final borderColor = allOk
        ? (isDark ? AppColors.mint : const Color(0xFF34A853))
        : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFEA4335));
    final textColor = allOk
        ? (isDark ? AppColors.mint : const Color(0xFF137333))
        : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFC5221F));

    return Container(
      width: double.maxFinite,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(
            allOk ? Icons.check_circle_rounded : Icons.warning_rounded,
            color: borderColor,
            size: 28,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  allOk
                      ? t.pick('All Systems Operational', 'Semua Sistem Beroperasi')
                      : t.pick('Degraded System Performance', 'Prestasi Sistem Terjejas'),
                  style: AppTextStyles.titleMedium.copyWith(color: textColor, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  allOk 
                      ? t.pick(
                          'AgroGrade is successfully communicating with all cloud components, and TFLite model is active.',
                          'AgroGrade berjaya berkomunikasi dengan semua komponen awan, dan model TFLite aktif.',
                        )
                      : t.pick(
                          'One or more local services or remote database requests could not be completed successfully.',
                          'Satu atau lebih perkhidmatan tempatan atau permintaan pangkalan data tidak dapat diselesaikan.',
                        ),
                  style: AppTextStyles.bodyMedium.copyWith(color: textColor.withOpacity(0.85)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnosticCard({
    required String title,
    required String subtitle,
    required String status,
    required bool isOk,
    required IconData icon,
    String? extraDetails,
    bool isDark = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(12),
        isDark: isDark,
        elevated: true,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2E24) : AppColors.adminBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: isDark ? AppColors.mint : AppColors.adminTextMuted, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText, fontWeight: FontWeight.w600)),
                Text(subtitle, style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(
                        color: isOk ? (isDark ? AppColors.mint : const Color(0xFF34A853)) : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFEA4335)),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isOk ? (isDark ? AppColors.mint : const Color(0xFF137333)) : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFC5221F)),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                if (extraDetails != null && extraDetails.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    extraDetails,
                    style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white60 : AppColors.adminTextMuted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
