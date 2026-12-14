import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/translations.dart';
import '../../../../shared/models/inventory_model.dart';
import 'inventory_form_dialog.dart';

class InventoryDetailsDialog extends ConsumerWidget {
  final InventoryModel item;
  const InventoryDetailsDialog({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);

    final goodPct = item.totalQty > 0
        ? ((item.good / item.totalQty) * 100).toStringAsFixed(1)
        : '0.0';
    final ripePct = item.totalQty > 0
        ? ((item.ripe / item.totalQty) * 100).toStringAsFixed(1)
        : '0.0';
    final unripePct = item.totalQty > 0
        ? ((item.unripe / item.totalQty) * 100).toStringAsFixed(1)
        : '0.0';
    final rottenPct = item.totalQty > 0
        ? ((item.rotten / item.totalQty) * 100).toStringAsFixed(1)
        : '0.0';

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.mint : AppColors.forest)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.inventory_2_rounded,
                          color: isDark ? AppColors.mint : AppColors.forest,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.fruit,
                            style: AppTextStyles.titleLarge.copyWith(
                              color: isDark ? Colors.white : AppColors.adminText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            item.batchId,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Overview Grid
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E3527) : const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : AppColors.adminBorder,
                  ),
                ),
                child: Column(
                  children: [
                    _buildInfoRow(t.pick('Inspection Date', 'Tarikh Pemeriksaan'),
                        DateFormat('dd/MM/yyyy').format(item.date), isDark),
                    const Divider(height: 16),
                    _buildInfoRow(
                        t.pick('Last Updated', 'Kemaskini Terakhir'),
                        DateFormat('dd/MM/yyyy HH:mm').format(item.lastUpdated),
                        isDark),
                    const Divider(height: 16),
                    _buildInfoRow(t.pick('Storage Location', 'Lokasi Simpanan'), item.location, isDark),
                    const Divider(height: 16),
                    _buildInfoRow(
                      t.supplier,
                      item.supplierName.isNotEmpty
                          ? item.supplierName
                          : t.pick('General / No Supplier', 'Umum / Tiada Pembekal'),
                      isDark,
                    ),
                    const Divider(height: 16),
                    _buildInfoRow(
                      t.pick('Stock Status', 'Status Stok'),
                      item.status,
                      isDark,
                      statusBadge: true,
                      t: t,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Quality Breakdown Progress & Cards
              Text(
                t.pick(
                  'Fruit Quality Breakdown (Total: ${item.totalQty} PCS)',
                  'Pecahan Kualiti Buah (Jumlah: ${item.totalQty} PCS)',
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.adminText,
                ),
              ),
              const SizedBox(height: 10),

              // Visual Segmented Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: [
                      if (item.good > 0)
                        Expanded(
                          flex: item.good,
                          child: Container(color: const Color(0xFF10B981)),
                        ),
                      if (item.ripe > 0)
                        Expanded(
                          flex: item.ripe,
                          child: Container(color: const Color(0xFFF59E0B)),
                        ),
                      if (item.unripe > 0)
                        Expanded(
                          flex: item.unripe,
                          child: Container(color: const Color(0xFFEAB308)),
                        ),
                      if (item.rotten > 0)
                        Expanded(
                          flex: item.rotten,
                          child: Container(color: const Color(0xFFEF4444)),
                        ),
                      if (item.totalQty == 0)
                        Expanded(
                          child: Container(color: Colors.grey.shade400),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 4 Stat Cards
              Row(
                children: [
                  Expanded(
                    child: _buildQualityStat(
                      label: t.good.toUpperCase(),
                      count: item.good,
                      pct: goodPct,
                      color: const Color(0xFF10B981),
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildQualityStat(
                      label: t.ripe.toUpperCase(),
                      count: item.ripe,
                      pct: ripePct,
                      color: const Color(0xFFF59E0B),
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildQualityStat(
                      label: t.unripe.toUpperCase(),
                      count: item.unripe,
                      pct: unripePct,
                      color: const Color(0xFFEAB308),
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildQualityStat(
                      label: t.rotten.toUpperCase(),
                      count: item.rotten,
                      pct: rottenPct,
                      color: const Color(0xFFEF4444),
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      showDialog(
                        context: context,
                        builder: (_) => InventoryFormDialog(existing: item),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(t.edit),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          isDark ? Colors.white : AppColors.adminText,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      backgroundColor:
                          isDark ? AppColors.mint : AppColors.forest,
                      foregroundColor: isDark
                          ? const Color(0xFF0D1B13)
                          : Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(t.close),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, bool isDark,
      {bool statusBadge = false, AppTranslations? t}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white60 : AppColors.adminTextMuted,
          ),
        ),
        if (statusBadge)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: value == 'Available'
                  ? const Color(0xFF10B981).withValues(alpha: 0.15)
                  : (value == 'Low Stock'
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.15)
                      : const Color(0xFFEF4444).withValues(alpha: 0.15)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              t != null ? t.translateStockStatus(value) : value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: value == 'Available'
                    ? const Color(0xFF10B981)
                    : (value == 'Low Stock'
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFFEF4444)),
              ),
            ),
          )
        else
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : AppColors.adminText,
            ),
          ),
      ],
    );
  }

  Widget _buildQualityStat({
    required String label,
    required int count,
    required String pct,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AppColors.adminText,
            ),
          ),
          Text(
            '$pct%',
            style: TextStyle(
              fontSize: 10,
              color: isDark ? Colors.white54 : AppColors.adminTextMuted,
            ),
          ),
        ],
      ),
    );
  }
}
