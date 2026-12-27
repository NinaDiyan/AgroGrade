import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/providers/inspection_providers.dart';
import 'package:agrograde/core/theme/theme_provider.dart';
import 'package:agrograde/features/staff/analytics/services/staff_report_pdf_service.dart';
import 'package:agrograde/features/staff/analytics/staff_analytics_screen.dart';
import 'package:agrograde/features/staff/home/staff_home_screen.dart';
import 'package:agrograde/shared/models/inspection_model.dart';

void main() {
  group('Staff Reports PDF & Print Tests', () {
    test('StaffReportPdfService generates valid PDF bytes with magic header', () async {
      final items = [
        InspectionModel(
          id: 'INSP-101',
          staffId: 'STAFF-1',
          staffName: 'Ahmad Inspector',
          supplierId: 'SUP-1',
          supplierName: 'Cameron Farm',
          fruit: 'Papaya',
          grade: FruitGrade.a,
          status: InspectionStatus.good,
          aiConfidence: 0.94,
          timestamp: DateTime.now(),
        ),
        InspectionModel(
          id: 'INSP-102',
          staffId: 'STAFF-1',
          staffName: 'Ahmad Inspector',
          supplierId: 'SUP-2',
          supplierName: 'Johor Orchard',
          fruit: 'Mango',
          grade: FruitGrade.b,
          status: InspectionStatus.rotten,
          aiConfidence: 0.88,
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      ];

      final pdfBytes = await StaffReportPdfService.generateReportPdf(
        items: items,
        staffName: 'Ahmad Inspector',
        staffEmail: 'ahmad@agrograde.com',
      );

      expect(pdfBytes, isNotEmpty);
      expect(pdfBytes.length, greaterThan(1000));
      // %PDF-
      expect(pdfBytes[0], 0x25); // %
      expect(pdfBytes[1], 0x50); // P
      expect(pdfBytes[2], 0x44); // D
      expect(pdfBytes[3], 0x46); // F
    });

    test('StaffReportPdfService handles empty list gracefully', () async {
      final pdfBytes = await StaffReportPdfService.generateReportPdf(
        items: [],
        staffName: 'Inspector Abu',
        staffEmail: 'abu@agrograde.com',
      );

      expect(pdfBytes, isNotEmpty);
      expect(pdfBytes[0], 0x25); // %
    });

    test('StaffReportPdfService computes Total Good and Acceptance Rate from ripe + unripe', () {
      final now = DateTime(2026, 12, 19, 18, 13);
      final items = <InspectionModel>[
        for (int i = 0; i < 7; i++)
          InspectionModel(
            id: 'R$i',
            staffId: 's1',
            staffName: 'abu',
            supplierId: 'sup1',
            supplierName: 'Farm',
            fruit: 'Pisang',
            grade: FruitGrade.a,
            status: InspectionStatus.ripe,
            aiConfidence: 0.916,
            timestamp: now,
          ),
        for (int i = 0; i < 3; i++)
          InspectionModel(
            id: 'U$i',
            staffId: 's1',
            staffName: 'abu',
            supplierId: 'sup1',
            supplierName: 'OrchardPro Farms',
            fruit: 'Oren',
            grade: FruitGrade.b,
            status: InspectionStatus.unripe,
            aiConfidence: 0.883,
            timestamp: now,
          ),
        for (int i = 0; i < 2; i++)
          InspectionModel(
            id: 'X$i',
            staffId: 's1',
            staffName: 'abu',
            supplierId: 'sup1',
            supplierName: 'OrchardPro Farms',
            fruit: 'Pisang',
            grade: FruitGrade.defective,
            status: InspectionStatus.rotten,
            aiConfidence: 0.901,
            timestamp: now,
          ),
      ];

      final m = StaffReportPdfService.computeMetrics(items);
      expect(m.total, 12);
      expect(m.totalGood, 10);
      expect(m.ripe, 7);
      expect(m.unripe, 3);
      expect(m.rotten, 2);
      expect(m.acceptanceRate, closeTo(83.333, 0.01));
    });

    test('StaffReportPdfService localizes status, fruit, and dates for EN and BM reports', () async {
      expect(StaffReportPdfService.localizeStatus(InspectionStatus.good, isMalay: false), 'Good');
      expect(StaffReportPdfService.localizeStatus(InspectionStatus.ripe, isMalay: false), 'Ripe (Good)');
      expect(StaffReportPdfService.localizeStatus(InspectionStatus.unripe, isMalay: false), 'Unripe (Good)');
      expect(StaffReportPdfService.localizeStatus(InspectionStatus.rotten, isMalay: false), 'Rotten');

      expect(StaffReportPdfService.localizeStatus(InspectionStatus.good, isMalay: true), 'Elok');
      expect(StaffReportPdfService.localizeStatus(InspectionStatus.ripe, isMalay: true), 'Matang (Elok)');
      expect(StaffReportPdfService.localizeStatus(InspectionStatus.unripe, isMalay: true), 'Belum Matang (Elok)');
      expect(StaffReportPdfService.localizeStatus(InspectionStatus.rotten, isMalay: true), 'Rosak');

      expect(StaffReportPdfService.localizeFruit('Pisang', isMalay: false), 'Banana');
      expect(StaffReportPdfService.localizeFruit('Oren', isMalay: false), 'Orange');
      expect(StaffReportPdfService.localizeFruit('Banana', isMalay: true), 'Pisang');
      expect(StaffReportPdfService.localizeFruit('Orange', isMalay: true), 'Oren');
      expect(StaffReportPdfService.localizeFruit('', isMalay: false), 'Unknown');
      expect(StaffReportPdfService.localizeFruit('', isMalay: true), 'Tidak Diketahui');

      final sampleDate = DateTime(2026, 12, 19, 18, 13);
      expect(StaffReportPdfService.formatReportDate(sampleDate, isMalay: false), '19 Dec 2026, 18:13');
      expect(StaffReportPdfService.formatReportDate(sampleDate, isMalay: true), '19 Dis 2026, 18:13');

      final sampleItems = [
        InspectionModel(
          id: 'ENBM1',
          staffId: 's1',
          staffName: 'abu',
          supplierId: 'sup1',
          supplierName: 'OrchardPro Farms',
          fruit: 'Pisang',
          grade: FruitGrade.a,
          status: InspectionStatus.ripe,
          aiConfidence: 0.92,
          timestamp: sampleDate,
        ),
      ];

      final enBytes = await StaffReportPdfService.generateReportPdf(
        items: sampleItems,
        staffName: 'abu',
        staffEmail: 'abu@agrograde.com',
        isMalay: false,
      );
      final bmBytes = await StaffReportPdfService.generateReportPdf(
        items: sampleItems,
        staffName: 'abu',
        staffEmail: 'abu@agrograde.com',
        isMalay: true,
      );

      expect(enBytes.sublist(0, 4), [0x25, 0x50, 0x44, 0x46]);
      expect(bmBytes.sublist(0, 4), [0x25, 0x50, 0x44, 0x46]);
    });

    testWidgets('StaffAnalyticsScreen renders Save as PDF and Print Report action buttons', (tester) async {
      final dummyItems = [
        InspectionModel(
          id: 'INSP-201',
          staffId: 'STAFF-1',
          staffName: 'Ahmad',
          supplierId: 'SUP-1',
          supplierName: 'Sun Orchard',
          fruit: 'Banana',
          grade: FruitGrade.a,
          status: InspectionStatus.ripe,
          aiConfidence: 0.96,
          timestamp: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            staffInspectionsProvider.overrideWith(
              (ref) => Stream.value(dummyItems),
            ),
          ],
          child: const MaterialApp(
            home: StaffAnalyticsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify page title and bottom nav both render Reports
      expect(find.text('Reports'), findsNWidgets(2));

      // Verify Export & Print action bar is removed
      expect(find.text('Export & Print Report'), findsNothing);

      // Verify AppBar top-right icons are present
      expect(find.byIcon(Icons.print_rounded), findsOneWidget); // In AppBar
      expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget); // In AppBar
    });

    testWidgets('Quality Distribution shows Total Good from ripe + unripe without inflating top Total KPI', (tester) async {
      final baseDay = DateTime(2026, 12, 14); // Monday
      final dummyItems = <InspectionModel>[
        for (int i = 0; i < 7; i++)
          InspectionModel(
            id: 'RIPE-$i',
            staffId: 'STAFF-1',
            staffName: 'Ahmad',
            supplierId: 'SUP-1',
            supplierName: 'Sun Orchard',
            fruit: 'Banana',
            grade: FruitGrade.a,
            status: InspectionStatus.ripe,
            aiConfidence: 0.95,
            timestamp: baseDay.add(Duration(days: i % 5)),
          ),
        for (int i = 0; i < 3; i++)
          InspectionModel(
            id: 'UNRIPE-$i',
            staffId: 'STAFF-1',
            staffName: 'Ahmad',
            supplierId: 'SUP-1',
            supplierName: 'Sun Orchard',
            fruit: 'Orange',
            grade: FruitGrade.b,
            status: InspectionStatus.unripe,
            aiConfidence: 0.90,
            timestamp: baseDay.add(Duration(days: i % 5)),
          ),
        for (int i = 0; i < 2; i++)
          InspectionModel(
            id: 'ROTTEN-$i',
            staffId: 'STAFF-1',
            staffName: 'Ahmad',
            supplierId: 'SUP-1',
            supplierName: 'Sun Orchard',
            fruit: 'Banana',
            grade: FruitGrade.defective,
            status: InspectionStatus.rotten,
            aiConfidence: 0.92,
            timestamp: baseDay.add(Duration(days: i + 5)),
          ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            staffInspectionsProvider.overrideWith(
              (ref) => Stream.value(dummyItems),
            ),
          ],
          child: const MaterialApp(
            home: StaffAnalyticsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Side-by-side separate charts render 2 PieChart widgets
      expect(find.byType(PieChart), findsNWidgets(2));
      expect(find.text('Quality Breakdown'), findsOneWidget);
      expect(find.text('Total Good vs Rotten'), findsOneWidget);

      // Top KPI row stays exact (Total=12, Good=10, Good Rate=83.3%)
      expect(find.text('12'), findsOneWidget);
      expect(find.text('83.3%'), findsOneWidget);

      // Both top KPI Good card and Quality Distribution Total Good show 10
      expect(find.text('Total Good'), findsOneWidget);
      expect(find.text('10'), findsNWidgets(2));

      expect(
        find.descendant(
          of: find.ancestor(of: find.text('Total Good'), matching: find.byType(Row)).first,
          matching: find.text('10'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.ancestor(of: find.text('Ripe (Good)'), matching: find.byType(Row)).first,
          matching: find.text('7'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.ancestor(of: find.text('Unripe (Good)'), matching: find.byType(Row)).first,
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.ancestor(of: find.text('Rotten'), matching: find.byType(Row)).first,
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('StaffHomeScreen action tiles render with high contrast text in Dark Mode', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            themeModeProvider.overrideWith(() => _MockDarkThemeNotifier()),
            todayCountsProvider.overrideWith(
              (ref) => Stream.value({'total': 0, 'ripe': 0, 'unripe': 0, 'good': 0, 'rotten': 0}),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: StaffHomeScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check Analytics tile (only 1 widget with text 'Analytics')
      final analyticsFinder = find.text('Analytics');
      expect(analyticsFinder, findsOneWidget);
      final Text analyticsWidget = tester.widget(analyticsFinder);
      expect(analyticsWidget.style?.color, Colors.white);

      // Check History tile (Action tile has fontSize: 15)
      final historyFinder = find.byWidgetPredicate(
        (widget) => widget is Text && widget.data == 'History' && widget.style?.fontSize == 15,
      );
      expect(historyFinder, findsOneWidget);
      final Text historyWidget = tester.widget(historyFinder);
      expect(historyWidget.style?.color, Colors.white);
    });
  });
}

class _MockDarkThemeNotifier extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.dark;
}
