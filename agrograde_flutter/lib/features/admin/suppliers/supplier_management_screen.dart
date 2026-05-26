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
                      Text('Supplier Management', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.adminText)),
                      Text('Manage your produce suppliers', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                    ],
                  ),
                  SizedBox(
                    width: isCompact ? double.infinity : null,
                    child: ElevatedButton.icon(
                      onPressed: () => _showSupplierDialog(context, ref),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add Supplier'),
                    ),
                  ),
                ],
              );
            }
          ),
          const SizedBox(height: 20),
          suppliersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error loading suppliers: $err')),
            data: (suppliers) {
              if (suppliers.isEmpty) {
                return Center(
                  child: Column(
                    children: [
                      const SizedBox(height: 48),
                      Icon(Icons.local_shipping_outlined, size: 64, color: AppColors.adminTextFaint.withValues(alpha: 0.5)),
                      const SizedBox(height: 16),
                      Text('No suppliers yet', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminTextMuted)),
                      const SizedBox(height: 8),
                      Text('Click "Add Supplier" to register a new supplier.', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint)),
                    ],
                  ),
                );
              }
              return Column(
                children: suppliers.asMap().entries.map((e) {
                  return _SupplierCard(index: e.key + 1, supplier: e.value);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  static void _showSupplierDialog(BuildContext context, WidgetRef ref, {SupplierModel? existing}) {
    showDialog(context: context, builder: (_) => _SupplierFormDialog(existing: existing));
  }
}

// ── Supplier Form Dialog (Add / Edit) ────────────────────────────────────────

class _SupplierFormDialog extends ConsumerStatefulWidget {
  final SupplierModel? existing;
  const _SupplierFormDialog({this.existing});

  @override
  ConsumerState<_SupplierFormDialog> createState() => _SupplierFormDialogState();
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
    _emailCtrl = TextEditingController(text: widget.existing?.contactEmail ?? '');
    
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
      labelStyle: const TextStyle(color: AppColors.adminTextMuted, fontSize: 13),
      hintStyle: const TextStyle(color: AppColors.adminTextFaint, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.adminBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.adminBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.forest, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.error)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.error, width: 1.5)),
    );
  }

  Widget _buildFormRow({
    required IconData icon,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.forest.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.forest, size: 22),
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
        titlePadding: const EdgeInsets.only(left: 24, right: 16, top: 16, bottom: 8),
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
                  child: const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 22),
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
                      _isEditing ? 'Edit supplier details below' : 'Add supplier details to get started',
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
                child: const Icon(Icons.close_rounded, color: AppColors.adminText, size: 20),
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
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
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
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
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
                    icon: Icons.location_on,
                    child: DropdownButtonFormField<String>(
                      value: _selectedLocation,
                      decoration: _buildDialogFieldDecoration(
                        label: 'Location / State *',
                        placeholder: 'Select location state',
                      ),
                      dropdownColor: Colors.white,
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                      items: _malaysianStates.map((state) => DropdownMenuItem(
                        value: state,
                        child: Text(state),
                      )).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedLocation = val);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                    label: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.forest,
                      side: const BorderSide(color: AppColors.forest),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _submit,
                    icon: _loading ? const SizedBox.shrink() : const Icon(Icons.save_rounded, size: 18),
                    label: _loading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(_isEditing ? 'Save Supplier' : 'Create Supplier', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.forest,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
    try {
      final repo = ref.read(supplierRepoProvider);
      if (_isEditing) {
        await repo.update(widget.existing!.id, {
          'name': _nameCtrl.text.trim(),
          'contactEmail': _emailCtrl.text.trim(),
          'location': _selectedLocation,
          'isActive': _isActive,
        });
      } else {
        await repo.add(SupplierModel(
          id: '',
          name: _nameCtrl.text.trim(),
          contactEmail: _emailCtrl.text.trim(),
          location: _selectedLocation ?? 'Selangor',
          isActive: _isActive,
          goodRate: 0.0,
          totalInspections: 0,
        ));
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
    }
    if (mounted) setState(() => _loading = false);
  }
}

// ── Supplier Card ────────────────────────────────────────────────────────────

class _SupplierCard extends ConsumerWidget {
  final int index;
  final SupplierModel supplier;
  const _SupplierCard({required this.index, required this.supplier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCompact = MediaQuery.of(context).size.width < 600;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: isCompact ? _buildCompact(context, ref) : _buildWide(context, ref),
    );
  }

  Widget _buildCompact(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: AppColors.mintLight, borderRadius: BorderRadius.circular(8)),
              child: Center(
                child: Text(
                  '#$index',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.forest, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                spacing: 8, runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(supplier.name, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText)),
                  _StatusBadge(isActive: supplier.isActive),
                ],
              ),
            ),
            _ActionMenu(supplier: supplier),
          ],
        ),
        const SizedBox(height: 12),
        Text('${supplier.location} · ${supplier.contactEmail}', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
        const Divider(height: 20, color: AppColors.adminBorder),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${supplier.totalInspections} inspections', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
            Row(children: [
              Text('${supplier.goodRate.toStringAsFixed(0)}% ', style: AppTextStyles.titleMedium.copyWith(color: AppColors.forest, fontWeight: FontWeight.bold)),
              Text('Good Rate', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
            ]),
          ],
        ),
      ],
    );
  }

  Widget _buildWide(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: AppColors.mintLight, borderRadius: BorderRadius.circular(12)),
          child: Center(
            child: Text(
              '#$index',
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.forest, fontSize: 15),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Flexible(child: Text(supplier.name, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                _StatusBadge(isActive: supplier.isActive),
              ]),
              const SizedBox(height: 4),
              Text('${supplier.location} · ${supplier.contactEmail}', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${supplier.goodRate.toStringAsFixed(0)}%', style: AppTextStyles.titleLarge.copyWith(color: AppColors.forest)),
            Text('Good Rate', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
            const SizedBox(height: 4),
            Text('${supplier.totalInspections} inspections', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint, fontSize: 10)),
          ],
        ),
        const SizedBox(width: 12),
        _ActionMenu(supplier: supplier),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: isActive ? AppColors.successLight : const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          isActive ? 'Active' : 'Inactive',
          style: AppTextStyles.labelSmall.copyWith(color: isActive ? const Color(0xFF065F46) : const Color(0xFF991B1B), fontSize: 9),
        ),
      );
}

class _ActionMenu extends ConsumerWidget {
  final SupplierModel supplier;
  const _ActionMenu({required this.supplier});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded, color: AppColors.adminTextMuted),
        onSelected: (val) {
          if (val == 'edit') {
            showDialog(context: context, builder: (_) => _SupplierFormDialog(existing: supplier));
          } else if (val == 'toggle') {
            ref.read(supplierRepoProvider).update(supplier.id, {'isActive': !supplier.isActive});
          } else if (val == 'delete') {
            _confirmDelete(context, ref);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit')])),
          PopupMenuItem(value: 'toggle', child: Row(children: [Icon(supplier.isActive ? Icons.block_rounded : Icons.check_circle_outline, size: 16), const SizedBox(width: 8), Text(supplier.isActive ? 'Deactivate' : 'Activate')])),
          const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFDC2626)), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Color(0xFFDC2626)))])),
        ],
      );

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Supplier?'),
        content: Text('Are you sure you want to delete "${supplier.name}"? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              ref.read(supplierRepoProvider).delete(supplier.id);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
