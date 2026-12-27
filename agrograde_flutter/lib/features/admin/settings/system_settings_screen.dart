import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/settings_providers.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/localization/language_provider.dart';
import '../../../core/localization/translations.dart';
import '../../../shared/widgets/user_manual_dialog.dart';
import '../../../shared/widgets/video_manual_dialog.dart';
import '../../../shared/widgets/project_demo_video_dialog.dart';
import '../shell/admin_shell.dart';
import '../widgets/stock_alerts_panel.dart';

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
  bool _stockAlertsEnabled = true;
  int _monthlyOrderDay = 1;
  bool _autoGrading = true;
  bool _offlineMode = false;
  double _confidenceThreshold = 85;
  bool _loading = false;
  bool _loaded = false;
  bool _downloadingDemo = false;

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
    bool isDark = false,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: placeholder,
      filled: true,
      fillColor: isDark ? const Color(0xFF17291F) : const Color(0xFFF9FAFB),
      prefixIcon: Icon(prefixIcon, color: isDark ? AppColors.mint : AppColors.forest, size: 20),
      labelStyle: TextStyle(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
      hintStyle: TextStyle(color: isDark ? Colors.white38 : AppColors.adminTextFaint),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: isDark ? AppColors.mint.withValues(alpha: 0.2) : AppColors.adminBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: isDark ? AppColors.mint.withValues(alpha: 0.2) : AppColors.adminBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: isDark ? AppColors.mint : AppColors.forest, width: 2),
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
      final activeLang = ref.read(languageProvider);
      final settings = SystemSettings(
        lowThreshold: int.parse(_lowCtrl.text.trim()),
        criticalThreshold: int.parse(_criticalCtrl.text.trim()),
        emailAlerts: _emailAlerts,
        autoGrading: _autoGrading,
        offlineMode: _offlineMode,
        confidenceThreshold: _confidenceThreshold,
        language: activeLang.code,
        stockAlertsEnabled: _stockAlertsEnabled,
        monthlyOrderDay: _monthlyOrderDay.clamp(1, 28),
      );

      if (FirestoreService.isFirebaseAvailable) {
        await FirebaseFirestore.instance
            .collection('app_config')
            .doc('settings')
            .set(settings.toMap(), SetOptions(merge: true));
      }

      if (mounted) {
        final t = ref.read(translationsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.settingsSaved),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final t = ref.read(translationsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${t.settingsError}: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsAsync = ref.watch(settingsProvider);
    final t = ref.watch(translationsProvider);
    final activeLanguage = ref.watch(languageProvider);

    // Populate controllers only once when the data loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_loaded && settingsAsync.hasValue) {
        final settings = settingsAsync.value!;
        _lowCtrl.text = settings.lowThreshold.toString();
        _criticalCtrl.text = settings.criticalThreshold.toString();
        setState(() {
          _emailAlerts = settings.emailAlerts;
          _stockAlertsEnabled = settings.stockAlertsEnabled;
          _monthlyOrderDay = settings.monthlyOrderDay.clamp(1, 28);
          _autoGrading = settings.autoGrading;
          _offlineMode = settings.offlineMode;
          _confidenceThreshold = settings.confidenceThreshold;
          _loaded = true;
        });
      }
    });

    if (settingsAsync.isLoading && !_loaded) {
      return Center(child: CircularProgressIndicator(color: isDark ? AppColors.mint : AppColors.forest));
    }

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.systemSettings, style: AppTextStyles.headlineMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText)),
                      Text(t.configureGlobal, style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _saveSettings,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                    foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  icon: _loading
                      ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: isDark ? AppColors.forestDark : Colors.white))
                      : const Icon(Icons.save_rounded, size: 16),
                  label: Text(t.saveSettings),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Language Selection Section (Pilihan Bahasa) ────────────────
            _SectionCard(
              title: t.languageTitle,
              icon: Icons.language_rounded,
              children: [
                Text(
                  t.selectLanguage,
                  style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _LanguageOptionCard(
                      language: AppLanguage.english,
                      isSelected: activeLanguage == AppLanguage.english,
                      isDark: isDark,
                      onTap: () {
                        ref.read(languageProvider.notifier).setLanguage(AppLanguage.english);
                      },
                    ),
                    _LanguageOptionCard(
                      language: AppLanguage.malay,
                      isSelected: activeLanguage == AppLanguage.malay,
                      isDark: isDark,
                      onTap: () {
                        ref.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Inventory Thresholds Section ───────────────────────────────
            _SectionCard(
              title: t.inventoryThresholds,
              icon: Icons.inventory_2_outlined,
              children: [
                Text(
                  t.inventoryThresholdsDesc,
                  style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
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
                              label: t.lowAlertThreshold,
                              placeholder: '300',
                              prefixIcon: Icons.warning_rounded,
                              isDark: isDark,
                            ),
                            keyboardType: TextInputType.number,
                            style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) return t.pick('Required', 'Wajib diisi');
                              final parsed = int.tryParse(val.trim());
                              if (parsed == null || parsed < 0) return t.pick('Invalid number', 'Nombor tidak sah');
                              return null;
                            },
                          ),
                        ),
                        SizedBox(
                          width: isNarrow ? double.infinity : 200,
                          child: TextFormField(
                            controller: _criticalCtrl,
                            decoration: _inputDecoration(
                              label: t.criticalAlertThreshold,
                              placeholder: '100',
                              prefixIcon: Icons.error_rounded,
                              isDark: isDark,
                            ),
                            keyboardType: TextInputType.number,
                            style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) return t.pick('Required', 'Wajib diisi');
                              final parsed = int.tryParse(val.trim());
                              if (parsed == null || parsed < 0) return t.pick('Invalid number', 'Nombor tidak sah');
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
              title: t.notifications,
              icon: Icons.notifications_outlined,
              children: [
                _ToggleSetting(
                  t.emailAlerts,
                  t.emailAlertsDesc,
                  _emailAlerts,
                  (v) => setState(() => _emailAlerts = v),
                ),
                const SizedBox(height: 14),
                _ToggleSetting(
                  t.pick(
                    'Stock & Monthly Order Alerts',
                    'Amaran Stok & Pesanan Bulanan',
                  ),
                  t.pick(
                    'Real-time low/out-of-stock alerts and recurring monthly supplier order reminders.',
                    'Amaran stok rendah/habis secara masa nyata serta peringatan pesanan bulanan kepada pembekal.',
                  ),
                  _stockAlertsEnabled,
                  (v) => setState(() => _stockAlertsEnabled = v),
                  key: const ValueKey('settings_stock_alerts_toggle'),
                ),
                const SizedBox(height: 14),
                Opacity(
                  opacity: _stockAlertsEnabled ? 1.0 : 0.5,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.pick(
                                'Monthly Supplier Order Day',
                                'Hari Pesanan Bulanan Pembekal',
                              ),
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: isDark ? Colors.white : AppColors.adminText,
                              ),
                            ),
                            Text(
                              t.pick(
                                'Reminder triggers every month on this day for suppliers without an order.',
                                'Peringatan dipaparkan setiap bulan pada hari ini bagi pembekal yang belum dipesan.',
                              ),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isDark
                                    ? Colors.white70
                                    : AppColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF17291F)
                              : const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? AppColors.mint.withValues(alpha: 0.25)
                                : AppColors.adminBorder,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            key: const ValueKey(
                              'settings_monthly_order_day_dropdown',
                            ),
                            value: _monthlyOrderDay.clamp(1, 28),
                            dropdownColor: isDark
                                ? const Color(0xFF17291F)
                                : Colors.white,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: isDark ? Colors.white : AppColors.adminText,
                              fontWeight: FontWeight.w600,
                            ),
                            items: [
                              for (int d = 1; d <= 28; d++)
                                DropdownMenuItem<int>(
                                  value: d,
                                  child: Text(
                                    t.pick('Day $d', 'Hari $d'),
                                  ),
                                ),
                            ],
                            onChanged: _stockAlertsEnabled
                                ? (val) {
                                    if (val != null) {
                                      setState(() => _monthlyOrderDay = val);
                                    }
                                  }
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const ValueKey('settings_view_alerts_button'),
                    onPressed: () => showStockAlertsPanel(
                      context,
                      onNavigate: (route) => GoRouter.maybeOf(context)?.go(route),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                      side: BorderSide(
                        color: isDark
                            ? AppColors.mint.withValues(alpha: 0.45)
                            : AppColors.forest.withValues(alpha: 0.4),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(Icons.notifications_active_outlined, size: 17),
                    label: Text(
                      t.pick('View Stock Alerts', 'Lihat Amaran Stok'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── AI Grading Section ─────────────────────────────────────────────
            _SectionCard(
              title: t.aiGrading,
              icon: Icons.auto_awesome_rounded,
              children: [
                _ToggleSetting(
                  t.autoGrading,
                  t.autoGradingDesc,
                  _autoGrading,
                  (v) => setState(() => _autoGrading = v),
                ),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(t.confidenceThreshold, style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText))),
                        Text('${_confidenceThreshold.toInt()}%', style: AppTextStyles.titleMedium.copyWith(color: isDark ? AppColors.mint : AppColors.forest)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.confidenceThresholdDesc,
                      style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
                    ),
                    Slider(
                      value: _confidenceThreshold,
                      min: 50, max: 99, divisions: 49,
                      activeColor: isDark ? AppColors.mint : AppColors.forest,
                      onChanged: (v) => setState(() => _confidenceThreshold = v),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Data & Sync Section ────────────────────────────────────────────
            _SectionCard(
              title: t.dataAndSync,
              icon: Icons.sync_rounded,
              children: [
                _ToggleSetting(
                  t.offlineMode,
                  t.offlineModeDesc,
                  _offlineMode,
                  (v) => setState(() => _offlineMode = v),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Admin User Manual Section ──────────────────────────────────────
            _SectionCard(
              title: t.pick('Admin User Manual', 'Manual Pengguna Admin'),
              icon: Icons.menu_book_rounded,
              children: [
                Text(
                  t.pick(
                    'Step-by-step guide covering Executive Overview, Inventory Part 1 & 2, Suppliers, Quotations, User Permissions, and System Settings.',
                    'Panduan langkah demi langkah merangkumi Paparan Eksekutif, Inventori Bahagian 1 & 2, Pembekal, Sebut Harga, Kebenaran Pengguna, dan Tetapan Sistem.',
                  ),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('admin_user_manual_button'),
                        onPressed: () {
                          debugPrint('[SystemSettingsScreen] Action: Opened Admin User Manual.');
                          showUserManualDialog(context, role: UserManualRole.admin);
                        },
                        icon: const Icon(Icons.menu_book_outlined, size: 18),
                        label: Text(
                          t.pick('Open Admin User Manual', 'Buka Manual Pengguna Admin'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                          side: BorderSide(
                            color: isDark
                                ? AppColors.mint.withValues(alpha: 0.4)
                                : AppColors.forest.withValues(alpha: 0.35),
                          ),
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      ElevatedButton.icon(
                        key: const ValueKey('admin_video_manual_button'),
                        onPressed: () {
                          debugPrint('[SystemSettingsScreen] Action: Opened Admin Video User Manual.');
                          showVideoManualDialog(context, role: UserManualRole.admin);
                        },
                        icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                        label: Text(
                          t.pick('Watch Video Manual', 'Tonton Video Manual'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                          foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Project Demonstration Video Section ──────────────────────────
            _SectionCard(
              title: t.pick(
                'Project Demonstration Video',
                'Video Demonstrasi Projek',
              ),
              icon: Icons.ondemand_video_rounded,
              children: [
                Text(
                  t.pick(
                    'Full English demonstration of MobileNet-Based Fruit Quality Inspection and Inventory Analytics Application (AgroGrade) presented by Nur Ainina binti Mat Diyan (DI240084), covering AI scanning, real-time inventory, quotations, and admin controls.',
                    'Video demonstrasi penuh MobileNet-Based Fruit Quality Inspection and Inventory Analytics Application (AgroGrade) dalam Bahasa Inggeris oleh Nur Ainina binti Mat Diyan (DI240084), merangkumi imbasan AI, inventori masa nyata, sebut harga, dan kawalan admin.',
                  ),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        key: const ValueKey('admin_demo_video_button'),
                        onPressed: () {
                          debugPrint(
                            '[SystemSettingsScreen] Action: Opened Project Demonstration Video.',
                          );
                          showProjectDemoVideoDialog(context);
                        },
                        icon: const Icon(Icons.play_circle_fill_rounded, size: 18),
                        label: Text(
                          t.pick(
                            'Watch Demo Video (EN)',
                            'Tonton Video Demonstrasi (EN)',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                          foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('admin_demo_video_download_button'),
                        onPressed: _downloadingDemo
                            ? null
                            : () async {
                                setState(() => _downloadingDemo = true);
                                debugPrint(
                                  '[SystemSettingsScreen] Action: Downloading Project Demonstration Video.',
                                );
                                await downloadProjectDemoVideo(context, t);
                                if (mounted) {
                                  setState(() => _downloadingDemo = false);
                                }
                              },
                        icon: _downloadingDemo
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: isDark ? AppColors.mint : AppColors.forest,
                                ),
                              )
                            : const Icon(Icons.download_rounded, size: 18),
                        label: Text(
                          t.pick(
                            'Download Video (.mp4)',
                            'Muat Turun Video (.mp4)',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                          side: BorderSide(
                            color: isDark
                                ? AppColors.mint.withValues(alpha: 0.4)
                                : AppColors.forest.withValues(alpha: 0.35),
                          ),
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Admin Web Portal Section ───────────────────────────────────
            _SectionCard(
              title: t.pick(
                'Admin Web Portal',
                'Portal Web Admin',
              ),
              icon: Icons.open_in_browser_rounded,
              children: [
                Text(
                  t.pick(
                    'For the best Admin experience with full charts, inventory tables, and exports, open the Admin portal in a desktop web browser or copy the link below.',
                    'Untuk pengalaman Admin terbaik dengan carta penuh, jadual inventori, dan eksport, buka portal Admin di pelayar web komputer atau salin pautan di bawah.',
                  ),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        key: const ValueKey('admin_settings_open_browser_button'),
                        onPressed: () => openAdminWebPortal(context, t),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: Text(
                          t.pick(
                            'Open in Web Browser',
                            'Buka di Pelayar Web',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                          foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('admin_settings_copy_link_button'),
                        onPressed: () => copyAdminWebPortalLink(context, t),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: Text(
                          t.pick(
                            'Copy Portal Link',
                            'Salin Pautan Portal',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                          side: BorderSide(
                            color: isDark
                                ? AppColors.mint.withValues(alpha: 0.4)
                                : AppColors.forest.withValues(alpha: 0.35),
                          ),
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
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
  final List<Widget> children;
  const _SectionCard({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(12),
        isDark: isDark,
        elevated: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: isDark ? AppColors.mint : AppColors.forest, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: isDark ? AppColors.mint.withValues(alpha: 0.12) : AppColors.adminBorder, height: 1),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _ToggleSetting extends StatelessWidget {
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleSetting(
    this.title,
    this.subtitle,
    this.value,
    this.onChanged, {
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText)),
              Text(subtitle, style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted)),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: isDark ? AppColors.mint : AppColors.forest,
        ),
      ],
    );
  }
}

class _LanguageOptionCard extends StatelessWidget {
  final AppLanguage language;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _LanguageOptionCard({
    required this.language,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isSelected
        ? (isDark ? AppColors.mint : AppColors.forest)
        : (isDark ? Colors.white12 : AppColors.adminBorder);
    final bgColor = isSelected
        ? (isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.forest.withValues(alpha: 0.08))
        : (isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: (isDark ? AppColors.mint : AppColors.forest).withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(language.flag, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Text(
              language.label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: isSelected
                    ? (isDark ? AppColors.mint : AppColors.forest)
                    : (isDark ? Colors.white : AppColors.adminText),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: isDark ? AppColors.mint : AppColors.forest,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
