import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class InventoryMatrixScreen extends StatelessWidget {
  const InventoryMatrixScreen({super.key});

  static const _items = [
    {'fruit': 'Mango (Alphonso)', 'location': 'Warehouse A', 'qty': 1240, 'status': 'Normal'},
    {'fruit': 'Apple (Fuji)', 'location': 'Warehouse B', 'qty': 870, 'status': 'Normal'},
    {'fruit': 'Banana (Cavendish)', 'location': 'Cold Store 1', 'qty': 320, 'status': 'Low'},
    {'fruit': 'Strawberry (Camarosa)', 'location': 'Cold Store 2', 'qty': 50, 'status': 'Critical'},
    {'fruit': 'Orange (Navel)', 'location': 'Warehouse A', 'qty': 690, 'status': 'Normal'},
    {'fruit': 'Papaya (Solo)', 'location': 'Warehouse C', 'qty': 410, 'status': 'Normal'},
    {'fruit': 'Watermelon', 'location': 'Outdoor Bay', 'qty': 180, 'status': 'Low'},
  ];

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Inventory Matrix', style: AppTextStyles.headlineMedium.copyWith(color: AppColors.adminText)),
          Text('Stock levels across all locations', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
          const SizedBox(height: 20),
          if (isCompact)
            Column(
              children: _items.map((item) => _InventoryCard(item: item)).toList(),
            )
          else
            Container(
              decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.adminBorder)),
              child: Column(
                children: [
                  _TableHeader(),
                  ..._items.asMap().entries.map((e) => _InventoryRow(item: e.value, isEven: e.key.isEven)).toList(),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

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
            Expanded(child: Text('Fruit', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8))),
            SizedBox(width: 120, child: Text('Location', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8))),
            SizedBox(width: 80, child: Text('Qty', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8), textAlign: TextAlign.right)),
            SizedBox(width: 90, child: Text('Status', style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminTextMuted, letterSpacing: 0.8), textAlign: TextAlign.center)),
          ],
        ),
      );
}

class _InventoryRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool isEven;
  const _InventoryRow({required this.item, required this.isEven});

  Color get _statusColor {
    switch (item['status']) {
      case 'Critical': return const Color(0xFFFEE2E2);
      case 'Low':      return const Color(0xFFFEF3C7);
      default:         return AppColors.successLight;
    }
  }
  Color get _statusFg {
    switch (item['status']) {
      case 'Critical': return const Color(0xFF991B1B);
      case 'Low':      return const Color(0xFF92400E);
      default:         return const Color(0xFF065F46);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: isEven ? Colors.white : const Color(0xFFFAFAFA),
          border: const Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
        ),
        child: Row(
          children: [
            Expanded(child: Text(item['fruit'] as String, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText))),
            SizedBox(width: 120, child: Text(item['location'] as String, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted))),
            SizedBox(width: 80, child: Text('${item['qty']}', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText, fontWeight: FontWeight.w600), textAlign: TextAlign.right)),
            SizedBox(
              width: 90,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _statusColor, borderRadius: BorderRadius.circular(20)),
                  child: Text(item['status'] as String, style: AppTextStyles.labelSmall.copyWith(color: _statusFg)),
                ),
              ),
            ),
          ],
        ),
      );
}

class _InventoryCard extends StatelessWidget {
  final Map<String, dynamic> item;
  const _InventoryCard({required this.item});

  Color get _statusColor {
    switch (item['status']) {
      case 'Critical': return const Color(0xFFFEE2E2);
      case 'Low':      return const Color(0xFFFEF3C7);
      default:         return AppColors.successLight;
    }
  }
  Color get _statusFg {
    switch (item['status']) {
      case 'Critical': return const Color(0xFF991B1B);
      case 'Low':      return const Color(0xFF92400E);
      default:         return const Color(0xFF065F46);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.adminBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['fruit'] as String, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: AppColors.adminTextMuted),
                      const SizedBox(width: 4),
                      Text(item['location'] as String, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${item['qty']} Qty',
                  style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _statusColor, borderRadius: BorderRadius.circular(20)),
                  child: Text(item['status'] as String, style: AppTextStyles.labelSmall.copyWith(color: _statusFg, fontSize: 10)),
                ),
              ],
            ),
          ],
        ),
      );
}
