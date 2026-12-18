import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/providers/inspection_providers.dart';
import 'package:agrograde/features/staff/home/staff_home_screen.dart';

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

      // Verify all 4 quality statuses
      expect(find.text('5 Ripe (Good)'), findsOneWidget);
      expect(find.text('2 Unripe (Good)'), findsOneWidget);
      expect(find.text('4 Good'), findsOneWidget);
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

      // Check updated values from the latest stream event
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1 Ripe (Good)'), findsOneWidget);
      expect(find.text('1 Unripe (Good)'), findsOneWidget);
      expect(find.text('1 Good'), findsOneWidget);
      expect(find.text('0 Rotten'), findsOneWidget);
    });
  });
}
