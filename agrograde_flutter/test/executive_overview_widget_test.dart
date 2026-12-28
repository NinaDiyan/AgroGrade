import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:agrograde/features/admin/overview/executive_overview_screen.dart';
import 'package:agrograde/core/providers/inspection_providers.dart';
import 'package:agrograde/core/providers/supplier_providers.dart';
import 'package:agrograde/shared/models/inspection_model.dart';
import 'package:agrograde/shared/models/supplier_model.dart';

void main() {
  group('FASA 2: Executive Overview Screen Tests (Good, Ripe, Unripe, Rotten)', () {
    testWidgets('Displays all 6 dashboard features with RM currency, Good, Ripe, Unripe, Rotten', (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final mockInspections = [
        InspectionModel(
          id: 'test_insp_1',
          staffId: 'staff_1',
          staffName: 'Ali Inspector',
          supplierId: 'sup_1',
          supplierName: 'OrchardPro Farms',
          fruit: 'Pisang',
          grade: FruitGrade.a,
          status: InspectionStatus.good,
          aiConfidence: 0.98,
          timestamp: now,
        ),
        InspectionModel(
          id: 'test_insp_2',
          staffId: 'staff_1',
          staffName: 'Ali Inspector',
          supplierId: 'sup_1',
          supplierName: 'OrchardPro Farms',
          fruit: 'Oren',
          grade: FruitGrade.defective,
          status: InspectionStatus.rotten,
          aiConfidence: 0.85,
          timestamp: now,
        ),
      ];

      final mockSuppliers = [
        const SupplierModel(
          id: 'sup_1',
          name: 'OrchardPro Farms',
          contactEmail: 'contact@orchardpro.com',
          location: 'Selangor, MY',
          isActive: true,
          goodRate: 0.95,
          totalInspections: 12,
        ),
        const SupplierModel(
          id: 'sup_2',
          name: 'Valley Fresh Produce',
          contactEmail: 'sales@valleyfresh.com',
          location: 'Pahang, MY',
          isActive: false,
          goodRate: 0.88,
          totalInspections: 8,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allInspectionsProvider.overrideWith((ref) => Stream.value(mockInspections)),
            suppliersProvider.overrideWith((ref) => Stream.value(mockSuppliers)),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: ExecutiveOverviewScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Verify Header and Live Data Badge
      expect(find.text('Executive Overview'), findsOneWidget);
      expect(find.text('Live Data'), findsOneWidget);

      // 2. Feature 1 & 6: Daily & Total Inspections
      expect(find.text('Daily Inspections'), findsOneWidget);
      expect(find.text('Total Inspections'), findsOneWidget);
      expect(find.text('2'), findsWidgets); // total inspections

      // 3. Feature 5: Defect Rate (1 defect out of 2 = 50.0%)
      expect(find.text('Defect Rate'), findsOneWidget);
      expect(find.text('50.0%'), findsOneWidget);

      // 4. Feature 4: Active Suppliers (1 active out of 2)
      expect(find.text('Active Suppliers'), findsOneWidget);
      expect(find.text('1/2 Active'), findsOneWidget);

      // 5. Feature 3: Revenue at Risk in RM (Orange rotten = 0.20kg x RM5.50/kg = RM 1.10)
      expect(find.text('Revenue at Risk'), findsOneWidget);
      expect(find.text('RM1.10'), findsOneWidget);

      // 6. Currency Verification: Ensure NO dollar symbol appears anywhere as currency
      expect(find.textContaining(RegExp(r'\$\d+')), findsNothing);

      // 7. Feature 1: Quality Distribution Donut & Legend with Good, Ripe, Unripe, Rotten
      expect(find.text('Quality Distribution'), findsOneWidget);
      expect(find.text('Total: 2 units'), findsOneWidget);
      expect(find.text('Good'), findsWidgets);
      expect(find.text('Ripe (Good)'), findsWidgets);
      expect(find.text('Unripe (Good)'), findsWidgets);
      expect(find.text('Rotten'), findsWidgets);

      // 8. Feature 2: Supplier Performance Chart
      expect(find.text('Supplier Performance'), findsOneWidget);
      expect(find.text('Good vs. Defective rate (%)'), findsOneWidget);

      // 9. Fruit Breakdown & Recent Activity table
      expect(find.text('Fruit Quality Breakdown by Type'), findsOneWidget);
      expect(find.text('Recent Inspection Activity'), findsOneWidget);
      expect(find.text('Pisang'), findsWidgets);
      expect(find.text('Oren'), findsWidgets);

      // Verify "Good" legend and mini-chip are removed from Fruit Quality Breakdown by Type
      final breakdownContainer = find
          .ancestor(
            of: find.text('Fruit Quality Breakdown by Type'),
            matching: find.byType(Container),
          )
          .first;
      expect(
        find.descendant(of: breakdownContainer, matching: find.text('Good')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: breakdownContainer,
          matching: find.textContaining('Good:'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: breakdownContainer,
          matching: find.text('Ripe (Good)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: breakdownContainer,
          matching: find.text('Unripe (Good)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: breakdownContainer, matching: find.text('Rotten')),
        findsOneWidget,
      );
    });

    testWidgets('Handles empty real-time data gracefully without errors', (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allInspectionsProvider.overrideWith((ref) => Stream.value(<InspectionModel>[])),
            suppliersProvider.overrideWith((ref) => Stream.value(<SupplierModel>[])),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: ExecutiveOverviewScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify safe empty state values
      expect(find.text('0'), findsWidgets); // Total inspections = 0
      expect(find.text('0.0%'), findsOneWidget); // Defect rate = 0.0%
      expect(find.text('RM0.00'), findsOneWidget); // Revenue at Risk = RM0.00
      expect(find.text('0/0 Active'), findsOneWidget); // Active suppliers
      expect(find.text('No Data'), findsOneWidget); // Quality Donut empty placeholder
      expect(find.text('No supplier performance records found'), findsOneWidget);
      expect(find.text('No inspection records available yet.'), findsOneWidget);
    });

    testWidgets('Quality Distribution shows Total Good from ripe + unripe without inflating Total Inspections', (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final mockInspections = <InspectionModel>[
        for (int i = 0; i < 7; i++)
          InspectionModel(
            id: 'ripe_$i',
            staffId: 'staff_1',
            staffName: 'Ali Inspector',
            supplierId: 'sup_1',
            supplierName: 'OrchardPro Farms',
            fruit: 'Pisang',
            grade: FruitGrade.a,
            status: InspectionStatus.ripe,
            aiConfidence: 0.95,
            timestamp: now,
          ),
        for (int i = 0; i < 3; i++)
          InspectionModel(
            id: 'unripe_$i',
            staffId: 'staff_1',
            staffName: 'Ali Inspector',
            supplierId: 'sup_1',
            supplierName: 'OrchardPro Farms',
            fruit: 'Oren',
            grade: FruitGrade.b,
            status: InspectionStatus.unripe,
            aiConfidence: 0.90,
            timestamp: now,
          ),
        for (int i = 0; i < 2; i++)
          InspectionModel(
            id: 'rotten_$i',
            staffId: 'staff_1',
            staffName: 'Ali Inspector',
            supplierId: 'sup_1',
            supplierName: 'OrchardPro Farms',
            fruit: 'Pisang',
            grade: FruitGrade.defective,
            status: InspectionStatus.rotten,
            aiConfidence: 0.92,
            timestamp: now,
          ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allInspectionsProvider.overrideWith((ref) => Stream.value(mockInspections)),
            suppliersProvider.overrideWith((ref) => Stream.value(<SupplierModel>[])),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: ExecutiveOverviewScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final donutColumn = find
          .ancestor(of: find.text('Quality Distribution'), matching: find.byType(Column))
          .first;

      // Side-by-side separate charts render 2 PieChart widgets
      expect(find.byType(PieChart), findsNWidgets(2));
      expect(find.text('Quality Breakdown'), findsOneWidget);
      expect(find.text('Total Good vs Rotten'), findsOneWidget);

      expect(find.text('Total: 12 units'), findsOneWidget);
      expect(
        find.descendant(
          of: donutColumn,
          matching: find.text('Total Good'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.descendant(of: donutColumn, matching: find.text('Total Good')),
            matching: find.byType(Row),
          ).first,
          matching: find.text('10 (83.3%)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.descendant(of: donutColumn, matching: find.text('Ripe (Good)')),
            matching: find.byType(Row),
          ).first,
          matching: find.text('7 (58.3%)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.descendant(of: donutColumn, matching: find.text('Unripe (Good)')),
            matching: find.byType(Row),
          ).first,
          matching: find.text('3 (25.0%)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.descendant(of: donutColumn, matching: find.text('Rotten')),
            matching: find.byType(Row),
          ).first,
          matching: find.text('2 (16.7%)'),
        ),
        findsOneWidget,
      );
    });
  });
}
