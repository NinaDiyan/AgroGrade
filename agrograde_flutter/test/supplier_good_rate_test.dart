import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/providers/supplier_providers.dart';
import 'package:agrograde/shared/models/inspection_model.dart';
import 'package:agrograde/shared/models/supplier_model.dart';

void main() {
  SupplierModel makeSupplier({
    String id = 'sup_1',
    String name = 'Lotus',
    double goodRate = 0.0,
    int totalInspections = 0,
  }) =>
      SupplierModel(
        id: id,
        name: name,
        contactEmail: 'lotus@gmail.com',
        location: 'Johor',
        isActive: true,
        goodRate: goodRate,
        totalInspections: totalInspections,
      );

  InspectionModel makeInspection({
    required String id,
    String supplierId = 'sup_1',
    String supplierName = 'Lotus',
    InspectionStatus status = InspectionStatus.ripe,
  }) =>
      InspectionModel(
        id: id,
        staffId: 'staff_1',
        staffName: 'abu',
        supplierId: supplierId,
        supplierName: supplierName,
        fruit: 'Pisang',
        grade: status == InspectionStatus.rotten
            ? FruitGrade.defective
            : FruitGrade.a,
        status: status,
        aiConfidence: 0.95,
        timestamp: DateTime(2026, 12, 28, 10, 0),
      );

  group('computeSupplierGoodRate', () {
    test('counts good, ripe, and unripe as Good and rotten as Defect', () {
      final supplier = makeSupplier();
      final inspections = [
        makeInspection(id: '1', status: InspectionStatus.good),
        makeInspection(id: '2', status: InspectionStatus.ripe),
        makeInspection(id: '3', status: InspectionStatus.unripe),
        makeInspection(id: '4', status: InspectionStatus.rotten),
      ];

      final rate = computeSupplierGoodRate(
        supplier: supplier,
        inspections: inspections,
      );

      expect(rate, closeTo(75.0, 0.001));
    });

    test('matches by supplierId and falls back to case-insensitive supplierName', () {
      final supplier = makeSupplier(id: 'sup_lotus', name: 'Lotus');
      final inspections = [
        makeInspection(
          id: '1',
          supplierId: 'sup_lotus',
          supplierName: 'Old Name',
          status: InspectionStatus.ripe,
        ),
        makeInspection(
          id: '2',
          supplierId: '',
          supplierName: '  lotus  ',
          status: InspectionStatus.rotten,
        ),
        makeInspection(
          id: '3',
          supplierId: 'sup_other',
          supplierName: 'Mydin',
          status: InspectionStatus.rotten,
        ),
      ];

      final rate = computeSupplierGoodRate(
        supplier: supplier,
        inspections: inspections,
      );

      expect(rate, closeTo(50.0, 0.001));
    });

    test('deduplicates inspections with the same id', () {
      final supplier = makeSupplier();
      final inspections = [
        makeInspection(id: 'dup', status: InspectionStatus.ripe),
        makeInspection(id: 'dup', status: InspectionStatus.ripe),
        makeInspection(id: '2', status: InspectionStatus.rotten),
      ];

      final rate = computeSupplierGoodRate(
        supplier: supplier,
        inspections: inspections,
      );

      expect(rate, closeTo(50.0, 0.001));
    });

    test('normalizes fallback ratio 0..1 when no inspections match and handles 0', () {
      expect(
        computeSupplierGoodRate(
          supplier: makeSupplier(goodRate: 0.95),
          inspections: const [],
        ),
        closeTo(95.0, 0.001),
      );
      expect(
        computeSupplierGoodRate(
          supplier: makeSupplier(goodRate: 82.0),
          inspections: const [],
        ),
        closeTo(82.0, 0.001),
      );
      expect(
        computeSupplierGoodRate(
          supplier: makeSupplier(goodRate: 0.0),
          inspections: const [],
        ),
        closeTo(0.0, 0.001),
      );
    });

    test('updates rate immediately as inspections are added or rotten deleted', () {
      final supplier = makeSupplier();
      final initial = [
        makeInspection(id: '1', status: InspectionStatus.ripe),
        makeInspection(id: '2', status: InspectionStatus.rotten),
      ];
      expect(
        computeSupplierGoodRate(supplier: supplier, inspections: initial),
        closeTo(50.0, 0.001),
      );

      final afterAdd = [
        ...initial,
        makeInspection(id: '3', status: InspectionStatus.unripe),
        makeInspection(id: '4', status: InspectionStatus.good),
      ];
      expect(
        computeSupplierGoodRate(supplier: supplier, inspections: afterAdd),
        closeTo(75.0, 0.001),
      );

      final afterDeleteRotten = afterAdd.where((i) => i.id != '2').toList();
      expect(
        computeSupplierGoodRate(
          supplier: supplier,
          inspections: afterDeleteRotten,
        ),
        closeTo(100.0, 0.001),
      );
    });
  });
}
