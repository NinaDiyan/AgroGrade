import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/translations.dart';
import '../../../../core/providers/inventory_providers.dart';
import '../../../../shared/models/inventory_history_model.dart';

class InventoryHistoryDialog extends ConsumerStatefulWidget {
  final String? initialBatchId;
  const InventoryHistoryDialog({super.key, this.initialBatchId});

  @override
  ConsumerState<InventoryHistoryDialog> createState() =>
      _InventoryHistoryDialogState();
}

class _InventoryHistoryDialogState
    extends ConsumerState<InventoryHistoryDialog> {
  late final TextEditingController _batchFilterCtrl;
  DateTime? _selectedDate;
  String _selectedAction = 'ALL';

  @override
  void initState() {
    super.initState();
    _batchFilterCtrl =
        TextEditingController(text: widget.initialBatchId ?? '');
  }

  @override
  void dispose() {
    _batchFilterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final historyAsync = ref.watch(inventoryHistoryProvider);
    final t = ref.watch(translationsProvider);

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Title & Close ─────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.mint : AppColors.forest)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.history_rounded,
                          color: isDark ? AppColors.mint : AppColors.forest,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Inventory Transaction History', 'Sejarah Transaksi Inventori'),
                            style: AppTextStyles.titleLarge.copyWith(
                              color: isDark ? Colors.white : AppColors.adminText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            t.pick(
                              'Records of additions, updates, deletions & live scans',
                              'Rekod penambahan, pengemaskinian, pemadaman & imbasan live',
                            ),
                            style: AppTextStyles.bodySmall.copyWith(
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
              const SizedBox(height: 16),

              // ── Filter Bar ────────────────────────────────────────────────
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Batch search
                  SizedBox(
                    width: 220,
                    child: TextField(
                      controller: _batchFilterCtrl,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white : AppColors.adminText,
                      ),
                      decoration: InputDecoration(
                        hintText: t.pick('Search Batch ID / Fruit...', 'Cari Batch ID / Buah...'),
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? Colors.white38
                              : AppColors.adminTextFaint,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E3527)
                            : const Color(0xFFF3F4F6),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  // Date filter button
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setState(() => _selectedDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      _selectedDate == null
                          ? t.pick('Select Date', 'Pilih Tarikh')
                          : DateFormat('dd/MM/yyyy').format(_selectedDate!),
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      foregroundColor:
                          isDark ? Colors.white : AppColors.adminText,
                    ),
                  ),

                  if (_selectedDate != null)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      tooltip: t.pick('Clear date filter', 'Padam tapisan tarikh'),
                      onPressed: () => setState(() => _selectedDate = null),
                    ),

                  // Action type filter
                  DropdownButton<String>(
                    value: _selectedAction,
                    dropdownColor:
                        isDark ? const Color(0xFF192C21) : Colors.white,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white : AppColors.adminText,
                    ),
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(
                          value: 'ALL', child: Text(t.pick('All Types', 'Semua Jenis'))),
                      DropdownMenuItem(
                          value: 'ADD', child: Text(t.pick('Addition (ADD)', 'Penambahan (ADD)'))),
                      DropdownMenuItem(
                          value: 'UPDATE', child: Text(t.pick('Update (UPDATE)', 'Kemaskini (UPDATE)'))),
                      DropdownMenuItem(
                          value: 'DELETE', child: Text(t.pick('Deletion (DELETE)', 'Pemadaman (DELETE)'))),
                      DropdownMenuItem(
                          value: 'SCAN_DETECTION',
                          child: Text(t.pick('Fruit Scan (SCAN)', 'Imbasan Buah (SCAN)'))),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedAction = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── History List ──────────────────────────────────────────────
              Expanded(
                child: historyAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, stack) => Center(
                    child: Text(
                      t.pick('Error loading history records: $err', 'Ralat memuatkan rekod sejarah: $err'),
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                  data: (rawList) {
                    final search = _batchFilterCtrl.text.trim().toLowerCase();
                    final filtered = rawList.where((item) {
                      if (search.isNotEmpty) {
                        final matchBatch =
                            item.batchId.toLowerCase().contains(search);
                        final matchFruit =
                            item.fruit.toLowerCase().contains(search);
                        if (!matchBatch && !matchFruit) return false;
                      }
                      if (_selectedDate != null) {
                        final sameDate =
                            item.timestamp.year == _selectedDate!.year &&
                                item.timestamp.month == _selectedDate!.month &&
                                item.timestamp.day == _selectedDate!.day;
                        if (!sameDate) return false;
                      }
                      if (_selectedAction != 'ALL' &&
                          item.action != _selectedAction) {
                        return false;
                      }
                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.history_toggle_off_rounded,
                              size: 48,
                              color: isDark ? Colors.white38 : Colors.grey,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              t.pick('No history records found.', 'Tiada rekod sejarah ditemui.'),
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white70
                                    : AppColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => Divider(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.grey.shade200,
                        height: 1,
                      ),
                      itemBuilder: (context, i) {
                        final h = filtered[i];
                        return _buildHistoryRow(context, h, isDark, t);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryRow(
      BuildContext context, InventoryHistoryModel h, bool isDark, AppTranslations t) {
    Color actionColor;
    String actionLabel;
    IconData actionIcon;

    switch (h.action) {
      case 'ADD':
        actionColor = const Color(0xFF10B981);
        actionLabel = t.pick('ADD', 'TAMBAH');
        actionIcon = Icons.add_circle_outline_rounded;
        break;
      case 'UPDATE':
        actionColor = const Color(0xFF3B82F6);
        actionLabel = t.pick('UPDATE', 'KEMASKINI');
        actionIcon = Icons.edit_note_rounded;
        break;
      case 'DELETE':
        actionColor = const Color(0xFFEF4444);
        actionLabel = t.pick('DELETE', 'PADAM');
        actionIcon = Icons.delete_outline_rounded;
        break;
      case 'SCAN_DETECTION':
        actionColor = const Color(0xFF8B5CF6);
        actionLabel = t.pick('AI SCAN', 'IMBASAN AI');
        actionIcon = Icons.qr_code_scanner_rounded;
        break;
      default:
        actionColor = Colors.grey;
        actionLabel = h.action;
        actionIcon = Icons.sync_rounded;
    }

    final delta = h.quantityDelta;
    final deltaText = delta > 0 ? '+$delta' : '$delta';
    final deltaColor = delta > 0
        ? const Color(0xFF10B981)
        : (delta < 0 ? const Color(0xFFEF4444) : Colors.grey);

    final dateStr = DateFormat('dd/MM/yyyy HH:mm:ss').format(h.timestamp);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Action badge icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: actionColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(actionIcon, color: actionColor, size: 20),
          ),
          const SizedBox(width: 14),

          // Main details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: actionColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        actionLabel,
                        style: TextStyle(
                          color: actionColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E3527)
                            : const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        h.batchId.isNotEmpty ? h.batchId : 'N/A',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : AppColors.adminText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      h.fruit,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.adminText,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      dateStr,
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            isDark ? Colors.white54 : AppColors.adminTextFaint,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  h.changeDetails,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${t.pick('Stock', 'Stok')}: ${h.previousQty} ➔ ${h.newQty} ($deltaText)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: deltaColor,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${t.pick('By', 'Oleh')}: ${h.performedBy}',
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            isDark ? Colors.white38 : AppColors.adminTextFaint,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
