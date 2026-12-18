import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/shared/models/inspection_model.dart';
import 'package:agrograde/shared/models/supplier_model.dart';
import 'package:agrograde/features/admin/overview/services/overview_metrics_service.dart';

void main() {
  group('FASA 2: Executive Overview Metrics & Currency Tests (Good, Ripe, Unripe, Rotten)', () {
    test('Currency format correctly displays Malaysian Ringgit (RM1,500.00)', () {
      expect(ExecutiveOverviewMetrics.formatRinggitMalaysia(1500.0), 'RM1,500.00');
      expect(ExecutiveOverviewMetrics.formatRinggitMalaysia(0.0), 'RM0.00');
      expect(ExecutiveOverviewMetrics.formatRinggitMalaysia(24560.0), 'RM24,560.00');
      expect(ExecutiveOverviewMetrics.formatRinggitMalaysia(3200.5), 'RM3,200.50');
    });

    test('Handles empty dataset gracefully without NaN or errors', () {
      final metrics = ExecutiveOverviewMetrics.compute(
        rawInspections: [],
        rawSuppliers: [],
      );

      expect(metrics.totalInspections, 0);
      expect(metrics.defectRate, 0.0);
      expect(metrics.activeSuppliers, 0);
      expect(metrics.totalSuppliers, 0);
      expect(metrics.revenueAtRisk, 0.0);
      expect(metrics.formattedRevenueAtRisk, 'RM0.00');
      expect(metrics.goodCount, 0);
      expect(metrics.ripeCount, 0);
      expect(metrics.unripeCount, 0);
      expect(metrics.rottenCount, 0);
      expect(metrics.supplierPerformances, isEmpty);
    });

    test('Eliminates duplicate inspections by ID', () {
      final now = DateTime.now();
      final duplicateList = [
        InspectionModel(
          id: 'dup_1',
          staffId: 's1',
          staffName: 'Staff 1',
          supplierId: 'sup_1',
          supplierName: 'Farm A',
          fruit: 'Orange',
          grade: FruitGrade.a,
          status: InspectionStatus.good,
          aiConfidence: 0.95,
          timestamp: now,
        ),
        InspectionModel(
          id: 'dup_1', // Duplicate ID
          staffId: 's1',
          staffName: 'Staff 1',
          supplierId: 'sup_1',
          supplierName: 'Farm A',
          fruit: 'Orange',
          grade: FruitGrade.a,
          status: InspectionStatus.good,
          aiConfidence: 0.95,
          timestamp: now,
        ),
        InspectionModel(
          id: 'uniq_2',
          staffId: 's1',
          staffName: 'Staff 1',
          supplierId: 'sup_1',
          supplierName: 'Farm A',
          fruit: 'Apple',
          grade: FruitGrade.defective,
          status: InspectionStatus.rotten,
          aiConfidence: 0.88,
          timestamp: now,
        ),
      ];

      final metrics = ExecutiveOverviewMetrics.compute(
        rawInspections: duplicateList,
        rawSuppliers: [],
      );

      // Should only count 2 distinct inspections, not 3
      expect(metrics.totalInspections, 2);
      expect(metrics.goodCount, 1);
      expect(metrics.rottenCount, 1);
    });

    test('Computes Revenue at Risk accurately using fruit unit value and rotten-only risk', () {
      final now = DateTime.now();
      final inspections = [
        // 1 Apple rotten (0.20kg x RM6.20/kg = RM 1.24 * 1.0) = RM 1.24
        InspectionModel(
          id: 'i1',
          staffId: 's1',
          staffName: 'Inspector A',
          supplierId: 'sup_1',
          supplierName: 'Farm 1',
          fruit: 'Apple',
          grade: FruitGrade.defective,
          status: InspectionStatus.rotten,
          aiConfidence: 0.99,
          timestamp: now,
        ),
        // 1 Orange unripe (0.20kg x RM5.50/kg = RM 1.10 * 0.0) = RM 0.00
        InspectionModel(
          id: 'i2',
          staffId: 's1',
          staffName: 'Inspector A',
          supplierId: 'sup_1',
          supplierName: 'Farm 1',
          fruit: 'Orange',
          grade: FruitGrade.c,
          status: InspectionStatus.unripe,
          aiConfidence: 0.90,
          timestamp: now,
        ),
        // 1 Banana ripe (1.50kg x RM3.80/kg = RM 5.70 * 0.0) = RM 0.00
        InspectionModel(
          id: 'i3',
          staffId: 's1',
          staffName: 'Inspector A',
          supplierId: 'sup_1',
          supplierName: 'Farm 1',
          fruit: 'Banana',
          grade: FruitGrade.aPlus,
          status: InspectionStatus.ripe,
          aiConfidence: 0.97,
          timestamp: now,
        ),
      ];

      final metrics = ExecutiveOverviewMetrics.compute(
        rawInspections: inspections,
        rawSuppliers: [],
      );

      // Expected revenue at risk = 1.24 (only rotten Apple counts as loss)
      expect(metrics.revenueAtRisk, closeTo(1.24, 0.01));
      expect(metrics.formattedRevenueAtRisk, 'RM1.24');
      expect(metrics.totalInspectedValue, closeTo(8.04, 0.01));
      // Total 3 inspections, 2 with defects (1 unripe + 1 rotten)
      expect(metrics.totalInspections, 3);
      expect(metrics.defectRate, closeTo(66.67, 0.1));
      expect(metrics.rottenCount, 1);
      expect(metrics.unripeCount, 1);
      expect(metrics.ripeCount, 1);
    });

    test('Computes Supplier Performance accurately from inspections and active status', () {
      final now = DateTime.now();
      final suppliers = [
        const SupplierModel(
          id: 'sup_1',
          name: 'SunFresh Farms',
          contactEmail: 'contact@sunfresh.com',
          location: 'Johor',
          isActive: true,
          goodRate: 0.90,
          totalInspections: 10,
        ),
        const SupplierModel(
          id: 'sup_2',
          name: 'GreenValley Produce',
          contactEmail: 'contact@greenvalley.com',
          location: 'Pahang',
          isActive: false,
          goodRate: 0.70,
          totalInspections: 5,
        ),
      ];

      final inspections = [
        // SunFresh: 3 good/ripe, 1 rotten -> 4 total -> 75% good, 25% defect
        InspectionModel(
          id: 'i1',
          staffId: 's1',
          staffName: 'Staff',
          supplierId: 'sup_1',
          supplierName: 'SunFresh Farms',
          fruit: 'Apple',
          grade: FruitGrade.a,
          status: InspectionStatus.good,
          aiConfidence: 0.9,
          timestamp: now,
        ),
        InspectionModel(
          id: 'i2',
          staffId: 's1',
          staffName: 'Staff',
          supplierId: 'sup_1',
          supplierName: 'SunFresh Farms',
          fruit: 'Apple',
          grade: FruitGrade.a,
          status: InspectionStatus.ripe,
          aiConfidence: 0.9,
          timestamp: now,
        ),
        InspectionModel(
          id: 'i3',
          staffId: 's1',
          staffName: 'Staff',
          supplierId: 'sup_1',
          supplierName: 'SunFresh Farms',
          fruit: 'Apple',
          grade: FruitGrade.a,
          status: InspectionStatus.good,
          aiConfidence: 0.9,
          timestamp: now,
        ),
        InspectionModel(
          id: 'i4',
          staffId: 's1',
          staffName: 'Staff',
          supplierId: 'sup_1',
          supplierName: 'SunFresh Farms',
          fruit: 'Apple',
          grade: FruitGrade.defective,
          status: InspectionStatus.rotten,
          aiConfidence: 0.9,
          timestamp: now,
        ),
      ];

      final metrics = ExecutiveOverviewMetrics.compute(
        rawInspections: inspections,
        rawSuppliers: suppliers,
      );

      expect(metrics.activeSuppliers, 1);
      expect(metrics.totalSuppliers, 2);

      final sunFresh = metrics.supplierPerformances.firstWhere((s) => s.supplierName == 'SunFresh Farms');
      expect(sunFresh.totalInspections, 4);
      expect(sunFresh.goodRate, 75.0);
      expect(sunFresh.defectRate, 25.0);
    });
  });
}
