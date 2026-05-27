import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 600;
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
                        'Supplier Management',
                        style: AppTextStyles.headlineMedium.copyWith(
                          color: AppColors.adminText,
                        ),
                      ),
                      Text(
                        'Manage your produce suppliers',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.adminTextMuted,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    width: isCompact ? double.infinity : null,
                    child: ElevatedButton.icon(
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
                      label: const Text('Add Supplier'),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          suppliersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) =>
                Center(child: Text('Error loading suppliers: $err')),
            data: (suppliers) {
              if (suppliers.isEmpty) {
                return Center(
                  child: Column(
                    children: [
                      const SizedBox(height: 48),
                      Icon(
                        Icons.local_shipping_outlined,
                        size: 64,
                        color: AppColors.adminTextFaint.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No suppliers yet',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.adminTextMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Click "Add Supplier" to register a new supplier.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.adminTextFaint,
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
                            child: _SupplierGalleryCard(supplier: supplier),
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
    required String label,
    required String placeholder,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: placeholder,
      labelStyle: const TextStyle(
        color: AppColors.adminTextMuted,
        fontSize: 13,
      ),
      hintStyle: const TextStyle(color: AppColors.adminTextFaint, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      floatingLabelBehavior: FloatingLabelBehavior.always,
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
        borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

  Widget _buildFormRow({required IconData icon, required Widget child}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0EE),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: const Color(0xFF1A3C34), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(child: child),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
              decoration: const BoxDecoration(
                color: AppColors.forest,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_shipping_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing ? 'Edit Supplier' : 'Add Supplier',
                  style: AppTextStyles.titleLarge.copyWith(
                    color: AppColors.adminText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isEditing
                      ? 'Edit supplier details below'
                      : 'Add supplier details to get started',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.adminTextMuted,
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
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.close_rounded,
              color: AppColors.adminText,
              size: 20,
            ),
          ),
        ),
      ],
    ),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              _buildFormRow(
                icon: Icons.business,
                child: TextFormField(
                  controller: _nameCtrl,
                  decoration: _buildDialogFieldDecoration(
                    label: 'Supplier Name *',
                    placeholder: 'Enter supplier name',
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter supplier name';
                    }
                    return null;
                  },
                ),
              ),
              _buildFormRow(
                icon: Icons.email,
                child: TextFormField(
                  controller: _emailCtrl,
                  decoration: _buildDialogFieldDecoration(
                    label: 'Contact Email *',
                    placeholder: 'Enter contact email',
                  ),
                  keyboardType: TextInputType.emailAddress,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter email address';
                    }
                    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                    if (!regex.hasMatch(val.trim())) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
              ),
              _buildFormRow(
                icon: Icons.location_on_rounded,
                child: DropdownButtonFormField<String>(
                  value: _selectedLocation,
                  decoration: _buildDialogFieldDecoration(
                    label: 'Location / State *',
                    placeholder: 'Select location state',
                  ),
                  dropdownColor: Colors.white,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.adminText,
                  ),
                  items: _malaysianStates
                      .map(
                        (state) =>
                            DropdownMenuItem(value: state, child: Text(state)),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedLocation = val);
                    }
                  },
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.adminBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Status',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.adminText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Allows staff to select this supplier',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isActive,
                      activeColor: AppColors.forest,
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
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 18),
                label: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.forest,
                  side: const BorderSide(color: AppColors.forest),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox.shrink()
                    : const Icon(Icons.save_rounded, size: 18),
                label: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isEditing ? 'Save Supplier' : 'Create Supplier',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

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
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
    }
    if (mounted) setState(() => _loading = false);
  }
}

// ── Supplier Gallery Card ────────────────────────────────────────────────────

class _SupplierGalleryCard extends ConsumerWidget {
  final SupplierModel supplier;
  const _SupplierGalleryCard({required this.supplier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = supplier.isActive
        ? const Color(0xFF065F46)
        : const Color(0xFF991B1B);
    final statusBgColor = supplier.isActive
        ? AppColors.successLight
        : const Color(0xFFFEE2E2);

    // Good rate color: green if >= 80, amber if >= 50, red otherwise
    final rateColor = supplier.goodRate >= 80
        ? AppColors.forest
        : supplier.goodRate >= 50
        ? const Color(0xFFD97706)
        : const Color(0xFFDC2626);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.adminBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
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
                  backgroundColor: AppColors.forest,
                  child: const Icon(
                    Icons.business,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                // Name
                Text(
                  supplier.name,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.adminText,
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
                    color: AppColors.adminTextMuted,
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
                    const Icon(
                      Icons.location_on_rounded,
                      size: 13,
                      color: AppColors.adminTextFaint,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        supplier.location,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.adminTextFaint,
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
                        supplier.isActive ? 'Active' : 'Inactive',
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
              color: const Color(0xFFF8FAF8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    Text(
                      '${supplier.goodRate.toStringAsFixed(0)}%',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: rateColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'Good Rate',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.adminTextMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                Container(width: 1, height: 30, color: AppColors.adminBorder),
                Column(
                  children: [
                    Text(
                      '${supplier.totalInspections}',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.adminText,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'Inspections',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.adminTextMuted,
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
          Container(height: 1, color: AppColors.adminBorder),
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
                    label: const Text('Edit', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.adminTextMuted,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 24, color: AppColors.adminBorder),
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
                              content: Text('Error: $e'),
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
                      supplier.isActive ? 'Deactivate' : 'Activate',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: supplier.isActive
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF065F46),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 24, color: AppColors.adminBorder),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      debugPrint(
                        '[SupplierManagementScreen/SupplierCard] Action: "Delete" clicked for supplier: ${supplier.name} (${supplier.id})',
                      );
                      _confirmDelete(context, ref);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 15),
                    label: const Text('Delete', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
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
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Supplier?'),
        content: Text(
          'Are you sure you want to delete "${supplier.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              debugPrint(
                '[SupplierManagementScreen/DeleteDialog] Action: Cancel clicked.',
              );
              Navigator.pop(dialogContext);
            },
            child: const Text('Cancel'),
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
                      content: Text('Error: $e'),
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
