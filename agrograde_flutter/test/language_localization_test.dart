import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/localization/language_provider.dart';
import 'package:agrograde/core/localization/translations.dart';
import 'package:agrograde/core/providers/settings_providers.dart';
import 'package:agrograde/core/providers/inspection_providers.dart';
import 'package:agrograde/core/providers/inventory_providers.dart';
import 'package:agrograde/core/providers/supplier_providers.dart';
import 'package:agrograde/core/providers/user_providers.dart';
import 'package:agrograde/features/admin/settings/system_settings_screen.dart';
import 'package:agrograde/features/admin/inventory/inventory_matrix_screen.dart';
import 'package:agrograde/features/admin/suppliers/supplier_management_screen.dart';
import 'package:agrograde/features/admin/quotation/quotation_generator_screen.dart';
import 'package:agrograde/features/admin/users/user_management_screen.dart';
import 'package:agrograde/features/admin/diagnostics/connection_diagnostics_screen.dart';
import 'package:agrograde/features/auth/login_screen.dart';
import 'package:agrograde/features/staff/home/staff_home_screen.dart';
import 'package:agrograde/features/staff/history/history_screen.dart';
import 'package:agrograde/features/staff/analytics/staff_analytics_screen.dart';
import 'package:agrograde/features/staff/profile/profile_screen.dart';

void main() {
  group('Language Provider & AppLanguage Tests', () {
    test('AppLanguage parses from code correctly', () {
      expect(AppLanguage.fromCode('ms'), AppLanguage.malay);
      expect(AppLanguage.fromCode('MY'), AppLanguage.malay);
      expect(AppLanguage.fromCode('malay'), AppLanguage.malay);
      expect(AppLanguage.fromCode('Bahasa Melayu'), AppLanguage.malay);
      expect(AppLanguage.fromCode('en'), AppLanguage.english);
      expect(AppLanguage.fromCode('EN'), AppLanguage.english);
      expect(AppLanguage.fromCode('unknown'), AppLanguage.english);
    });

    test('LanguageNotifier toggles language', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(languageProvider), AppLanguage.english);

      container.read(languageProvider.notifier).toggleLanguage();
      expect(container.read(languageProvider), AppLanguage.malay);

      container.read(languageProvider.notifier).toggleLanguage();
      expect(container.read(languageProvider), AppLanguage.english);
    });
  });

  group('AppTranslations English vs Malay Tests (Kata Nama Khas/Am preserved)', () {
    test('Kata Nama Khas and Am are preserved identically in both languages', () {
      const en = AppTranslations(AppLanguage.english);
      const ms = AppTranslations(AppLanguage.malay);

      // Brand name and currency
      expect(en.brandName, 'AgroGrade');
      expect(ms.brandName, 'AgroGrade');
      expect(en.currency, 'RM');
      expect(ms.currency, 'RM');
    });

    test('UI strings correctly localize to English and Malay', () {
      const en = AppTranslations(AppLanguage.english);
      const ms = AppTranslations(AppLanguage.malay);

      // Navigation
      expect(en.executiveOverview, 'Executive Overview');
      expect(ms.executiveOverview, 'Gambaran Eksekutif');

      expect(en.supplierManagement, 'Supplier Management');
      expect(ms.supplierManagement, 'Pengurusan Pembekal');

      expect(en.systemSettings, 'System Settings');
      expect(ms.systemSettings, 'Tetapan Sistem');

      expect(en.signOut, 'Sign Out');
      expect(ms.signOut, 'Log Keluar');

      // Overview
      expect(en.dailyInspections, 'Daily Inspections');
      expect(ms.dailyInspections, 'Pemeriksaan Harian');

      expect(en.totalInspections, 'Total Inspections');
      expect(ms.totalInspections, 'Jumlah Pemeriksaan');

      expect(en.defectRate, 'Defect Rate');
      expect(ms.defectRate, 'Kadar Kecacatan');

      expect(en.revenueAtRisk, 'Revenue at Risk');
      expect(ms.revenueAtRisk, 'Hasil Berisiko');

      expect(en.good, 'Good');
      expect(ms.good, 'Elok');

      expect(en.ripe, 'Ripe (Good)');
      expect(ms.ripe, 'Matang (Elok)');

      expect(en.unripe, 'Unripe (Good)');
      expect(ms.unripe, 'Belum Matang (Elok)');

      expect(en.rotten, 'Rotten');
      expect(ms.rotten, 'Rosak');

      expect(en.translateGrade('Matang'), 'Ripe (Good)');
      expect(ms.translateGrade('Matang'), 'Matang (Elok)');
      expect(en.translateGrade('Belum Matang'), 'Unripe (Good)');
      expect(ms.translateGrade('Belum Matang'), 'Belum Matang (Elok)');
      expect(en.translateGrade('Elok'), 'Good');
      expect(ms.translateGrade('Elok'), 'Elok');

      // Settings
      expect(en.saveSettings, 'Save Settings');
      expect(ms.saveSettings, 'Simpan Tetapan');

      expect(en.languageTitle, 'Language / Bahasa');
      expect(ms.languageTitle, 'Bahasa / Language');
    });
  });

  group('SystemSettings Language Model Tests', () {
    test('SystemSettings defaults to english language code', () {
      const settings = SystemSettings();
      expect(settings.language, 'en');
    });

    test('SystemSettings fromMap parses language field', () {
      final s = SystemSettings.fromMap({
        'language': 'ms',
        'lowThreshold': 250,
      });
      expect(s.language, 'ms');
      expect(s.lowThreshold, 250);
    });

    test('SystemSettings toMap includes language field', () {
      const s = SystemSettings(language: 'ms');
      final map = s.toMap();
      expect(map['language'], 'ms');
    });
  });

  group('UI Widget Localization Tests', () {
    testWidgets('SystemSettingsScreen renders language options and responds to selection',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200 * 2, 900 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith((ref) => Stream.value(const SystemSettings(language: 'en'))),
          ],
          child: const MaterialApp(
            home: Scaffold(body: SystemSettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify language options are visible
      expect(find.text('English'), findsWidgets);
      expect(find.text('Bahasa Melayu'), findsWidgets);

      // Verify initial English header
      expect(find.text('System Settings'), findsOneWidget);
      expect(find.text('Save Settings'), findsOneWidget);

      // Tap Bahasa Melayu option
      await tester.tap(find.text('Bahasa Melayu').first);
      await tester.pumpAndSettle();

      // UI updates to Malay dynamically
      expect(find.text('Tetapan Sistem'), findsOneWidget);
      expect(find.text('Simpan Tetapan'), findsOneWidget);
    });

    testWidgets('ProfileScreen renders language selector and toggles between English and Malay',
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
          child: const MaterialApp(
            home: ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Language option buttons in Profile
      expect(find.text('🇲🇾 Melayu'), findsOneWidget);
      expect(find.text('🇬🇧 English'), findsOneWidget);

      // Tap Melayu
      await tester.tap(find.text('🇲🇾 Melayu'));
      await tester.pumpAndSettle();

      // Localized strings appear (both in AppBar title and BottomNavBar label)
      expect(find.text('Profil'), findsWidgets);
      expect(find.text('Log Keluar'), findsOneWidget);

      // Tap English
      await tester.tap(find.text('🇬🇧 English'));
      await tester.pumpAndSettle();

      // Reverts to English (both in AppBar title and BottomNavBar label)
      expect(find.text('Profile'), findsWidgets);
      expect(find.text('Sign Out'), findsOneWidget);
    });

    testWidgets('All admin & staff screens switch dynamically between English and Malay',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: [
          inventoryProvider.overrideWith((ref) => Stream.value([])),
          incomingInventoryProvider.overrideWith((ref) => Stream.value([])),
          suppliersProvider.overrideWith((ref) => Stream.value([])),
          allUsersProvider.overrideWith((ref) => Stream.value([])),
          staffInspectionsProvider.overrideWith((ref) => Stream.value([])),
          todayCountsProvider.overrideWith(
            (ref) => Stream.value({'total': 0, 'ripe': 0, 'unripe': 0, 'good': 0, 'rotten': 0}),
          ),
        ],
      );
      addTearDown(container.dispose);

      Widget wrap(Widget child) => UncontrolledProviderScope(
            container: container,
            child: MaterialApp(home: Scaffold(body: child)),
          );

      // 1. InventoryMatrixScreen
      await tester.pumpWidget(wrap(const InventoryMatrixScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Real-Time Inventory Management'), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Pengurusan Inventori Real-Time'), findsOneWidget);

      // 2. SupplierManagementScreen
      container.read(languageProvider.notifier).setLanguage(AppLanguage.english);
      await tester.pumpWidget(wrap(const SupplierManagementScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Supplier Management'), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Pengurusan Pembekal'), findsOneWidget);

      // 3. QuotationGeneratorScreen
      container.read(languageProvider.notifier).setLanguage(AppLanguage.english);
      await tester.pumpWidget(wrap(const QuotationGeneratorScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Quotation Generator'), findsOneWidget);
      expect(find.text('Price Per Kilo (RM)'), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Penjana Sebut Harga'), findsOneWidget);
      expect(find.text('Harga Per Kilo (RM)'), findsOneWidget);

      // 4. UserManagementScreen
      container.read(languageProvider.notifier).setLanguage(AppLanguage.english);
      await tester.pumpWidget(wrap(const UserManagementScreen()));
      await tester.pumpAndSettle();
      expect(find.text('User Permissions'), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Kebenaran Pengguna'), findsOneWidget);

      // 5. ConnectionDiagnosticsScreen
      container.read(languageProvider.notifier).setLanguage(AppLanguage.english);
      await tester.pumpWidget(wrap(const ConnectionDiagnosticsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Connection Diagnostics'), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Diagnostik Sambungan'), findsOneWidget);

      // 6. LoginScreen
      container.read(languageProvider.notifier).setLanguage(AppLanguage.english);
      await tester.pumpWidget(wrap(const LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Sign In'), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Log Masuk'), findsOneWidget);

      // 7. StaffHomeScreen
      container.read(languageProvider.notifier).setLanguage(AppLanguage.english);
      await tester.pumpWidget(wrap(const StaffHomeScreen()));
      await tester.pumpAndSettle();
      expect(find.text("Today's inspections"), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Pemeriksaan hari ini'), findsOneWidget);

      // 8. HistoryScreen
      container.read(languageProvider.notifier).setLanguage(AppLanguage.english);
      await tester.pumpWidget(wrap(const HistoryScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Inspection History'), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Sejarah Pemeriksaan'), findsOneWidget);

      // 9. StaffAnalyticsScreen
      container.read(languageProvider.notifier).setLanguage(AppLanguage.english);
      await tester.pumpWidget(wrap(const StaffAnalyticsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Quality Distribution'), findsOneWidget);
      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();
      expect(find.text('Taburan Kualiti'), findsOneWidget);
    });
  });
}
