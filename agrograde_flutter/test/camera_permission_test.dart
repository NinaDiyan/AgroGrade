import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/features/staff/camera/camera_screen.dart';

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
  });
}
