import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/supplier_model.dart';
import '../../../core/providers/supplier_providers.dart';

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
                children: suppliers.asMap().entries.map((e) => _SupplierCard(supplier: e.value, index: e.key)).toList(),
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
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  String _selectedState = 'Selangor';
  bool _isActive = true;
  bool _loading = false;

  final List<String> _states = [
    'Johor', 'Kedah', 'Kelantan', 'Melaka', 'Negeri Sembilan',
    'Pahang', 'Perak', 'Perlis', 'Pulau Pinang', 'Sabah',
    'Sarawak', 'Selangor', 'Terengganu', 'Kuala Lumpur',
    'Putrajaya', 'Labuan'
  ];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _emailCtrl = TextEditingController(text: widget.existing?.contactEmail ?? '');
    _isActive = widget.existing?.isActive ?? true;

    if (widget.existing != null) {
      final existingLoc = widget.existing!.location;
      // Just take the state name if it has ", MY" appended
      final cleanLoc = existingLoc.replaceAll(', MY', '').trim();
      if (_states.contains(cleanLoc)) {
        _selectedState = cleanLoc;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDecor(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(_isEditing ? 'Edit Supplier' : 'Add Supplier', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _nameCtrl, decoration: _inputDecor('Supplier Name (e.g., OrchardPro)'), style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText)),
              const SizedBox(height: 16),
              TextField(controller: _emailCtrl, decoration: _inputDecor('Contact Email'), keyboardType: TextInputType.emailAddress, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText)),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedState,
                decoration: _inputDecor('Location (State)'),
                dropdownColor: Colors.white,
                items: _states.map((st) => DropdownMenuItem(value: st, child: Text(st))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedState = val);
                },
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Active', style: TextStyle(fontSize: 14)),
                value: _isActive,
                activeColor: AppColors.forest,
                onChanged: (val) => setState(() => _isActive = val),
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: _loading ? null : _submit,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.forest, foregroundColor: Colors.white, minimumSize: const Size(80, 38)),
            child: _loading
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(_isEditing ? 'Save' : 'Create'),
          ),
        ],
      );

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supplier name is required')));
      return;
    }
    setState(() => _loading = true);
    try {
      final repo = ref.read(supplierRepoProvider);
      // Append country automatically
      final fullLocation = '$_selectedState, MY';
      
      if (_isEditing) {
        await repo.update(widget.existing!.id, {
          'name': _nameCtrl.text.trim(),
          'contactEmail': _emailCtrl.text.trim(),
          'location': fullLocation,
          'isActive': _isActive,
        });
      } else {
        await repo.add(SupplierModel(
          id: '',
          name: _nameCtrl.text.trim(),
          contactEmail: _emailCtrl.text.trim(),
          location: fullLocation,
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
  final SupplierModel supplier;
  final int index;
  const _SupplierCard({required this.supplier, required this.index});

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
              child: const Icon(Icons.local_shipping_rounded, color: AppColors.forest, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                spacing: 8, runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('${index + 1}.', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminTextMuted)),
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
          child: const Icon(Icons.local_shipping_rounded, color: AppColors.forest, size: 22),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text('${index + 1}. ', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminTextMuted)),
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
