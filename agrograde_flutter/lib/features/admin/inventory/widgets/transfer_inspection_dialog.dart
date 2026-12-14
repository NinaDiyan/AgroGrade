import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/translations.dart';
import '../../../../core/providers/inventory_providers.dart';
import '../../../../shared/models/incoming_inventory_model.dart';

class TransferInspectionDialog extends ConsumerStatefulWidget {
  final IncomingInventoryModel incomingItem;
  const TransferInspectionDialog({super.key, required this.incomingItem});

  @override
  ConsumerState<TransferInspectionDialog> createState() =>
      _TransferInspectionDialogState();
}

class _TransferInspectionDialogState
    extends ConsumerState<TransferInspectionDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _goodCtrl;
  late final TextEditingController _ripeCtrl;
  late final TextEditingController _unripeCtrl;
  late final TextEditingController _rottenCtrl;
  String _targetLocation = 'Warehouse A';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _goodCtrl = TextEditingController(text: '0');
    _ripeCtrl = TextEditingController(text: '0');
    _unripeCtrl = TextEditingController(text: '0');
    _rottenCtrl = TextEditingController(text: '0');
    _targetLocation = widget.incomingItem.location;
  }

  @override
  void dispose() {
    _goodCtrl.dispose();
    _ripeCtrl.dispose();
    _unripeCtrl.dispose();
    _rottenCtrl.dispose();
    super.dispose();
  }

  int get _goodQty => int.tryParse(_goodCtrl.text.trim()) ?? 0;
  int get _ripeQty => int.tryParse(_ripeCtrl.text.trim()) ?? 0;
  int get _unripeQty => int.tryParse(_unripeCtrl.text.trim()) ?? 0;
  int get _rottenQty => int.tryParse(_rottenCtrl.text.trim()) ?? 0;

  int get _totalInspected => _goodQty + _ripeQty + _unripeQty + _rottenQty;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final remaining = widget.incomingItem.remainingQty;
    final t = ref.watch(translationsProvider);

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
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
                            color: const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.fact_check_rounded,
                            color: Color(0xFF10B981),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.pick('Inspect & Transfer Stock (Part 2)', 'Pemeriksaan & Masuk Stok (Bahagian 2)'),
                              style: AppTextStyles.titleLarge.copyWith(
                                color: isDark ? Colors.white : AppColors.adminText,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              t.pick(
                                'Transfer quality inspection results directly to Part 2 database',
                                'Pindahkan hasil pemeriksaan kualiti terus ke pangkalan data Bahagian 2',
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
                      onPressed: () => Navigator.pop(context),
                      color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Source Batch Summary Card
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(
                                widget.incomingItem.fruit,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF14241B)
                                      : const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  widget.incomingItem.batchId,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${t.supplier}: ${widget.incomingItem.supplierName}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Divider(height: 1),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${t.pick('Total Arrived', 'Jumlah Sampai')}: ${widget.incomingItem.receivedQty} PCS',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white60
                                  : AppColors.adminTextMuted,
                            ),
                          ),
                          Text(
                            '${t.pick('Inspected', 'Sudah Diperiksa')}: ${widget.incomingItem.inspectedQty} PCS',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white60
                                  : AppColors.adminTextMuted,
                            ),
                          ),
                          Text(
                            '${t.pick('Uninspected Balance', 'Baki Belum Diperiksa')}: $remaining PCS',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Quality Breakdown Inputs
                Text(
                  t.pick('Enter Inspected Quantity Breakdown (PCS)', 'Masukkan Kuantiti Hasil Pemeriksaan (PCS)'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    // GOOD (Green)
                    Expanded(
                      child: _buildQualityInput(
                        label: t.good.toUpperCase(),
                        color: const Color(0xFF10B981),
                        controller: _goodCtrl,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 8),

                    // RIPE (Orange)
                    Expanded(
                      child: _buildQualityInput(
                        label: t.ripe.toUpperCase(),
                        color: const Color(0xFFF59E0B),
                        controller: _ripeCtrl,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 8),

                    // UNRIPE (Yellow)
                    Expanded(
                      child: _buildQualityInput(
                        label: t.unripe.toUpperCase(),
                        color: const Color(0xFFEAB308),
                        controller: _unripeCtrl,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 8),

                    // ROTTEN (Red)
                    Expanded(
                      child: _buildQualityInput(
                        label: t.rotten.toUpperCase(),
                        color: const Color(0xFFEF4444),
                        controller: _rottenCtrl,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Live Inspected Calculation Box
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F1E16) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _totalInspected > remaining
                          ? AppColors.error
                          : (isDark
                              ? AppColors.mint.withValues(alpha: 0.25)
                              : const Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _totalInspected > remaining
                                    ? Icons.error_outline_rounded
                                    : Icons.functions_rounded,
                                size: 16,
                                color: _totalInspected > remaining
                                    ? AppColors.error
                                    : const Color(0xFF10B981),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${t.pick('Inspected This Round', 'Jumlah Diperiksa Kali Ini')}: $_totalInspected PCS',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _totalInspected > remaining
                                      ? AppColors.error
                                      : (isDark
                                          ? Colors.white
                                          : AppColors.adminText),
                                ),
                              ),
                            ],
                          ),
                          if (_totalInspected > remaining)
                            Text(
                              t.pick(
                                'Error: Inspected quantity exceeds remaining stock ($remaining PCS)',
                                'Ralat: Kuantiti diperiksa melebihi baki stok ($remaining PCS)',
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.error,
                              ),
                            ),
                        ],
                      ),
                      Text(
                        '${t.pick('Remaining After', 'Baki Selepas Ini')}: ${(remaining - _totalInspected).clamp(0, remaining)} PCS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Target Storage Location in Bahagian 2
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.pick('Final Storage Location (Part 2)', 'Lokasi Simpanan Akhir (Bahagian 2)'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: _targetLocation,
                      dropdownColor:
                          isDark ? const Color(0xFF14241B) : Colors.white,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E3527)
                            : const Color(0xFFF9FAFB),
                        prefixIcon: const Icon(Icons.warehouse_rounded, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: isDark
                                ? AppColors.mint.withValues(alpha: 0.2)
                                : AppColors.adminBorder,
                          ),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'Warehouse A', child: Text('Warehouse A')),
                        DropdownMenuItem(
                            value: 'Warehouse B', child: Text('Warehouse B')),
                        DropdownMenuItem(
                            value: 'Cold Store 1', child: Text('Cold Store 1')),
                        DropdownMenuItem(
                            value: 'Cold Store 2', child: Text('Cold Store 2')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _targetLocation = val);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Submit / Cancel
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _loading ? null : () => Navigator.pop(context),
                      child: Text(
                        t.cancel,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white70
                              : AppColors.adminTextMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: (_loading ||
                              _totalInspected <= 0 ||
                              _totalInspected > remaining)
                          ? null
                          : _submit,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: _loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_alt_rounded, size: 18),
                      label: Text(
                        t.pick('Save Directly to Part 2', 'Simpan Terus ke Bahagian 2'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQualityInput({
    required String label,
    required Color color,
    required TextEditingController controller,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppColors.adminText,
          ),
          decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            filled: true,
            fillColor: isDark ? const Color(0xFF1E3527) : Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color.withValues(alpha: 0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final t = ref.read(translationsProvider);
    if (_totalInspected <= 0) return;
    if (_totalInspected > widget.incomingItem.remainingQty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.pick(
            'Inspected quantity exceeds remaining stock.',
            'Jumlah diperiksa melebihi baki stok yang tinggal.',
          )),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final repo = ref.read(inventoryRepoProvider);
      await repo.transferIncomingToInspected(
        incomingItem: widget.incomingItem,
        good: _goodQty,
        ripe: _ripeQty,
        unripe: _unripeQty,
        rotten: _rottenQty,
        targetLocation: _targetLocation,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.pick(
              '$_totalInspected PCS inspected & saved directly to Part 2 (Inventory Database)!',
              '$_totalInspected PCS berjaya diperiksa & disimpan terus ke Bahagian 2 (Database Inventori)!',
            )),
            backgroundColor: AppColors.forest,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.pick('Error transferring stock: $e', 'Ralat memindahkan stok: $e')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
