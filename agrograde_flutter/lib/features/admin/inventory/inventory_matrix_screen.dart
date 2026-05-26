import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/inventory_model.dart';
import '../../../core/providers/inventory_providers.dart';

class InventoryMatrixScreen extends ConsumerWidget {
  const InventoryMatrixScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventoryAsync = ref.watch(inventoryProvider);
    final isCompact = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 600;
              return Wrap(
                spacing: 16, runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Inventory Matrix', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.adminText)),
                      Text('Stock levels across all locations', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                    ],
                  ),
                  SizedBox(
                    width: compact ? double.infinity : null,
                    child: ElevatedButton.icon(
                      onPressed: () => _showInventoryDialog(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add Item'),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // ── Status Legend ──────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.adminBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('How status is determined:', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminText, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 20, runSpacing: 8,
                  children: [
                    _legendItem('Normal', AppColors.successLight, const Color(0xFF065F46), 'Qty > Low Threshold'),
                    _legendItem('Low', const Color(0xFFFEF3C7), const Color(0xFF92400E), 'Qty ≤ Low Threshold (default: 300)'),
                    _legendItem('Critical', const Color(0xFFFEE2E2), const Color(0xFF991B1B), 'Qty ≤ Critical Threshold (default: 100)'),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Data ──────────────────────────────────────────────────────────
          inventoryAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (items) {
              if (items.isEmpty) {
                return Center(
                  child: Column(
                    children: [
                      const SizedBox(height: 48),
                      Icon(Icons.inventory_2_outlined, size: 64, color: AppColors.adminTextFaint.withValues(alpha: 0.5)),
                      const SizedBox(height: 16),
                      Text('No inventory items yet', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminTextMuted)),
                      const SizedBox(height: 8),
                      Text('Click "Add Item" to register inventory.', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint)),
                    ],
                  ),
                );
              }
              if (isCompact) {
                return Column(children: items.asMap().entries.map((e) => _InventoryCard(item: e.value, index: e.key)).toList());
              }
              return Container(
                decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.adminBorder)),
                child: Column(
                  children: [
                    _TableHeader(),
                    ...items.asMap().entries.map((e) => _InventoryRow(item: e.value, isEven: e.key.isEven, index: e.key)),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  static Widget _legendItem(String label, Color bg, Color fg, String desc) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
          child: Text(label, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 6),
        Text(desc, style: TextStyle(color: AppColors.adminTextMuted, fontSize: 10)),
      ],
    );
  }

  static void _showInventoryDialog(BuildContext context, {InventoryModel? existing}) {
    showDialog(context: context, builder: (_) => _InventoryFormDialog(existing: existing));
  }
}

// ── Inventory Form Dialog ────────────────────────────────────────────────────

class _InventoryFormDialog extends ConsumerStatefulWidget {
  final InventoryModel? existing;
  const _InventoryFormDialog({this.existing});

  @override
  ConsumerState<_InventoryFormDialog> createState() => _InventoryFormDialogState();
}

class _InventoryFormDialogState extends ConsumerState<_InventoryFormDialog> {
  late final TextEditingController _fruitCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _lowCtrl;
  late final TextEditingController _criticalCtrl;
  String _selectedLocation = 'Warehouse A';
  bool _loading = false;

  final List<String> _locations = [
    'Warehouse A',
    'Warehouse B',
    'Warehouse C',
    'Cold Store 1',
    'Cold Store 2',
    'Outdoor Bay',
  ];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _fruitCtrl = TextEditingController(text: widget.existing?.fruit ?? '');
    _qtyCtrl = TextEditingController(text: widget.existing?.qty.toString() ?? '0');
    _lowCtrl = TextEditingController(text: (widget.existing?.lowThreshold ?? 300).toString());
    _criticalCtrl = TextEditingController(text: (widget.existing?.criticalThreshold ?? 100).toString());
    
    if (widget.existing != null && _locations.contains(widget.existing!.location)) {
      _selectedLocation = widget.existing!.location;
    }
  }

  @override
  void dispose() {
    _fruitCtrl.dispose();
    _qtyCtrl.dispose();
    _lowCtrl.dispose();
    _criticalCtrl.dispose();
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
        title: Text(_isEditing ? 'Edit Inventory Item' : 'Add Inventory Item', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _fruitCtrl, decoration: _inputDecor('Fruit Name (e.g., Apple Fuji)'), style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText)),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedLocation,
                decoration: _inputDecor('Location / Warehouse'),
                dropdownColor: Colors.white,
                items: _locations.map((loc) => DropdownMenuItem(value: loc, child: Text(loc))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedLocation = val);
                },
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
              ),
              const SizedBox(height: 16),
              TextField(controller: _qtyCtrl, decoration: _inputDecor('Quantity'), keyboardType: TextInputType.number, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: TextField(controller: _lowCtrl, decoration: _inputDecor('Low Threshold'), keyboardType: TextInputType.number, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText))),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: _criticalCtrl, decoration: _inputDecor('Critical Threshold'), keyboardType: TextInputType.number, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText))),
                ],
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
    if (_fruitCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fruit name is required')));
      return;
    }
    setState(() => _loading = true);
    try {
      final repo = ref.read(inventoryRepoProvider);
      final data = {
        'fruit': _fruitCtrl.text.trim(),
        'location': _selectedLocation,
        'qty': int.tryParse(_qtyCtrl.text.trim()) ?? 0,
        'lowThreshold': int.tryParse(_lowCtrl.text.trim()) ?? 300,
        'criticalThreshold': int.tryParse(_criticalCtrl.text.trim()) ?? 100,
      };
      if (_isEditing) {
        await repo.update(widget.existing!.id, data);
      } else {
        await repo.add(InventoryModel(
          id: '',
          fruit: data['fruit'] as String,
          location: data['location'] as String,
          qty: data['qty'] as int,
          lowThreshold: data['lowThreshold'] as int,
          criticalThreshold: data['criticalThreshold'] as int,
        ));
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
    }
    if (mounted) setState(() => _loading = false);
  }
}

// ── Table Header ─────────────────────────────────────────────────────────────

class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFFF9FAFB),
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
          border: Border(bottom: BorderSide(color: AppColors.adminBorder)),
        ),
        child: Row(
          children: [
            SizedBox(width: 32, child: Text('#', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8))),
            Expanded(child: Text('Fruit', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8))),
            SizedBox(width: 120, child: Text('Location', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8))),
            SizedBox(width: 80, child: Text('Qty', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8), textAlign: TextAlign.right)),
            SizedBox(width: 90, child: Text('Status', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8), textAlign: TextAlign.center)),
            const SizedBox(width: 48), // action column
          ],
        ),
      );
}

// ── Table Row ────────────────────────────────────────────────────────────────

class _InventoryRow extends ConsumerWidget {
  final InventoryModel item;
  final bool isEven;
  final int index;
  const _InventoryRow({required this.item, required this.isEven, required this.index});

  Color get _statusColor {
    switch (item.status) {
      case 'Critical': return const Color(0xFFFEE2E2);
      case 'Low':      return const Color(0xFFFEF3C7);
      default:         return AppColors.successLight;
    }
  }
  Color get _statusFg {
    switch (item.status) {
      case 'Critical': return const Color(0xFF991B1B);
      case 'Low':      return const Color(0xFF92400E);
      default:         return const Color(0xFF065F46);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: isEven ? Colors.white : const Color(0xFFFAFAFA),
          border: const Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
        ),
        child: Row(
          children: [
            SizedBox(width: 32, child: Text('${index + 1}.', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted))),
            Expanded(child: Text(item.fruit, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText))),
            SizedBox(width: 120, child: Text(item.location, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted))),
            SizedBox(width: 80, child: Text('${item.qty}', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText, fontWeight: FontWeight.w600), textAlign: TextAlign.right)),
            SizedBox(
              width: 90,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _statusColor, borderRadius: BorderRadius.circular(20)),
                  child: Text(item.status, style: AppTextStyles.labelSmall.copyWith(color: _statusFg)),
                ),
              ),
            ),
            SizedBox(
              width: 48,
              child: _RowActionMenu(item: item),
            ),
          ],
        ),
      );
}

// ── Inventory Card (compact) ─────────────────────────────────────────────────

class _InventoryCard extends ConsumerWidget {
  final InventoryModel item;
  final int index;
  const _InventoryCard({required this.item, required this.index});

  Color get _statusColor {
    switch (item.status) {
      case 'Critical': return const Color(0xFFFEE2E2);
      case 'Low':      return const Color(0xFFFEF3C7);
      default:         return AppColors.successLight;
    }
  }
  Color get _statusFg {
    switch (item.status) {
      case 'Critical': return const Color(0xFF991B1B);
      case 'Low':      return const Color(0xFF92400E);
      default:         return const Color(0xFF065F46);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.adminBorder)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('${index + 1}. ', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminTextMuted)),
                      Expanded(child: Text(item.fruit, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppColors.adminTextMuted),
                    const SizedBox(width: 4),
                    Text(item.location, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                  ]),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${item.qty} Qty', style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _statusColor, borderRadius: BorderRadius.circular(20)),
                  child: Text(item.status, style: AppTextStyles.labelSmall.copyWith(color: _statusFg, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(width: 4),
            _RowActionMenu(item: item),
          ],
        ),
      );
}

// ── Shared action menu for inventory rows ────────────────────────────────────

class _RowActionMenu extends ConsumerWidget {
  final InventoryModel item;
  const _RowActionMenu({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded, color: AppColors.adminTextMuted, size: 20),
        padding: EdgeInsets.zero,
        onSelected: (val) {
          if (val == 'edit') {
            showDialog(context: context, builder: (_) => _InventoryFormDialog(existing: item));
          } else if (val == 'delete') {
            _confirmDelete(context, ref);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit')])),
          const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFDC2626)), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Color(0xFFDC2626)))])),
        ],
      );

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Item?'),
        content: Text('Are you sure you want to delete "${item.fruit}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              ref.read(inventoryRepoProvider).delete(item.id);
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
