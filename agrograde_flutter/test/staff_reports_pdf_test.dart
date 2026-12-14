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
