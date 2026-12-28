import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../core/localization/translations.dart';
import '../../../shared/models/supplier_model.dart';
import '../../../core/providers/supplier_providers.dart';

// Predefined Malaysian States/Territories for location data integrity
const List<String> _malaysianStates = [
  'Johor',
  'Kedah',
  'Kelantan',
  'Melaka',
  'Negeri Sembilan',
  'Pahang',
  'Penang',
  'Perak',
  'Perlis',
  'Sabah',
  'Sarawak',
  'Selangor',
  'Terengganu',
  'Kuala Lumpur',
  'Putrajaya',
  'Labuan',
];

class SupplierManagementScreen extends ConsumerWidget {
  const SupplierManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suppliersAsync = ref.watch(suppliersProvider);
    final goodRates = ref.watch(supplierGoodRatesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.supplierManagement,
                        style: AppTextStyles.headlineMedium.copyWith(
                          color: isDark ? Colors.white : AppColors.adminText,
                        ),
                      ),
                      Text(
                        t.pick('Manage your produce suppliers', 'Urus pembekal hasil pertanian anda'),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => context.go(AppRoutes.adminQuotation),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                          side: BorderSide(
                            color: isDark
                                ? AppColors.mint.withValues(alpha: 0.5)
                                : AppColors.forest,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        icon: const Icon(Icons.request_quote_rounded, size: 16),
                        label: Text(t.pick('Create Quotation', 'Buat Sebut Harga')),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          debugPrint(
                            '[SupplierManagementScreen] Action: "Add Supplier" clicked.',
                          );
                          _showSupplierDialog(context, ref);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.forest,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          minimumSize: Size.zero,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(t.pick('Add Supplier', 'Tambah Pembekal')),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          suppliersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) =>
                Center(child: Text('${t.pick('Error loading suppliers', 'Ralat memuatkan pembekal')}: $err')),
            data: (suppliers) {
              if (suppliers.isEmpty) {
                return Center(
                  child: Column(
                    children: [
                      const SizedBox(height: 48),
                      Icon(
                        Icons.local_shipping_outlined,
                        size: 64,
                        color: isDark
                            ? Colors.white38
                            : AppColors.adminTextFaint.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        t.pick('No suppliers yet', 'Tiada pembekal lagi'),
                        style: AppTextStyles.titleMedium.copyWith(
                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.pick('Click "Add Supplier" to register a new supplier.', 'Tekan "Tambah Pembekal" untuk mendaftar pembekal baharu.'),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white54 : AppColors.adminTextFaint,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final crossAxisCount = width >= 900
                      ? 3
                      : (width >= 550 ? 2 : 1);
                  final cardWidth =
                      (width - (crossAxisCount - 1) * 16) / crossAxisCount;

                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: suppliers
                        .map(
                          (supplier) => SizedBox(
                            width: cardWidth,
                            child: _SupplierGalleryCard(
                              supplier: supplier,
                              goodRate: goodRates[supplier.id] ??
                                  computeSupplierGoodRate(
                                    supplier: supplier,
                                    inspections: const [],
                                  ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  static void _showSupplierDialog(
    BuildContext context,
    WidgetRef ref, {
    SupplierModel? existing,
  }) {
    showDialog(
      context: context,
      builder: (_) => _SupplierFormDialog(existing: existing),
    );
  }
}

// ── Supplier Form Dialog (Add / Edit) ────────────────────────────────────────

class _SupplierFormDialog extends ConsumerStatefulWidget {
  final SupplierModel? existing;
  const _SupplierFormDialog({this.existing});

  @override
  ConsumerState<_SupplierFormDialog> createState() =>
      _SupplierFormDialogState();
}

class _SupplierFormDialogState extends ConsumerState<_SupplierFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  String? _selectedLocation;
  bool _isActive = true;
  bool _loading = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _emailCtrl = TextEditingController(
      text: widget.existing?.contactEmail ?? '',
    );

    // Validate if existing location matches predefined state; fallback if not
    final existingLoc = widget.existing?.location;
    if (existingLoc != null && _malaysianStates.contains(existingLoc)) {
      _selectedLocation = existingLoc;
    } else if (existingLoc != null && existingLoc.isNotEmpty) {
      // Find closest match or default to first
      _selectedLocation = _malaysianStates.firstWhere(
        (s) => s.toLowerCase() == existingLoc.toLowerCase().trim(),
        orElse: () => _malaysianStates.first,
      );
    } else {
      _selectedLocation = _malaysianStates.first;
    }

    _isActive = widget.existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  InputDecoration _buildDialogFieldDecoration({
    required BuildContext context,
    required String label,
    required String placeholder,
    IconData? prefixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      hintText: placeholder,
      labelStyle: TextStyle(
        color: isDark ? Colors.white70 : AppColors.adminTextMuted,
        fontSize: 13,
      ),
      hintStyle: TextStyle(
        color: isDark ? Colors.white38 : AppColors.adminTextFaint,
        fontSize: 14,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      filled: true,
      fillColor: isDark ? const Color(0xFF17291F) : const Color(0xFFF9FAFB),
      prefixIcon: prefixIcon != null
          ? Icon(
              prefixIcon,
              color: isDark ? AppColors.mint : AppColors.forest.withOpacity(0.8),
              size: 20,
            )
          : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: isDark ? AppColors.mint : AppColors.forest,
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDark
            ? BorderSide(color: Colors.white.withValues(alpha: 0.12))
            : BorderSide.none,
      ),
      titlePadding: const EdgeInsets.only(
        left: 24,
        right: 16,
        top: 16,
        bottom: 8,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.mint.withValues(alpha: 0.18) : AppColors.forest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_shipping_rounded,
                  color: isDark ? AppColors.mint : Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEditing
                        ? t.pick('Edit Supplier', 'Sunting Pembekal')
                        : t.pick('Add Supplier', 'Tambah Pembekal'),
                    style: AppTextStyles.titleLarge.copyWith(
                      color: isDark ? Colors.white : AppColors.adminText,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _isEditing
                        ? t.pick('Edit supplier details below', 'Sunting maklumat pembekal di bawah')
                        : t.pick('Add supplier details to get started', 'Masukkan maklumat pembekal untuk bermula'),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1B2E24) : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.close_rounded,
                color: isDark ? Colors.white70 : AppColors.adminText,
                size: 20,
              ),
            ),
          ),
        ],
      ),
      content: Container(
        width: double.maxFinite,
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: _buildDialogFieldDecoration(
                    context: context,
                    label: t.pick('Supplier Name *', 'Nama Pembekal *'),
                    placeholder: t.pick('Enter supplier name', 'Masukkan nama pembekal'),
                    prefixIcon: Icons.business,
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return t.pick('Please enter supplier name', 'Sila masukkan nama pembekal');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _emailCtrl,
                  decoration: _buildDialogFieldDecoration(
                    context: context,
                    label: t.pick('Contact Email *', 'Emel Hubungan *'),
                    placeholder: t.pick('Enter contact email', 'Masukkan emel hubungan'),
                    prefixIcon: Icons.email,
                  ),
                  keyboardType: TextInputType.emailAddress,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return t.pick('Please enter email address', 'Sila masukkan alamat emel');
                    }
                    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                    if (!regex.hasMatch(val.trim())) {
                      return t.pick('Please enter a valid email', 'Sila masukkan emel yang sah');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  value: _selectedLocation,
                  decoration: _buildDialogFieldDecoration(
                    context: context,
                    label: t.pick('Location / State *', 'Lokasi / Negeri *'),
                    placeholder: t.pick('Select location state', 'Pilih negeri lokasi'),
                    prefixIcon: Icons.location_on_rounded,
                  ),
                  dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  items: _malaysianStates
                      .map(
                        (state) => DropdownMenuItem(
                          value: state,
                          child: Text(
                            state,
                            style: TextStyle(
                              color: isDark ? Colors.white : AppColors.adminText,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedLocation = val);
                    }
                  },
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF17291F) : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.pick('Active Status', 'Status Aktif'),
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: isDark ? Colors.white : AppColors.adminText,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.pick('Allows staff to select this supplier', 'Membenarkan staf memilih pembekal ini'),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isActive,
                        activeColor: isDark ? AppColors.mint : AppColors.forest,
                        onChanged: (val) => setState(() => _isActive = val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(left: 24, right: 24, bottom: 20),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                    side: BorderSide(color: isDark ? AppColors.mint : AppColors.forest),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    t.cancel,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                    foregroundColor: isDark ? const Color(0xFF0D1B13) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                  ),
                  child: _loading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isDark ? const Color(0xFF0D1B13) : Colors.white,
                          ),
                        )
                      : Text(
                          _isEditing ? t.save : t.pick('Create', 'Cipta'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                      ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    debugPrint(
      '[SupplierManagementScreen/SupplierFormDialog] Action: Submitting supplier. Editing: $_isEditing',
    );
    try {
      final repo = ref.read(supplierRepoProvider);
      if (_isEditing) {
        await repo.update(widget.existing!.id, {
          'name': _nameCtrl.text.trim(),
          'contactEmail': _emailCtrl.text.trim(),
          'location': _selectedLocation,
          'isActive': _isActive,
        });
        debugPrint(
          '[SupplierManagementScreen/SupplierFormDialog] Success: Supplier details updated.',
        );
      } else {
        await repo.add(
          SupplierModel(
            id: '',
            name: _nameCtrl.text.trim(),
            contactEmail: _emailCtrl.text.trim(),
            location: _selectedLocation ?? 'Selangor',
            isActive: _isActive,
            goodRate: 0.0,
            totalInspections: 0,
          ),
        );
        debugPrint(
          '[SupplierManagementScreen/SupplierFormDialog] Success: New supplier created.',
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('[SupplierManagementScreen/SupplierFormDialog] Error: $e');
      if (mounted) {
        final t = ref.read(translationsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${t.pick('Error', 'Ralat')}: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }
}

// ── Supplier Gallery Card ────────────────────────────────────────────────────

class _SupplierGalleryCard extends ConsumerWidget {
  final SupplierModel supplier;
  final double goodRate;
  const _SupplierGalleryCard({
    required this.supplier,
    required this.goodRate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final statusColor = supplier.isActive
        ? (isDark ? AppColors.mint : const Color(0xFF065F46))
        : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B));
    final statusBgColor = supplier.isActive
        ? (isDark ? AppColors.mint.withValues(alpha: 0.18) : AppColors.successLight)
        : (isDark ? const Color(0xFF7F1D1D).withValues(alpha: 0.35) : const Color(0xFFFEE2E2));

    // Good rate color: green if >= 80, amber if >= 50, red otherwise
    final rateColor = goodRate >= 80
        ? (isDark ? AppColors.mint : AppColors.forest)
        : goodRate >= 50
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706))
        : (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626));

    return Container(
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
        elevated: true,
        isDark: isDark,
      ),
      child: Column(
        children: [
          // ── Top section: avatar + info ──────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(
              children: [
                // Supplier icon avatar
                CircleAvatar(
                  radius: 32,
                  backgroundColor: isDark
                      ? AppColors.mint.withValues(alpha: 0.18)
                      : AppColors.forest,
                  child: Icon(
                    Icons.business,
                    color: isDark ? AppColors.mint : Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                // Name
                Text(
                  supplier.name,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Email
                Text(
                  supplier.contactEmail,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Location
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 13,
                      color: isDark ? Colors.white60 : AppColors.adminTextFaint,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        supplier.location,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white60 : AppColors.adminTextFaint,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        supplier.isActive
                            ? t.pick('Active', 'Aktif')
                            : t.pick('Inactive', 'Tidak Aktif'),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // ── Stats row ──────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF14241B) : const Color(0xFFF8FAF8),
              borderRadius: BorderRadius.circular(10),
              border: isDark
                  ? Border.all(color: Colors.white.withValues(alpha: 0.08))
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    Text(
                      '${goodRate.toStringAsFixed(0)}%',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: rateColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      t.pick('Good Rate', 'Kadar Baik'),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? Colors.white60 : AppColors.adminTextMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 1,
                  height: 30,
                  color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
                ),
                Column(
                  children: [
                    Text(
                      '${supplier.totalInspections}',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isDark ? Colors.white : AppColors.adminText,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      t.pick('Inspections', 'Pemeriksaan'),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? Colors.white60 : AppColors.adminTextMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // ── Divider ────────────────────────────────────────────
          Container(
            height: 1,
            color: isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.adminBorder,
          ),
          // ── Action buttons row ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      debugPrint(
                        '[SupplierManagementScreen/SupplierCard] Action: "Edit" clicked for supplier: ${supplier.name} (${supplier.id})',
                      );
                      showDialog(
                        context: context,
                        builder: (_) => _SupplierFormDialog(existing: supplier),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: Text(t.edit, style: const TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? Colors.white70 : AppColors.adminTextMuted,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final newStatus = !supplier.isActive;
                      debugPrint(
                        '[SupplierManagementScreen/SupplierCard] Action: "Toggle Active Status" clicked for supplier: ${supplier.name} (${supplier.id}) to $newStatus',
                      );
                      try {
                        await ref.read(supplierRepoProvider).update(
                          supplier.id,
                          {'isActive': newStatus},
                        );
                        debugPrint(
                          '[SupplierManagementScreen/SupplierCard] Success: Status toggled to $newStatus.',
                        );
                      } catch (e) {
                        debugPrint(
                          '[SupplierManagementScreen/SupplierCard] Error toggling status: $e',
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${t.pick('Error', 'Ralat')}: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
                    icon: Icon(
                      supplier.isActive
                          ? Icons.block_rounded
                          : Icons.check_circle_outline,
                      size: 15,
                    ),
                    label: Text(
                      supplier.isActive
                          ? t.pick('Deactivate', 'Nyahaktif')
                          : t.pick('Activate', 'Aktifkan'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: supplier.isActive
                          ? (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626))
                          : (isDark ? AppColors.mint : const Color(0xFF065F46)),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      debugPrint(
                        '[SupplierManagementScreen/SupplierCard] Action: "Delete" clicked for supplier: ${supplier.name} (${supplier.id})',
                      );
                      _confirmDelete(context, ref);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 15),
                    label: Text(t.delete, style: const TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.read(translationsProvider);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isDark
              ? BorderSide(color: Colors.white.withValues(alpha: 0.12))
              : BorderSide.none,
        ),
        title: Text(
          t.pick('Delete Supplier?', 'Padam Pembekal?'),
          style: TextStyle(
            color: isDark ? Colors.white : AppColors.adminText,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          t.pick(
            'Are you sure you want to delete "${supplier.name}"? This action cannot be undone.',
            'Adakah anda pasti mahu memadam "${supplier.name}"? Tindakan ini tidak boleh dibatalkan.',
          ),
          style: TextStyle(
            color: isDark ? Colors.white70 : AppColors.adminTextMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              debugPrint(
                '[SupplierManagementScreen/DeleteDialog] Action: Cancel clicked.',
              );
              Navigator.pop(dialogContext);
            },
            child: Text(
              t.cancel,
              style: TextStyle(
                color: isDark ? Colors.white70 : AppColors.adminTextMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              debugPrint(
                '[SupplierManagementScreen/DeleteDialog] Action: Delete clicked for supplier: ${supplier.name} (${supplier.id})',
              );
              try {
                await ref.read(supplierRepoProvider).delete(supplier.id);
                debugPrint(
                  '[SupplierManagementScreen/DeleteDialog] Success: Supplier ${supplier.id} deleted.',
                );
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              } catch (e) {
                debugPrint(
                  '[SupplierManagementScreen/DeleteDialog] Error deleting supplier: $e',
                );
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text('${t.pick('Error', 'Ralat')}: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: Text(t.delete),
          ),
        ],
      ),
    );
  }
}
