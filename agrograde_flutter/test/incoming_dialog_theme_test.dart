import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/providers/inventory_providers.dart';
import 'package:agrograde/core/theme/app_theme.dart';
import 'package:agrograde/features/admin/inventory/inventory_matrix_screen.dart';
import 'package:agrograde/shared/models/incoming_inventory_model.dart';
import 'package:agrograde/shared/models/inventory_model.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('Terima Stok Baru dialog opens with real app theme (dark=$dark)',
        (tester) async {
      tester.view.physicalSize = const Size(1024, 617);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            inventoryProvider
                .overrideWith((ref) => Stream.value(<InventoryModel>[])),
            incomingInventoryProvider.overrideWith(
                (ref) => Stream.value(<IncomingInventoryModel>[])),
          ],
          child: MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            home: const Scaffold(body: InventoryMatrixScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Part 1: Incoming Stock (Uninspected)'));
      await tester.pumpAndSettle();

      // The "Receive New Stock" button must NOT stretch to full width.
      final btnSize = tester.getSize(find.ancestor(
          of: find.text('Receive New Stock'),
          matching: find.byType(ElevatedButton)));
      expect(btnSize.width, lessThan(400));

      await tester.tap(find.text('Receive New Stock'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Receive New Stock from Supplier'), findsOneWidget);
      expect(find.text('Register Incoming Stock'), findsOneWidget);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'e.g. 500'), '120');
      await tester.pump();
      expect(find.text('120'), findsOneWidget);
    });
  }
}
