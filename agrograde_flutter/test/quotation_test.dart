import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:agrograde/shared/models/quotation_model.dart';
import 'package:agrograde/core/providers/supplier_providers.dart';
import 'package:agrograde/features/admin/quotation/quotation_generator_screen.dart';
import 'package:agrograde/features/admin/quotation/services/quotation_pdf_service.dart';

void main() {
  group('Quotation Model & PDF Service Tests', () {
    test('Calculates subtotal, tax and grand total correctly', () {
      final quotation = QuotationModel(
        id: 'test_1',
        quotationNumber: 'QT-202611-9999',
        date: DateTime.now(),
        validUntil: DateTime.now().add(const Duration(days: 14)),
        supplierId: 'sup_1',
        supplierName: 'OrchardPro Farms',
        supplierEmail: 'contact@orchardpro.com',
        supplierLocation: 'Selangor, MY',
        items: const [
          QuotationItem(
            fruit: 'Pisang Cavendish',
            grade: 'Gred A',
            quantity: 500,
            unit: 'kg',
            unitPrice: 3.50,
          ),
          QuotationItem(
            fruit: 'Oren Valencia',
            grade: 'Gred A',
            quantity: 200,
            unit: 'kg',
            unitPrice: 5.00,
          ),
        ],
        taxRate: 0.06, // 6%
        deliveryFee: 100.0,
      );

      // Subtotal = (500 * 3.5) + (200 * 5) = 1750 + 1000 = 2750
      expect(quotation.subtotal, 2750.0);
      // Tax = 2750 * 0.06 = 165
      expect(quotation.taxAmount, 165.0);
      // Grand Total = 2750 + 165 + 100 = 3015.0
      expect(quotation.grandTotal, 3015.0);
    });

    test('Generates valid non-empty PDF bytes', () async {
      final quotation = QuotationModel(
        id: 'test_2',
        quotationNumber: 'QT-202611-8888',
        date: DateTime.now(),
        validUntil: DateTime.now().add(const Duration(days: 14)),
        supplierId: 'sup_2',
        supplierName: 'Valley Fresh Produce',
        supplierEmail: 'sales@valleyfresh.com',
        supplierLocation: 'Pahang, MY',
        items: const [
          QuotationItem(
            fruit: 'Epal Fuji',
            grade: 'Gred A',
            quantity: 1000,
            unit: 'kg',
            unitPrice: 6.20,
          ),
        ],
        taxRate: 0.0,
        deliveryFee: 0.0,
      );

      final pdfBytes = await QuotationPdfService.generatePdfBytes(quotation);
      expect(pdfBytes, isNotEmpty);
      expect(pdfBytes.length, greaterThan(1000));
      // PDF Magic bytes: %PDF-
      expect(pdfBytes[0], 0x25); // %
      expect(pdfBytes[1], 0x50); // P
      expect(pdfBytes[2], 0x44); // D
      expect(pdfBytes[3], 0x46); // F
    });
  });

  group('Quotation Generator Layout & Labels UI Tests', () {
    testWidgets('Desktop view renders new labels (BIL, Jenis Buah, Harga Per Kilo) without overflow', (tester) async {
      // Set desktop screen resolution
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            suppliersProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: QuotationGeneratorScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check table header labels (English default)
      expect(find.text('NO.'), findsOneWidget);
      expect(find.text('Fruit Type'), findsOneWidget);
      expect(find.text('Price Per Kilo'), findsOneWidget);

      // Verify old labels do NOT exist in the preview table
      expect(find.text('HASIL PERTANIAN / GRED'), findsNothing);
      expect(find.text('HARGA/UNIT'), findsNothing);

      // Verify form input label 'Price Per Kilo (RM)'
      expect(find.text('Price Per Kilo (RM)'), findsOneWidget);
    });

    testWidgets('Mobile view renders tabs and preview renders new labels without overflow', (tester) async {
      // Set iPhone resolution
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            suppliersProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: QuotationGeneratorScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should display mobile TabBar (English default)
      expect(find.text('Quotation Form'), findsOneWidget);
      expect(find.text('Document Preview'), findsOneWidget);

      // Switch to Document Preview tab
      await tester.tap(find.text('Document Preview'));
      await tester.pumpAndSettle();

      // Check new labels in preview
      expect(find.text('NO.'), findsOneWidget);
      expect(find.text('Fruit Type'), findsOneWidget);
      expect(find.text('Price Per Kilo'), findsOneWidget);
    });
  });
}
