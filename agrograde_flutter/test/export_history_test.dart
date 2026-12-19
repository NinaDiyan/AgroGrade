import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/providers/inspection_providers.dart';
import 'package:agrograde/core/services/export_history_service.dart';
import 'package:agrograde/features/admin/overview/widgets/export_history_dialog.dart';

void main() {
  setUp(() {
    ExportHistoryService.clearMemoryForTesting();
  });

  group('ExportHistoryService real-time tests', () {
    test('Starts empty with no dummy data and streams Admin & Staff exports in real time', () async {
      final emissions = <List<Map<String, dynamic>>>[];
      final sub = ExportHistoryService.watchExports().listen(emissions.add);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(emissions.first, isEmpty);

      final adminId = await ExportHistoryService.recordExport(
        fileName: 'agrograde_report_admin.csv',
        format: 'csv',
        recordsCount: 12,
        bytes: utf8.encode('id,fruit\n1,Pisang'),
        exportedBy: 'Admin User',
        source: 'admin',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(emissions.last.length, 1);
      expect(emissions.last.first['id'], adminId);
      expect(emissions.last.first['source'], 'admin');

      final staffId = await ExportHistoryService.recordExport(
        fileName: 'AgroGrade_Report_staff.pdf',
        format: 'pdf',
        recordsCount: 8,
        bytes: [0x25, 0x50, 0x44, 0x46],
        exportedBy: 'abu',
        source: 'staff',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(emissions.last.length, 2);
      expect(emissions.last.first['id'], staffId);
      expect(emissions.last.first['source'], 'staff');

      await ExportHistoryService.deleteExport(adminId);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(emissions.last.length, 1);
      expect(emissions.last.first['id'], staffId);

      await sub.cancel();
    });

    test('Truncates oversized fileData safely while preserving metadata record', () async {
      final hugeBytes = List<int>.filled(ExportHistoryService.maxInlineBase64Chars, 65);
      final id = await ExportHistoryService.recordExport(
        fileName: 'huge_report.xlsx',
        format: 'xlsx',
        recordsCount: 500,
        bytes: hugeBytes,
        exportedBy: 'Admin',
        source: 'admin',
      );

      final list = await ExportHistoryService.watchExports().first;
      final saved = list.firstWhere((item) => item['id'] == id);
      expect(saved['fileTruncated'], true);
      expect(saved['fileData'], '');
      expect(saved['recordsCount'], 500);
    });
  });

  group('ExportHistoryDialog widget tests', () {
    testWidgets('Shows empty state when there are no exports', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            exportHistoryProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ExportHistoryDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Export History'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('No exports found'), findsOneWidget);
    });

    testWidgets('Renders real-time Admin and Staff export entries with actions', (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final nowMs = DateTime(2026, 12, 19, 18, 30).millisecondsSinceEpoch;
      final entries = <Map<String, dynamic>>[
        {
          'id': 'exp_1',
          'fileName': 'AgroGrade_Report_20261219_1830.pdf',
          'format': 'pdf',
          'recordsCount': 12,
          'exportedBy': 'abu',
          'source': 'staff',
          'createdAtMs': nowMs,
          'fileData': base64Encode([0x25, 0x50, 0x44, 0x46]),
        },
        {
          'id': 'exp_2',
          'fileName': 'agrograde_report_20261219_182900.csv',
          'format': 'csv',
          'recordsCount': 12,
          'exportedBy': 'Admin',
          'source': 'admin',
          'createdAtMs': nowMs - 60000,
          'fileData': base64Encode(utf8.encode('id,fruit')),
        },
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            exportHistoryProvider.overrideWith((ref) => Stream.value(entries)),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ExportHistoryDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Live'), findsOneWidget);
      expect(find.text('AgroGrade_Report_20261219_1830.pdf'), findsOneWidget);
      expect(find.text('agrograde_report_20261219_182900.csv'), findsOneWidget);
      expect(find.textContaining('Staff · abu'), findsOneWidget);
      expect(find.textContaining('Admin · Admin'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
      expect(find.byIcon(Icons.download_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.delete_outline_rounded), findsNWidgets(2));
    });
  });
}
