import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/translations.dart';
import '../../../../core/providers/inventory_providers.dart';
import '../../../../core/providers/supplier_providers.dart';
import '../../../../shared/models/incoming_inventory_model.dart';

const List<String> _incomingLocations = [
  'Warehouse A',
  'Warehouse B',
  'Warehouse C',
  'Cold Store 1',
  'Cold Store 2',
  'Outdoor Bay',
];

class IncomingStockFormDialog extends ConsumerStatefulWidget {
  final IncomingInventoryModel? existing;
  const IncomingStockFormDialog({super.key, this.existing});

  @override
  ConsumerState<IncomingStockFormDialog> createState() =>
      _IncomingStockFormDialogState();
}

class _IncomingStockFormDialogState
    extends ConsumerState<IncomingStockFormDialog> {
  final _formKey = GlobalKey<FormState>();

  String _selectedFruit = 'Pisang';
  late final TextEditingController _batchIdCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _doCtrl;
  late final TextEditingController _notesCtrl;
  late DateTime _arrivalDate;
  String? _selectedLocation;
  String? _selectedSupplierId;
  String? _selectedSupplierName;
  bool _loading = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;

    _selectedFruit = ex?.fruit ?? 'Pisang';

    if (ex != null && ex.batchId.isNotEmpty) {
      _batchIdCtrl = TextEditingController(text: ex.batchId);
    } else {
      final now = DateTime.now();
      final datePart = DateFormat('yyyyMMdd').format(now);
      final rand = (Random().nextInt(900) + 100).toString();
      _batchIdCtrl = TextEditingController(text: 'BATCH-IN-$datePart-$rand');
    }

    _qtyCtrl = TextEditingController(
        text: ex != null ? ex.receivedQty.toString() : '');
    _doCtrl = TextEditingController(text: ex?.deliveryOrderNo ?? '');
    _notesCtrl = TextEditingController(text: ex?.notes ?? '');
    _arrivalDate = ex?.arrivalDate ?? DateTime.now();

    final exLoc = ex?.location;
    if (exLoc != null && _incomingLocations.contains(exLoc)) {
      _selectedLocation = exLoc;
    } else {
      _selectedLocation = _incomingLocations.first;
    }

    _selectedSupplierId = ex?.supplierId;
    _selectedSupplierName = ex?.supplierName;
  }

  @override
  void dispose() {
    _batchIdCtrl.dispose();
    _qtyCtrl.dispose();
    _doCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final suppliersAsync = ref.watch(suppliersProvider);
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
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.local_shipping_rounded,
                        color: Color(0xFFF59E0B),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing
                                ? t.pick('Update Incoming Stock', 'Kemaskini Stok Masuk')
                                : t.pick('Receive New Stock from Supplier', 'Terima Stok Baru dari Pembekal'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleLarge.copyWith(
                              color: isDark ? Colors.white : AppColors.adminText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            t.pick(
                              'Part 1: Record newly arrived stock awaiting inspection',
                              'Bahagian 1: Rekod stok baru sampai yang belum diperiksa',
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                      color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Fruit & Batch ID
                Row(
                  children: [
                    // Fruit Dropdown (Pisang / Oren)
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Fruit Type', 'Jenis Buah'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.adminText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: _selectedFruit,
                            dropdownColor: isDark
                                ? const Color(0xFF14241B)
                                : Colors.white,
                            decoration: _buildFieldDecoration(
                              placeholder: t.pick('Select Fruit', 'Pilih Buah'),
                              prefixIcon: Icons.eco_rounded,
                              isDark: isDark,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Pisang',
                                child: Text('Pisang (Banana)'),
                              ),
                              DropdownMenuItem(
                                value: 'Oren',
                                child: Text('Oren (Orange)'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedFruit = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Batch ID
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Incoming Batch ID', 'Batch ID Masuk'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.adminText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _batchIdCtrl,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: _buildFieldDecoration(
                              placeholder: 'BATCH-IN-YYYYMMDD-01',
                              prefixIcon: Icons.tag_rounded,
                              isDark: isDark,
                            ),
                            validator: (val) => val == null || val.trim().isEmpty
                                ? t.pick('Please enter Batch ID', 'Sila masukkan Batch ID')
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Supplier
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.supplier,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    suppliersAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => TextFormField(
                        initialValue: _selectedSupplierName,
                        onChanged: (v) => _selectedSupplierName = v,
                        decoration: _buildFieldDecoration(
                          placeholder: t.pick('Supplier Name', 'Nama Pembekal'),
                          prefixIcon: Icons.local_shipping_rounded,
                          isDark: isDark,
                        ),
                      ),
                      data: (suppliers) {
                        final validIds = suppliers.map((s) => s.id).toSet();
                        final currentValue = (_selectedSupplierId != null &&
                                (_selectedSupplierId!.isEmpty ||
                                    validIds.contains(_selectedSupplierId)))
                            ? _selectedSupplierId
                            : null;
                        return DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: currentValue,
                          dropdownColor: isDark
                              ? const Color(0xFF14241B)
                              : Colors.white,
                          decoration: _buildFieldDecoration(
                            placeholder: t.pick('Select Supplier', 'Pilih Pembekal'),
                            prefixIcon: Icons.local_shipping_rounded,
                            isDark: isDark,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(
                                t.pick('General / Local Supplier', 'Umum / Pembekal Tempatan'),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...suppliers.map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text('${s.name} (${s.location})',
                                      overflow: TextOverflow.ellipsis),
                                )),
                          ],
                          onChanged: (val) {
                            setState(() {
                              _selectedSupplierId = val;
                              if (val == null || val.isEmpty) {
                                _selectedSupplierName = '';
                              } else {
                                final match = suppliers
                                    .where((s) => s.id == val)
                                    .firstOrNull;
                                _selectedSupplierName = match?.name ?? '';
                              }
                            });
                          },
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Quantity & DO Number
                Row(
                  children: [
                    // Kuantiti Sampai (PCS)
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Quantity Arrived (PCS)', 'Jumlah Sampai (PCS)'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.adminText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _qtyCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration: _buildFieldDecoration(
                              placeholder: t.pick('e.g. 500', 'cth: 500'),
                              prefixIcon: Icons.inventory_2_rounded,
                              isDark: isDark,
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return t.pick('Required', 'Wajib diisi');
                              }
                              final n = int.tryParse(val);
                              if (n == null || n <= 0) {
                                return t.pick('Quantity must be > 0', 'Kuantiti mesti > 0');
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Delivery Order No.
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('DO No. / Delivery Note', 'No. DO / Nota Penghantaran'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.adminText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _doCtrl,
                            decoration: _buildFieldDecoration(
                              placeholder: t.pick('e.g. DO-2026-998', 'cth: DO-2026-998'),
                              prefixIcon: Icons.receipt_long_rounded,
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Arrival Date & Location
                Row(
                  children: [
                    // Tarikh Sampai
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Arrival Date', 'Tarikh Sampai'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.adminText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _arrivalDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (picked != null) {
                                setState(() => _arrivalDate = picked);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1E3527)
                                    : const Color(0xFFF9FAFB),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.mint.withValues(alpha: 0.2)
                                      : AppColors.adminBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_month_rounded,
                                    size: 18,
                                    color: isDark
                                        ? AppColors.mint
                                        : AppColors.forest,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    DateFormat('dd/MM/yyyy')
                                        .format(_arrivalDate),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.adminText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Lokasi Simpanan
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Temporary Storage Location', 'Lokasi Simpanan Sementara'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.adminText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: _selectedLocation,
                            dropdownColor: isDark
                                ? const Color(0xFF14241B)
                                : Colors.white,
                            decoration: _buildFieldDecoration(
                              placeholder: t.pick('Select Location', 'Pilih Lokasi'),
                              prefixIcon: Icons.warehouse_rounded,
                              isDark: isDark,
                            ),
                            items: _incomingLocations
                                .map((loc) => DropdownMenuItem(
                                      value: loc,
                                      child: Text(loc,
                                          style: const TextStyle(fontSize: 13)),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedLocation = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Notes
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.pick('Additional Notes', 'Catatan Tambahan'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 2,
                      decoration: _buildFieldDecoration(
                        placeholder: t.pick(
                          'e.g. Direct delivery from cold storage truck...',
                          'Cth: Penghantaran terus dari lori sejuk beku...',
                        ),
                        prefixIcon: Icons.notes_rounded,
                        isDark: isDark,
                      ),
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
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor: const Color(0xFFF59E0B),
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
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        _isEditing
                            ? t.pick('Save Changes', 'Simpan Perubahan')
                            : t.pick('Register Incoming Stock', 'Daftar Stok Masuk'),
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

  InputDecoration _buildFieldDecoration({
    required String placeholder,
    IconData? prefixIcon,
    required bool isDark,
  }) {
    return InputDecoration(
      hintText: placeholder,
      hintStyle: TextStyle(
        fontSize: 13,
        color: isDark ? Colors.white38 : AppColors.adminTextFaint,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E3527) : const Color(0xFFF9FAFB),
      prefixIcon: prefixIcon != null
          ? Icon(
              prefixIcon,
              size: 18,
              color: const Color(0xFFF59E0B),
            )
          : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: isDark
              ? AppColors.mint.withValues(alpha: 0.2)
              : AppColors.adminBorder,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: isDark
              ? AppColors.mint.withValues(alpha: 0.2)
              : AppColors.adminBorder,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFFF59E0B),
          width: 2,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final receivedQty = int.parse(_qtyCtrl.text.trim());
    setState(() => _loading = true);

    try {
      final repo = ref.read(inventoryRepoProvider);
      final item = IncomingInventoryModel(
        id: widget.existing?.id ?? '',
        batchId: _batchIdCtrl.text.trim(),
        fruit: _selectedFruit,
        supplierId: _selectedSupplierId ?? '',
        supplierName: _selectedSupplierName ?? '',
        receivedQty: receivedQty,
        inspectedQty: widget.existing?.inspectedQty ?? 0,
        arrivalDate: _arrivalDate,
        location: _selectedLocation ?? 'Warehouse A',
        deliveryOrderNo: _doCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        lastUpdated: DateTime.now(),
      );

      if (_isEditing) {
        await repo.updateIncoming(widget.existing!.id, item);
      } else {
        await repo.addIncoming(item);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        final t = ref.read(translationsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${t.pick('Error', 'Ralat')}: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
