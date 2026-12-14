import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/translations.dart';
import '../../../../core/providers/inventory_providers.dart';
import '../../../../core/providers/supplier_providers.dart';
import '../../../../shared/models/inventory_model.dart';
import '../../../../shared/models/supplier_model.dart';

const List<String> _warehouseLocations = [
  'Warehouse A',
  'Warehouse B',
  'Warehouse C',
  'Cold Store 1',
  'Cold Store 2',
  'Outdoor Bay',
];

const List<String> _commonFruits = [
  'Pisang',
  'Oren',
];

class InventoryFormDialog extends ConsumerStatefulWidget {
  final InventoryModel? existing;
  const InventoryFormDialog({super.key, this.existing});

  @override
  ConsumerState<InventoryFormDialog> createState() =>
      _InventoryFormDialogState();
}

class _InventoryFormDialogState extends ConsumerState<InventoryFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _fruitCtrl;
  late final TextEditingController _batchIdCtrl;
  late final TextEditingController _goodCtrl;
  late final TextEditingController _ripeCtrl;
  late final TextEditingController _unripeCtrl;
  late final TextEditingController _rottenCtrl;

  late DateTime _selectedDate;
  String? _selectedLocation;
  String? _selectedSupplierId;
  String? _selectedSupplierName;
  bool _loading = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;

    _fruitCtrl = TextEditingController(text: ex?.fruit ?? 'Pisang');

    // Auto-generate Batch ID if creating new
    if (ex != null && ex.batchId.isNotEmpty) {
      _batchIdCtrl = TextEditingController(text: ex.batchId);
    } else {
      final now = DateTime.now();
      final datePart = DateFormat('yyyyMMdd').format(now);
      final rand = (Random().nextInt(900) + 100).toString();
      _batchIdCtrl = TextEditingController(text: 'BATCH-$datePart-$rand');
    }

    _goodCtrl = TextEditingController(text: (ex?.good ?? 0).toString());
    _ripeCtrl = TextEditingController(text: (ex?.ripe ?? 0).toString());
    _unripeCtrl = TextEditingController(text: (ex?.unripe ?? 0).toString());
    _rottenCtrl = TextEditingController(text: (ex?.rotten ?? 0).toString());

    _selectedDate = ex?.date ?? DateTime.now();

    final exLoc = ex?.location;
    if (exLoc != null && _warehouseLocations.contains(exLoc)) {
      _selectedLocation = exLoc;
    } else {
      _selectedLocation = _warehouseLocations.first;
    }

    _selectedSupplierId = ex?.supplierId;
    _selectedSupplierName = ex?.supplierName;
  }

  @override
  void dispose() {
    _fruitCtrl.dispose();
    _batchIdCtrl.dispose();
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

  // Formula: TOTAL BIL (PCS) = GOOD + RIPE + UNRIPE + ROTTEN
  int get _calculatedTotal =>
      _goodQty + _ripeQty + _unripeQty + _rottenQty;

  String get _calculatedStatus =>
      InventoryModel.calculateStatus(_calculatedTotal);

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
        constraints: const BoxConstraints(maxWidth: 620),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Header ─────────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing
                              ? t.pick('Update Inventory Record', 'Kemaskini Rekod Inventori')
                              : t.pick('Register New Inventory Batch', 'Daftar Batch Inventori Baru'),
                          style: AppTextStyles.titleLarge.copyWith(
                            color: isDark ? Colors.white : AppColors.adminText,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isEditing
                              ? t.pick('Update quality breakdown and storage details', 'Kemaskini pecahan kualiti dan maklumat simpanan')
                              : t.pick('Record will sync to Firebase Firestore in real-time', 'Rekod akan disegerakkan ke Firebase Firestore secara real-time'),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? Colors.white70
                                : AppColors.adminTextMuted,
                          ),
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
                const SizedBox(height: 20),

                // ── Row 1: Fruit Name & Batch ID ────────────────────────────
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Item / Fruit Name', 'Item / Nama Buah'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.adminText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Autocomplete<String>(
                            initialValue:
                                TextEditingValue(text: _fruitCtrl.text),
                            optionsBuilder: (textEditingValue) {
                              if (textEditingValue.text.isEmpty) {
                                return _commonFruits;
                              }
                              return _commonFruits.where((option) => option
                                  .toLowerCase()
                                  .contains(
                                      textEditingValue.text.toLowerCase()));
                            },
                            onSelected: (selection) {
                              _fruitCtrl.text = selection;
                            },
                            fieldViewBuilder: (context, controller, focusNode,
                                onFieldSubmitted) {
                              _fruitCtrl.addListener(() {
                                if (controller.text != _fruitCtrl.text) {
                                  controller.text = _fruitCtrl.text;
                                }
                              });
                              controller.addListener(() {
                                _fruitCtrl.text = controller.text;
                              });
                              return TextFormField(
                                controller: controller,
                                focusNode: focusNode,
                                decoration: _buildFieldDecoration(
                                  placeholder: t.pick('e.g. Pisang, Oren', 'cth. Pisang, Oren'),
                                  prefixIcon: Icons.eco_rounded,
                                  isDark: isDark,
                                ),
                                validator: (val) => val == null || val.trim().isEmpty
                                    ? t.pick('Please enter fruit name', 'Sila masukkan nama buah')
                                    : null,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Batch ID',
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
                              placeholder: 'BATCH-YYYYMMDD-01',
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

                // ── Row 2: Tarikh & Location ─────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Inspection / Record Date', 'Tarikh Pemeriksaan / Rekod'),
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
                                initialDate: _selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (picked != null) {
                                setState(() => _selectedDate = picked);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14),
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
                                  const SizedBox(width: 10),
                                  Text(
                                    DateFormat('dd/MM/yyyy')
                                        .format(_selectedDate),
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
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.pick('Storage Location', 'Lokasi Simpanan'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : AppColors.adminText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _selectedLocation,
                            dropdownColor: isDark
                                ? const Color(0xFF14241B)
                                : Colors.white,
                            decoration: _buildFieldDecoration(
                              placeholder: t.pick('Select Location', 'Pilih Lokasi'),
                              prefixIcon: Icons.warehouse_rounded,
                              isDark: isDark,
                            ),
                            items: _warehouseLocations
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

                // ── Supplier selection ──────────────────────────────────────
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
                        return DropdownButtonFormField<String>(
                          value: _selectedSupplierId,
                          dropdownColor:
                              isDark ? const Color(0xFF14241B) : Colors.white,
                          decoration: _buildFieldDecoration(
                            placeholder: t.pick('Select Supplier', 'Pilih Pembekal'),
                            prefixIcon: Icons.local_shipping_rounded,
                            isDark: isDark,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(
                                t.pick('General / No Specific Supplier', 'Umum / Tiada Pembekal Khusus'),
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            ...suppliers.map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text('${s.name} (${s.location})',
                                      style: const TextStyle(fontSize: 13)),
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
                const SizedBox(height: 20),

                // ── Quality Category Inputs (4 categories) ──────────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF192C21)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : AppColors.adminBorder,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            t.pick('Fruit Quality Breakdown (PCS)', 'Pecahan Kualiti Buah (PCS)'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AppColors.adminText,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.mint.withValues(alpha: 0.15)
                                  : AppColors.mint.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t.pick('Auto-Calculate', 'Auto-Kalkulasi'),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF059669),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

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
                      const SizedBox(height: 16),

                      // ── Auto-Calculation Summary Box ──────────────────────
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0F1E16)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? AppColors.mint.withValues(alpha: 0.25)
                                : const Color(0xFFE2E8F0),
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
                                    const Icon(
                                      Icons.functions_rounded,
                                      size: 16,
                                      color: Color(0xFF10B981),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${t.pick('TOTAL QTY (PCS)', 'JUMLAH BIL (PCS)')}: $_calculatedTotal',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.adminText,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '= $_goodQty (G) + $_ripeQty (R) + $_unripeQty (U) + $_rottenQty (ROT)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontFamily: 'monospace',
                                    color: isDark
                                        ? Colors.white54
                                        : AppColors.adminTextMuted,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getStatusBadgeBg(_calculatedStatus, isDark),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                t.translateStockStatus(_calculatedStatus),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _getStatusBadgeFg(_calculatedStatus, isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── Submit / Cancel Buttons ────────────────────────────────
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
                        backgroundColor:
                            isDark ? AppColors.mint : AppColors.forest,
                        foregroundColor: isDark
                            ? const Color(0xFF0D1B13)
                            : Colors.white,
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
                            : t.pick('Add Inventory', 'Tambah Inventori'),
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
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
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
                const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            filled: true,
            fillColor: isDark
                ? const Color(0xFF1E3527)
                : Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: color.withValues(alpha: 0.4),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: color,
                width: 2,
              ),
            ),
          ),
          validator: (val) {
            if (val == null || val.trim().isEmpty) return '0';
            final n = int.tryParse(val);
            if (n == null || n < 0) return '≥0';
            return null;
          },
        ),
      ],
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
              color: isDark ? AppColors.mint : AppColors.forest,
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
        borderSide: BorderSide(
          color: isDark ? AppColors.mint : AppColors.forest,
          width: 2,
        ),
      ),
    );
  }

  Color _getStatusBadgeBg(String status, bool isDark) {
    switch (status) {
      case 'Available':
        return isDark
            ? const Color(0xFF10B981).withValues(alpha: 0.2)
            : const Color(0xFFD1FAE5);
      case 'Low Stock':
        return isDark
            ? const Color(0xFFF59E0B).withValues(alpha: 0.2)
            : const Color(0xFFFEF3C7);
      default:
        return isDark
            ? const Color(0xFFEF4444).withValues(alpha: 0.2)
            : const Color(0xFFFEE2E2);
    }
  }

  Color _getStatusBadgeFg(String status, bool isDark) {
    switch (status) {
      case 'Available':
        return const Color(0xFF10B981);
      case 'Low Stock':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFFEF4444);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final good = _goodQty;
    final ripe = _ripeQty;
    final unripe = _unripeQty;
    final rotten = _rottenQty;
    final total = good + ripe + unripe + rotten;

    setState(() => _loading = true);

    try {
      final repo = ref.read(inventoryRepoProvider);
      final newItem = InventoryModel(
        id: widget.existing?.id ?? '',
        batchId: _batchIdCtrl.text.trim(),
        fruit: _fruitCtrl.text.trim(),
        good: good,
        ripe: ripe,
        unripe: unripe,
        rotten: rotten,
        totalQty: total,
        date: _selectedDate,
        lastUpdated: DateTime.now(),
        supplierId: _selectedSupplierId ?? '',
        supplierName: _selectedSupplierName ?? '',
        location: _selectedLocation ?? 'Warehouse A',
        status: InventoryModel.calculateStatus(total),
      );

      if (_isEditing) {
        await repo.update(
          widget.existing!.id,
          newItem,
          previousItem: widget.existing,
        );
      } else {
        await repo.add(newItem);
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
