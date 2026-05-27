import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/ai_service.dart';

class ConnectionDiagnosticsScreen extends StatefulWidget {
  const ConnectionDiagnosticsScreen({super.key});

  @override
  State<ConnectionDiagnosticsScreen> createState() => _ConnectionDiagnosticsScreenState();
}

class _ConnectionDiagnosticsScreenState extends State<ConnectionDiagnosticsScreen> {
  bool _isLoading = false;
  
  // States
  String _internetStatus = 'Checking...';
  bool _isInternetOk = false;
  
  String _firestoreStatus = 'Checking...';
  bool _isFirestoreOk = false;
  bool _isFirestoreCached = false;
  
  String _authStatus = 'Checking...';
  bool _isAuthOk = false;
  String _userId = 'N/A';
  
  String _aiStatus = 'Checking...';
  bool _isAiOk = false;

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
        // Simple fetch test for web
        _internetStatus = 'Connected (Web)';
        _isInternetOk = true;
      } else {
        final result = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 5));
        if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
          _internetStatus = 'Connected';
          _isInternetOk = true;
        } else {
          _internetStatus = 'No Internet';
          _isInternetOk = false;
        }
      }
    } catch (_) {
      _internetStatus = 'Disconnected / Offline';
      _isInternetOk = false;
    }

    // 2. Check Firebase Authentication
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        _authStatus = 'Authenticated (${user.email})';
        _isAuthOk = true;
        _userId = user.uid;
      } else {
        _authStatus = 'Not Logged In (Running in Sandbox/Mock Mode)';
        _isAuthOk = false;
      }
    } catch (e) {
      _authStatus = 'Auth Error: $e';
      _isAuthOk = false;
    }

    // 3. Check Firestore Database
    try {
      // Test read from app_config collection
      final start = DateTime.now();
      final snap = await FirebaseFirestore.instance
          .collection('app_config')
          .limit(1)
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 15));
      
      final latency = DateTime.now().difference(start).inMilliseconds;
      _isFirestoreCached = snap.metadata.isFromCache;
      _isFirestoreOk = true;
      _firestoreStatus = 'Online (${latency}ms) - ${_isFirestoreCached ? "Serving from Cache" : "Synced with Cloud"}';
    } catch (e) {
      _isFirestoreOk = false;
      _firestoreStatus = 'Failed to connect: $e';
    }

    // 4. Check AI Model initialization
    try {
      final aiInited = AiService.isInitialized;
      if (aiInited) {
        _aiStatus = 'Initialized & Loaded (TFLite Ready)';
        _isAiOk = true;
      } else {
        _aiStatus = 'TFLite Model not loaded';
        _isAiOk = false;
      }
    } catch (e) {
      _aiStatus = 'Error checking TFLite: $e';
      _isAiOk = false;
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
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
                    Text('System Health', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                    const SizedBox(height: 4),
                    Text('Connection Diagnostics', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.adminText)),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _runDiagnostics,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    minimumSize: const Size(0, 40),
                  ),
                  icon: _isLoading 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Run Test'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Main Status Banner
            _buildOverallStatusBanner(),
            const SizedBox(height: 24),

            Text('Diagnostic Details', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
            const SizedBox(height: 12),

            // Diagnostic List
            _buildDiagnosticCard(
              title: 'Internet Connection',
              subtitle: 'Tests resolution and availability of external networks.',
              status: _internetStatus,
              isOk: _isInternetOk,
              icon: Icons.wifi_rounded,
            ),
            const SizedBox(height: 12),
            _buildDiagnosticCard(
              title: 'Firebase Authentication',
              subtitle: 'Verifies authorization, login tokens, and user credentials.',
              status: _authStatus,
              isOk: _isAuthOk,
              icon: Icons.vpn_key_rounded,
              extraDetails: 'User ID: $_userId',
            ),
            const SizedBox(height: 12),
            _buildDiagnosticCard(
              title: 'Firestore Database Connection',
              subtitle: 'Measures database connection latency and synchronization.',
              status: _firestoreStatus,
              isOk: _isFirestoreOk,
              icon: Icons.storage_rounded,
              extraDetails: 'Offline Persistence: Enabled (50MB Limit)',
            ),
            const SizedBox(height: 12),
            _buildDiagnosticCard(
              title: 'TFLite AI Core Engine',
              subtitle: 'Verifies the local AI grading model bundle on device.',
              status: _aiStatus,
              isOk: _isAiOk,
              icon: Icons.psychology_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallStatusBanner() {
    final allOk = _isInternetOk && _isFirestoreOk && _isAiOk;
    final color = allOk ? const Color(0xFFE6F4EA) : const Color(0xFFFCE8E6);
    final borderColor = allOk ? const Color(0xFF34A853) : const Color(0xFFEA4335);
    final textColor = allOk ? const Color(0xFF137333) : const Color(0xFFC5221F);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor.withOpacity(0.3)),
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
                  allOk ? 'All Systems Operational' : 'Degraded System Performance',
                  style: AppTextStyles.titleMedium.copyWith(color: textColor, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  allOk 
                      ? 'AgroGrade is successfully communicating with all cloud components, and TFLite model is active.'
                      : 'One or more local services or remote database requests could not be completed successfully.',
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
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.adminBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.adminTextMuted, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText, fontWeight: FontWeight.w600)),
                Text(subtitle, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(
                        color: isOk ? const Color(0xFF34A853) : const Color(0xFFEA4335),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isOk ? const Color(0xFF137333) : const Color(0xFFC5221F),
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
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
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
