import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/localization/language_provider.dart';
import 'package:agrograde/core/providers/inspection_providers.dart';
import 'package:agrograde/core/providers/settings_providers.dart';
import 'package:agrograde/core/theme/app_theme.dart';
import 'package:agrograde/features/admin/settings/system_settings_screen.dart';
import 'package:agrograde/features/staff/profile/profile_screen.dart';
import 'package:agrograde/shared/widgets/user_manual_dialog.dart';

void main() {
  group('Staff & Admin User Manual Tests', () {
    testWidgets('ProfileScreen opens and closes Staff User Manual dialog',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            staffInspectionsProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('staff_user_manual_card'));
      expect(cardFinder, findsOneWidget);
      expect(find.text('User Manual'), findsOneWidget);

      await tester.ensureVisible(cardFinder);
      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Staff User Manual'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('3. Scanning & Inspecting Fruit'),
        150,
        scrollable: find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('3. Scanning & Inspecting Fruit'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Staff User Manual'), findsNothing);
    });

    testWidgets('SystemSettingsScreen opens and closes Admin User Manual dialog',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith((ref) => Stream.value(const SystemSettings())),
          ],
          child: const MaterialApp(
            home: Scaffold(body: SystemSettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final buttonFinder = find.byKey(const ValueKey('admin_user_manual_button'));
      expect(buttonFinder, findsOneWidget);
      expect(find.text('Open Admin User Manual'), findsOneWidget);

      await tester.ensureVisible(buttonFinder);
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Admin User Manual'),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('3. Real-Time Inventory Management'),
        150,
        scrollable: find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('3. Real-Time Inventory Management'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('User Manual dialogs render localized Malay titles when language is Malay',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);

      // 1. Staff dialog in Malay
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () =>
                      showUserManualDialog(ctx, role: UserManualRole.staff),
                  child: const Text('Open Staff'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Staff'));
      await tester.pumpAndSettle();

      expect(find.text('Manual Pengguna Staf'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('3. Imbasan & Pemeriksaan Buah'),
        150,
        scrollable: find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('3. Imbasan & Pemeriksaan Buah'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      // 2. Admin dialog in Malay
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () =>
                      showUserManualDialog(ctx, role: UserManualRole.admin),
                  child: const Text('Open Admin'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Admin'));
      await tester.pumpAndSettle();

      expect(find.text('Manual Pengguna Admin'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('3. Pengurusan Inventori Real-Time'),
        150,
        scrollable: find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('3. Pengurusan Inventori Real-Time'), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
    });

    testWidgets('ProfileScreen opens and closes Staff Video User Manual dialog',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            staffInspectionsProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('staff_video_manual_card'));
      expect(cardFinder, findsOneWidget);
      expect(find.text('Video User Manual'), findsOneWidget);

      await tester.ensureVisible(cardFinder);
      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Staff Video User Manual'), findsOneWidget);
      expect(find.byKey(const ValueKey('video_lang_ms')), findsOneWidget);
      expect(find.byKey(const ValueKey('video_lang_en')), findsOneWidget);
      expect(find.text('3. Scanning & Inspecting Fruit'), findsOneWidget);

      // Switch video narration language to BM
      await tester.tap(find.byKey(const ValueKey('video_lang_ms')));
      await tester.pumpAndSettle();
      expect(find.text('3. Imbasan & Pemeriksaan Buah'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Staff Video User Manual'), findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets('SystemSettingsScreen opens and closes Admin Video User Manual dialog (dark=$dark)',
          (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsProvider.overrideWith((ref) => Stream.value(const SystemSettings())),
            ],
            child: MaterialApp(
              theme: dark ? AppTheme.dark : AppTheme.light,
              home: const Scaffold(body: SystemSettingsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final buttonFinder = find.byKey(const ValueKey('admin_video_manual_button'));
        expect(buttonFinder, findsOneWidget);
        expect(find.text('Watch Video Manual'), findsOneWidget);

        await tester.ensureVisible(buttonFinder);
        await tester.tap(buttonFinder);
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Admin Video User Manual'),
          ),
          findsOneWidget,
        );
        expect(find.text('3. Real-Time Inventory Management'), findsOneWidget);

        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
      });
    }

    testWidgets('SystemSettingsScreen opens Project Demonstration Video dialog with download button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith((ref) => Stream.value(const SystemSettings())),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: SystemSettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final watchBtn = find.byKey(const ValueKey('admin_demo_video_button'));
      final dlBtn = find.byKey(const ValueKey('admin_demo_video_download_button'));
      expect(watchBtn, findsOneWidget);
      expect(dlBtn, findsOneWidget);

      await tester.ensureVisible(watchBtn);
      await tester.tap(watchBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('MobileNet-Based Fruit Quality Inspection and Inventory Analytics Application (AgroGrade) · Nur Ainina binti Mat Diyan (DI240084)'),
        findsOneWidget,
      );
      expect(find.text('1. Project Overview & AI Model'), findsOneWidget);
      expect(find.text('Closing · Thank You'), findsOneWidget);
      expect(find.byKey(const ValueKey('demo_dialog_download_button')), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    });
  });
}
