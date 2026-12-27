import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/providers/inventory_providers.dart';
import 'package:agrograde/core/providers/supplier_providers.dart';
import 'package:agrograde/features/staff/camera/camera_screen.dart';
import 'package:agrograde/shared/models/incoming_inventory_model.dart';
import 'package:agrograde/shared/models/supplier_model.dart';

void main() {
  group('Camera Screen Viewfinder & Functionality Tests', () {
    testWidgets('CameraScreen renders sleek viewfinder, active shutter & gallery buttons without fake green grid or blocking errors',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CameraScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Shutter button & gallery button are ready
      expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
      expect(find.byIcon(Icons.photo_library_rounded), findsAtLeastNWidgets(1));

      // Helper text is active
      expect(find.text('Tap 📷 to capture · or 🖼 to upload'), findsOneWidget);

      // No blocking error dialog
      expect(find.text('Akses Kamera Tidak Tersedia'), findsNothing);
      expect(find.text('Kebenaran Kamera'), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Supplier selector requires supplier before capture and shows pending incoming stock',
        (WidgetTester tester) async {
      final mockSuppliers = [
        const SupplierModel(
          id: 'sup_1',
          name: 'OrchardPro Farms',
          contactEmail: 'contact@orchardpro.com',
          location: 'Selangor',
          isActive: true,
          goodRate: 0.95,
          totalInspections: 10,
        ),
        const SupplierModel(
          id: 'sup_2',
          name: 'Ladang Segar',
          contactEmail: 'info@ladang.com',
          location: 'Johor',
          isActive: true,
          goodRate: 0.90,
          totalInspections: 5,
        ),
      ];

      final mockIncoming = [
        IncomingInventoryModel(
          id: 'inc_1',
          batchId: 'BATCH-IN-01',
          fruit: 'Pisang',
          supplierId: 'sup_2',
          supplierName: 'Ladang Segar',
          receivedQty: 100,
          inspectedQty: 25,
          arrivalDate: DateTime.now(),
          lastUpdated: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            suppliersProvider.overrideWith((ref) => Stream.value(mockSuppliers)),
            incomingInventoryProvider.overrideWith((ref) => Stream.value(mockIncoming)),
          ],
          child: const MaterialApp(
            home: CameraScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Supplier selector pill appears with default label
      expect(find.byKey(const ValueKey('camera_supplier_selector')), findsOneWidget);
      expect(find.text('Select Supplier'), findsOneWidget);

      // Tapping shutter without selecting a supplier blocks capture & opens supplier picker
      await tester.tap(find.byIcon(Icons.camera_alt_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Please select a supplier before capturing or uploading an image.'),
        findsOneWidget,
      );
      expect(find.text('Ladang Segar'), findsOneWidget);
      expect(find.text('Pending: Pisang: 75'), findsOneWidget);
      expect(find.text('OrchardPro Farms'), findsOneWidget);

      // Select Ladang Segar from bottom sheet
      await tester.tap(find.text('Ladang Segar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Pill updates to selected supplier with pending count and sheet closes
      expect(find.text('Ladang Segar (75)'), findsOneWidget);
      expect(find.text('Select Supplier'), findsNothing);
    });

    testWidgets('Flash button cycles Off -> On (Torch) -> On Snap -> Off with SnackBar feedback',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CameraScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final flashBtn = find.byKey(const ValueKey('camera_flash_button'));
      expect(flashBtn, findsOneWidget);
      expect(
        find.descendant(of: flashBtn, matching: find.byIcon(Icons.flash_off_rounded)),
        findsOneWidget,
      );

      // Off -> On (Torch)
      await tester.tap(flashBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.descendant(of: flashBtn, matching: find.byIcon(Icons.flash_on_rounded)),
        findsOneWidget,
      );
      expect(find.text('Flash: On (Torch)'), findsOneWidget);

      // On (Torch) -> On Snap
      await tester.tap(flashBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.descendant(of: flashBtn, matching: find.byIcon(Icons.flash_auto_rounded)),
        findsOneWidget,
      );
      expect(find.text('Flash: On Snap'), findsOneWidget);

      // On Snap -> Off
      await tester.tap(flashBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.descendant(of: flashBtn, matching: find.byIcon(Icons.flash_off_rounded)),
        findsOneWidget,
      );
      expect(find.text('Flash: Off'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
