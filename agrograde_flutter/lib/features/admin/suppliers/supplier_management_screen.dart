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
                      onPressed: () {},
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
              final items = suppliers.isEmpty ? _mockSuppliers : suppliers;
              return Column(
                children: items.map((s) => _SupplierCard(supplier: s)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  static final _mockSuppliers = [
    SupplierModel(id: '1', name: 'GreenValley Farms', contactEmail: 'green@valley.com', location: 'Sabah', isActive: true, goodRate: 94.0, totalInspections: 1240),
    SupplierModel(id: '2', name: 'SunHarvest Co.', contactEmail: 'info@sunharvest.my', location: 'Johor', isActive: true, goodRate: 88.0, totalInspections: 980),
    SupplierModel(id: '3', name: 'TropiFresh', contactEmail: 'tropical@fresh.io', location: 'Selangor', isActive: true, goodRate: 91.0, totalInspections: 756),
    SupplierModel(id: '4', name: 'OrchardPro', contactEmail: 'pro@orchardmy.com', location: 'Perak', isActive: true, goodRate: 97.0, totalInspections: 1420),
    SupplierModel(id: '5', name: 'NaturaPick', contactEmail: 'natura@pick.co', location: 'Pahang', isActive: false, goodRate: 82.0, totalInspections: 430),
  ];
}

class _SupplierCard extends StatelessWidget {
  final SupplierModel supplier;
  const _SupplierCard({required this.supplier});

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.of(context).size.width < 600;

    if (isCompact) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.adminBorder),
        ),
        child: Column(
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
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(supplier.name, style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: supplier.isActive ? AppColors.successLight : const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          supplier.isActive ? 'Active' : 'Inactive',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: supplier.isActive ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded, color: AppColors.adminTextMuted),
                  onPressed: () {},
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${supplier.location} · ${supplier.contactEmail}',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
            ),
            const Divider(height: 20, color: AppColors.adminBorder),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${supplier.totalInspections} inspections',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
                Row(
                  children: [
                    Text(
                      '${supplier.goodRate.toStringAsFixed(0)}% ',
                      style: AppTextStyles.titleMedium.copyWith(color: AppColors.forest, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Good Rate',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: Row(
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
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        supplier.name,
                        style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: supplier.isActive ? AppColors.successLight : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(supplier.isActive ? 'Active' : 'Inactive',
                          style: AppTextStyles.labelSmall.copyWith(
                              color: supplier.isActive ? const Color(0xFF065F46) : const Color(0xFF991B1B))),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${supplier.location} · ${supplier.contactEmail}',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${supplier.goodRate.toStringAsFixed(0)}%',
                  style: AppTextStyles.titleLarge.copyWith(color: AppColors.forest)),
              Text('Good Rate', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
              const SizedBox(height: 4),
              Text('${supplier.totalInspections} inspections',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint, fontSize: 10)),
            ],
          ),
          const SizedBox(width: 12),
          IconButton(icon: const Icon(Icons.more_vert_rounded, color: AppColors.adminTextMuted), onPressed: () {}),
        ],
      ),
    );
  }
}
