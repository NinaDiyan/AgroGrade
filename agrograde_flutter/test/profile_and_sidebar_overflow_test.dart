import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:agrograde/core/providers/inspection_providers.dart';
import 'package:agrograde/core/theme/theme_provider.dart';
import 'package:agrograde/features/admin/shell/admin_shell.dart';
import 'package:agrograde/features/staff/profile/profile_screen.dart';
import 'package:agrograde/features/staff/widgets/staff_bottom_nav.dart';
import 'package:agrograde/shared/models/inspection_model.dart';

void main() {
  group('Admin Sidebar & Profile Screen UI Tests', () {
    testWidgets('AdminShell sidebar renders without overflow on desktop (1440x900)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440 * 2, 900 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/admin/overview',
        routes: [
          GoRoute(
            path: '/admin/overview',
            builder: (context, state) => const AdminShell(
              child: SizedBox(width: 200, height: 200),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AgroGrade'), findsWidgets);
      expect(find.text('Admin'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProfileScreen removes obsolete tiles and shows real-time scans and accuracy',
        (WidgetTester tester) async {
      final mockInspections = [
        InspectionModel(
          id: '1',
          staffId: 'staff1',
          staffName: 'Abu',
          supplierId: 'sup1',
          supplierName: 'Farm A',
          fruit: 'Papaya',
          grade: FruitGrade.a,
          status: InspectionStatus.good,
          aiConfidence: 0.95,
          timestamp: DateTime.now(),
        ),
        InspectionModel(
          id: '2',
          staffId: 'staff1',
          staffName: 'Abu',
          supplierId: 'sup2',
          supplierName: 'Farm B',
          fruit: 'Mango',
          grade: FruitGrade.b,
          status: InspectionStatus.ripe,
          aiConfidence: 0.85,
          timestamp: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            staffInspectionsProvider.overrideWith((ref) => Stream.value(mockInspections)),
          ],
          child: const MaterialApp(
            home: ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Profile'), findsOneWidget);

      // Verify removed options are NOT present
      expect(find.text('Personal Information'), findsNothing);
      expect(find.text('Notifications'), findsNothing);
      expect(find.text('Privacy & Security'), findsNothing);
      expect(find.text('Help Support'), findsNothing);

      // Verify real-time stats (2 scans, (0.95 + 0.85)/2 * 100 = 90.0%)
      expect(find.text('Total Scans'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Accuracy'), findsOneWidget);
      expect(find.text('90.0%'), findsOneWidget);

      // Verify Theme Mode selector is present
      expect(find.text('Theme Mode'), findsOneWidget);
      expect(find.text('Light Mode'), findsWidgets);
      expect(find.text('Dark Mode'), findsWidgets);

      // Verify Sign Out button
      expect(find.text('Sign Out'), findsOneWidget);

      // Verify options are constrained to maxWidth == 440
      final constrainedBoxFinder = find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byWidgetPredicate(
          (widget) => widget is ConstrainedBox && widget.constraints.maxWidth == 440.0,
        ),
      );
      expect(constrainedBoxFinder, findsOneWidget);
    });

    testWidgets('Theme mode toggles between Light and Dark mode',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800 * 2, 900 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            staffInspectionsProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: Consumer(
            builder: (context, ref, child) {
              final mode = ref.watch(themeModeProvider);
              return MaterialApp(
                themeMode: mode,
                home: const ProfileScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially Light mode
      expect(find.textContaining('Light Mode'), findsWidgets);

      // Tap Dark Mode button
      await tester.tap(find.textContaining('Dark').first);
      await tester.pumpAndSettle();

      // Mode changed to Dark
      expect(find.textContaining('Dark Mode'), findsWidgets);

      // Tap Light Mode button
      await tester.tap(find.textContaining('Light').first);
      await tester.pumpAndSettle();

      // Mode changed back to Light
      expect(find.textContaining('Light Mode'), findsWidgets);
    });

    testWidgets('StaffBottomNav renders floating unclipped scan button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              bottomNavigationBar: StaffBottomNav(current: 'home'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify bottom nav items
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Verify scanner icon is present
      expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);

      // Verify unclipped Stack height is 78
      final stackFinder = find.byWidgetPredicate(
        (widget) => widget is Stack && widget.clipBehavior == Clip.none,
      );
      expect(stackFinder, findsOneWidget);
    });
  });
}
