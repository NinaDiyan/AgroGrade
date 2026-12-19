import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/providers/inspection_providers.dart';
import 'package:agrograde/features/staff/home/staff_home_screen.dart';
import 'package:agrograde/shared/models/inspection_model.dart';

void main() {
  group('Homepage Today\'s Inspections (Ripe, Unripe, Good, Rotten & Real-Time Total)', () {
    testWidgets('Renders Ripe, Unripe, Good, Rotten labels and preserves total', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayCountsProvider.overrideWith(
              (ref) => Stream.value({
                'total': 12,
                'ripe': 5,
                'unripe': 2,
                'good': 4,
                'rotten': 1,
              }),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: StaffHomeScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify "Today's inspections" title
      expect(find.text("Today's inspections"), findsOneWidget);

      // Verify total counter is intact
      expect(find.text('12'), findsOneWidget);
      expect(find.text('total'), findsOneWidget);

      // Verify all 4 quality statuses (Total Good = 4 + 5 + 2 = 11, total stays 12)
      expect(find.text('5 Ripe (Good)'), findsOneWidget);
      expect(find.text('2 Unripe (Good)'), findsOneWidget);
      expect(find.text('11 Total Good'), findsOneWidget);
      expect(find.text('1 Rotten'), findsOneWidget);

      // Verify defective label is no longer shown
      expect(find.textContaining('Defective'), findsNothing);
    });

    testWidgets('Updates in real-time when new counts arrive from stream', (tester) async {
      final countsStream = Stream.fromIterable([
        {
          'total': 2,
          'ripe': 1,
          'unripe': 0,
          'good': 1,
          'rotten': 0,
        },
        {
          'total': 3,
          'ripe': 1,
          'unripe': 1,
          'good': 1,
          'rotten': 0,
        },
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayCountsProvider.overrideWith((ref) => countsStream),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: StaffHomeScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check updated values from the latest stream event (Total Good = 1 + 1 + 1 = 3)
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1 Ripe (Good)'), findsOneWidget);
      expect(find.text('1 Unripe (Good)'), findsOneWidget);
      expect(find.text('3 Total Good'), findsOneWidget);
      expect(find.text('0 Rotten'), findsOneWidget);
    });

    testWidgets('Recent Activity renders colored status badges for Ripe, Unripe, and Rotten', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final mockInspections = [
        InspectionModel(
          id: 'insp_ripe',
          staffId: 's1',
          staffName: 'Abu',
          supplierId: 'sup1',
          supplierName: 'Ladang A',
          fruit: 'Pisang',
          grade: FruitGrade.a,
          status: InspectionStatus.ripe,
          aiConfidence: 0.95,
          timestamp: now,
        ),
        InspectionModel(
          id: 'insp_unripe',
          staffId: 's1',
          staffName: 'Abu',
          supplierId: 'sup1',
          supplierName: 'Ladang A',
          fruit: 'Oren',
          grade: FruitGrade.b,
          status: InspectionStatus.unripe,
          aiConfidence: 0.91,
          timestamp: now,
        ),
        InspectionModel(
          id: 'insp_rotten',
          staffId: 's1',
          staffName: 'Abu',
          supplierId: 'sup1',
          supplierName: 'Ladang A',
          fruit: 'Pisang',
          grade: FruitGrade.defective,
          status: InspectionStatus.rotten,
          aiConfidence: 0.93,
          timestamp: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayCountsProvider.overrideWith(
              (ref) => Stream.value({
                'total': 3,
                'ripe': 1,
                'unripe': 1,
                'good': 0,
                'rotten': 1,
              }),
            ),
            staffInspectionsProvider.overrideWith(
              (ref) => Stream.value(mockInspections),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: StaffHomeScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      void expectBadge(String label, Color expectedBg, Color expectedFg) {
        final textFinder = find.text(label);
        expect(textFinder, findsOneWidget);
        final textWidget = tester.widget<Text>(textFinder);
        expect(textWidget.style?.color, expectedFg);
        final containerFinder = find.ancestor(of: textFinder, matching: find.byType(Container)).first;
        final container = tester.widget<Container>(containerFinder);
        final decoration = container.decoration as BoxDecoration;
        expect(decoration.color, expectedBg);
      }

      expectBadge('RIPE (GOOD)', const Color(0xFFFACC15), const Color(0xFF422006));
      expectBadge('UNRIPE (GOOD)', const Color(0xFF15803D), Colors.white);
      expectBadge('ROTTEN', const Color(0xFFB23A3A), Colors.white);
    });
  });
}
