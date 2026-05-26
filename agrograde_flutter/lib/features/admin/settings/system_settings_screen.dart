import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/settings_providers.dart';
import '../../../core/services/firestore_service.dart';

class SystemSettingsScreen extends ConsumerStatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  ConsumerState<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends ConsumerState<SystemSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _lowCtrl = TextEditingController();
  final _criticalCtrl = TextEditingController();

  bool _emailAlerts = true;
  bool _autoGrading = true;
  bool _offlineMode = false;
  double _confidenceThreshold = 85;
  bool _loading = false;
  bool _loaded = false;

  @override
  void dispose() {
    _lowCtrl.dispose();
    _criticalCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration({
    required String label,
    required String placeholder,
    required IconData prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: placeholder,
      prefixIcon: Icon(prefixIcon, color: AppColors.forest, size: 20),
      labelStyle: const TextStyle(color: AppColors.adminTextMuted),
      hintStyle: const TextStyle(color: AppColors.adminTextFaint),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.adminBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.adminBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.forest, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
    );
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final settings = SystemSettings(
        lowThreshold: int.parse(_lowCtrl.text.trim()),
        criticalThreshold: int.parse(_criticalCtrl.text.trim()),
        emailAlerts: _emailAlerts,
        autoGrading: _autoGrading,
        offlineMode: _offlineMode,
        confidenceThreshold: _confidenceThreshold,
      );

      if (FirestoreService.isFirebaseAvailable) {
        await FirebaseFirestore.instance
            .collection('app_config')
            .doc('settings')
            .set(settings.toMap(), SetOptions(merge: true));
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);

    // Populate controllers only once when the data loads
    settingsAsync.whenData((settings) {
      if (!_loaded) {
        _lowCtrl.text = settings.lowThreshold.toString();
        _criticalCtrl.text = settings.criticalThreshold.toString();
        _emailAlerts = settings.emailAlerts;
        _autoGrading = settings.autoGrading;
        _offlineMode = settings.offlineMode;
        _confidenceThreshold = settings.confidenceThreshold;
        _loaded = true;
      }
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('System Settings', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.adminText)),
                    Text('Configure global application behaviour', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _saveSettings,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  icon: _loading
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_rounded, size: 16),
                  label: const Text('Save Settings'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Inventory Thresholds Section ───────────────────────────────
            _SectionCard(
              title: 'Inventory Alert Thresholds',
              icon: Icons.inventory_2_outlined,
              children: [
                Text(
                  'Set the default stock thresholds for status calculations. These apply to all fruit varieties in the system.',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isNarrow = constraints.maxWidth < 500;
                    return Wrap(
                      spacing: 16, runSpacing: 16,
                      children: [
                        SizedBox(
                          width: isNarrow ? double.infinity : 200,
                          child: TextFormField(
                            controller: _lowCtrl,
                            decoration: _inputDecoration(
                              label: 'Low Alert Threshold',
                              placeholder: '300',
                              prefixIcon: Icons.warning_rounded,
                            ),
                            keyboardType: TextInputType.number,
                            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) return 'Required';
                              final parsed = int.tryParse(val.trim());
                              if (parsed == null || parsed < 0) return 'Invalid number';
                              return null;
                            },
                          ),
                        ),
                        SizedBox(
                          width: isNarrow ? double.infinity : 200,
                          child: TextFormField(
                            controller: _criticalCtrl,
                            decoration: _inputDecoration(
                              label: 'Critical Alert Threshold',
                              placeholder: '100',
                              prefixIcon: Icons.error_rounded,
                            ),
                            keyboardType: TextInputType.number,
                            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) return 'Required';
                              final parsed = int.tryParse(val.trim());
                              if (parsed == null || parsed < 0) return 'Invalid number';
                              return null;
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Notifications Section ──────────────────────────────────────────
            _SectionCard(
              title: 'Notifications',
              icon: Icons.notifications_outlined,
              children: [
                _ToggleSetting(
                  'Email Alerts',
                  'Send defect reports via email',
                  _emailAlerts,
                  (v) => setState(() => _emailAlerts = v),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── AI Grading Section ─────────────────────────────────────────────
            _SectionCard(
              title: 'AI Grading',
              icon: Icons.auto_awesome_rounded,
              children: [
                _ToggleSetting(
                  'Auto-Grading',
                  'Automatically grade after scan',
                  _autoGrading,
                  (v) => setState(() => _autoGrading = v),
                ),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('Confidence Threshold', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText))),
                        Text('${_confidenceThreshold.toInt()}%', style: AppTextStyles.titleMedium.copyWith(color: AppColors.forest)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Minimum confidence required to accept a grading result',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
                    ),
                    Slider(
                      value: _confidenceThreshold,
                      min: 50, max: 99, divisions: 49,
                      activeColor: AppColors.forest,
                      onChanged: (v) => setState(() => _confidenceThreshold = v),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Data & Sync Section ────────────────────────────────────────────
            _SectionCard(
              title: 'Data & Sync',
              icon: Icons.sync_rounded,
              children: [
                _ToggleSetting(
                  'Offline Mode',
                  'Cache data for offline use',
                  _offlineMode,
                  (v) => setState(() => _offlineMode = v),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color? iconColor;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.icon, this.iconColor, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.adminBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor ?? AppColors.forest, size: 20),
                const SizedBox(width: 8),
                Text(title, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText)),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: AppColors.adminBorder, height: 1),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      );
}

class _ToggleSetting extends StatelessWidget {
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleSetting(this.title, this.subtitle, this.value, this.onChanged);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText)),
                Text(subtitle, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged, activeColor: AppColors.forest),
        ],
      );
}
