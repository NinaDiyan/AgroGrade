import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  bool _emailAlerts = true;
  bool _autoGrading = true;
  bool _offlineMode  = false;
  double _confidenceThreshold = 85;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('System Settings', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.adminText)),
            Text('Configure global application behaviour', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
            const SizedBox(height: 24),

            _SectionCard(
              title: 'Notifications',
              icon: Icons.notifications_outlined,
              children: [
                _ToggleSetting('Email Alerts', 'Send defect reports via email', _emailAlerts, (v) => setState(() => _emailAlerts = v)),
              ],
            ),
            const SizedBox(height: 16),

            _SectionCard(
              title: 'AI Grading',
              icon: Icons.auto_awesome_rounded,
              children: [
                _ToggleSetting('Auto-Grading', 'Automatically grade after scan', _autoGrading, (v) => setState(() => _autoGrading = v)),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('Confidence Threshold', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText))),
                        Text('${_confidenceThreshold.toInt()}%',
                            style: AppTextStyles.titleMedium.copyWith(color: AppColors.forest)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Minimum confidence required to accept a grading result',
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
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

            _SectionCard(
              title: 'Data & Sync',
              icon: Icons.sync_rounded,
              children: [
                _ToggleSetting('Offline Mode', 'Cache data for offline use', _offlineMode, (v) => setState(() => _offlineMode = v)),
              ],
            ),
            const SizedBox(height: 16),

            _SectionCard(
              title: 'Danger Zone',
              icon: Icons.warning_amber_rounded,
              iconColor: AppColors.error,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Clear All Data', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error, fontWeight: FontWeight.w600)),
                          Text('Permanently delete all inspection records', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.error),
                        foregroundColor: AppColors.error,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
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
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.adminBorder)),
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
