import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/translations.dart';
import '../../../core/providers/settings_providers.dart';
import '../../../core/providers/stock_alert_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';

Future<void> showStockAlertsPanel(
  BuildContext context, {
  void Function(String route)? onNavigate,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _StockAlertsDialog(onNavigate: onNavigate),
  );
}

class _StockAlertsDialog extends ConsumerWidget {
  final void Function(String route)? onNavigate;
  const _StockAlertsDialog({this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final settings = ref.watch(settingsProvider).maybeWhen(
          data: (s) => s,
          orElse: () => const SystemSettings(),
        );
    final alerts = ref.watch(stockAlertsProvider);
    final dismissed = ref.watch(dismissedStockAlertIdsProvider);
    final unreadCount = ref.watch(unreadStockAlertsCountProvider);
    final orderDay = settings.monthlyOrderDay.clamp(1, 28);

    final surfaceColor = isDark ? const Color(0xFF112017) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.beigeBorder;
    final titleColor = isDark ? Colors.white : AppColors.adminText;
    final mutedColor = isDark ? Colors.white70 : AppColors.adminTextMuted;
    final accentColor = isDark ? AppColors.mint : AppColors.forest;
    final maxHeight = MediaQuery.of(context).size.height * 0.82;

    return Dialog(
      backgroundColor: surfaceColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 500, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      color: accentColor,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                t.pick(
                                  'Stock Alerts & Notifications',
                                  'Amaran Stok & Pemberitahuan',
                                ),
                                style: AppTextStyles.titleMedium.copyWith(
                                  color: titleColor,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (unreadCount > 0) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.error,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t.pick(
                            'Real-time inventory & monthly supplier orders',
                            'Inventori masa nyata & pesanan bulanan pembekal',
                          ),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: mutedColor,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: t.pick('Close', 'Tutup'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: mutedColor, size: 20),
                  ),
                ],
              ),
            ),

            // Schedule bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF182D22) : AppColors.mintLight,
                border: Border.symmetric(
                  horizontal: BorderSide(color: borderColor),
                ),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.event_repeat_rounded,
                        size: 15,
                        color: accentColor,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          t.pick(
                            'Monthly Supplier Order: Day $orderDay of every month',
                            'Pesanan Bulanan Pembekal: Setiap hari ke-$orderDay setiap bulan',
                          ),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark ? Colors.white : AppColors.forest,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (unreadCount > 0)
                        TextButton(
                          key: const ValueKey('stock_alerts_mark_all_read'),
                          onPressed: () {
                            ref
                                .read(dismissedStockAlertIdsProvider.notifier)
                                .markAllRead(alerts.map((a) => a.id));
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: accentColor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            t.pick('Mark all read', 'Tandai dibaca'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      if (onNavigate != null)
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onNavigate!(AppRoutes.adminSettings);
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: mutedColor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            t.pick('Settings', 'Tetapan'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: !settings.stockAlertsEnabled
                  ? _EmptyState(
                      icon: Icons.notifications_off_outlined,
                      title: t.pick(
                        'Stock Alerts Paused',
                        'Amaran Stok Dijeda',
                      ),
                      subtitle: t.pick(
                        'Enable Stock & Monthly Order Alerts in System Settings to receive reminders.',
                        'Aktifkan Amaran Stok & Pesanan Bulanan di Tetapan Sistem untuk menerima peringatan.',
                      ),
                      isDark: isDark,
                      actionLabel: onNavigate != null
                          ? t.pick('Open Settings', 'Buka Tetapan')
                          : null,
                      onAction: onNavigate != null
                          ? () {
                              Navigator.of(context).pop();
                              onNavigate!(AppRoutes.adminSettings);
                            }
                          : null,
                    )
                  : alerts.isEmpty
                      ? _EmptyState(
                          icon: Icons.check_circle_outline_rounded,
                          title: t.pick(
                            'All stock levels are healthy',
                            'Semua paras stok berada dalam keadaan sihat',
                          ),
                          subtitle: t.pick(
                            'There are no active stock or monthly order alerts right now.',
                            'Tiada amaran stok atau pesanan bulanan aktif buat masa ini.',
                          ),
                          isDark: isDark,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(14),
                          shrinkWrap: true,
                          itemCount: alerts.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (ctx, idx) {
                            final alert = alerts[idx];
                            final isUnread = !dismissed.contains(alert.id) &&
                                alert.severity != StockAlertSeverity.info;
                            return _AlertCard(
                              alert: alert,
                              isUnread: isUnread,
                              isDark: isDark,
                              onAction: () {
                                ref
                                    .read(dismissedStockAlertIdsProvider.notifier)
                                    .markRead(alert.id);
                                Navigator.of(context).pop();
                                onNavigate?.call(alert.actionRoute);
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final StockAlertNotification alert;
  final bool isUnread;
  final bool isDark;
  final VoidCallback onAction;

  const _AlertCard({
    required this.alert,
    required this.isUnread,
    required this.isDark,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent;
    final IconData icon;
    switch (alert.severity) {
      case StockAlertSeverity.critical:
        accent = AppColors.error;
        icon = alert.type == StockAlertType.monthlyOrder
            ? Icons.event_busy_rounded
            : Icons.error_outline_rounded;
        break;
      case StockAlertSeverity.warning:
        accent = const Color(0xFFD97706);
        icon = alert.type == StockAlertType.monthlyOrder
            ? Icons.calendar_month_rounded
            : Icons.warning_amber_rounded;
        break;
      case StockAlertSeverity.info:
        accent = isDark ? AppColors.mint : AppColors.success;
        icon = Icons.check_circle_outline_rounded;
        break;
    }

    final cardBg = isDark
        ? accent.withValues(alpha: isUnread ? 0.14 : 0.08)
        : accent.withValues(alpha: isUnread ? 0.08 : 0.05);
    final borderCol = accent.withValues(alpha: isUnread ? 0.42 : 0.22);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 18),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  alert.badgeLabel,
                  style: TextStyle(
                    color: accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const Spacer(),
              if (isUnread)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            alert.title,
            style: AppTextStyles.titleMedium.copyWith(
              color: isDark ? Colors.white : AppColors.adminText,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            alert.message,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? Colors.white70 : AppColors.adminTextMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 14),
              label: Text(
                alert.actionLabel,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isDark ? AppColors.mint : AppColors.forest;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: accent.withValues(alpha: 0.7)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              color: isDark ? Colors.white : AppColors.adminText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? Colors.white70 : AppColors.adminTextMuted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.5)),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
