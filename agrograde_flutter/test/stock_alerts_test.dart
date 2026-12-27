import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:agrograde/core/localization/language_provider.dart';
import 'package:agrograde/core/localization/translations.dart';
import 'package:agrograde/core/providers/inventory_providers.dart';
import 'package:agrograde/core/providers/settings_providers.dart';
import 'package:agrograde/core/providers/stock_alert_providers.dart';
import 'package:agrograde/core/providers/supplier_providers.dart';
import 'package:agrograde/core/theme/app_theme.dart';
import 'package:agrograde/features/admin/settings/system_settings_screen.dart';
import 'package:agrograde/features/admin/shell/admin_shell.dart';
import 'package:agrograde/shared/models/incoming_inventory_model.dart';
import 'package:agrograde/shared/models/inventory_model.dart';
import 'package:agrograde/shared/models/supplier_model.dart';

void main() {
  final enT = AppTranslations(AppLanguage.english);
  final bmT = AppTranslations(AppLanguage.malay);

  group('buildStockAlerts unit tests', () {
    test('returns empty list when stockAlertsEnabled is false', () {
      final alerts = buildStockAlerts(
        inventory: const [],
        incoming: const [],
        suppliers: const [],
        settings: const SystemSettings(stockAlertsEnabled: false),
        t: enT,
        now: DateTime(2026, 12, 10),
      );
      expect(alerts, isEmpty);
    });

    test('generates Monthly Order Due critical alert on/after orderDay and warning before orderDay', () {
      const suppliers = [
        SupplierModel(
          id: 's1',
          name: 'OrchardPro',
          contactEmail: 'a@b.com',
          location: 'Selangor',
          isActive: true,
          goodRate: 0.9,
          totalInspections: 5,
        ),
        SupplierModel(
          id: 's2',
          name: 'Lotus Fresh',
          contactEmail: 'c@d.com',
          location: 'Johor',
          isActive: true,
          goodRate: 0.85,
          totalInspections: 3,
        ),
      ];
      final incomingThisMonth = [
        IncomingInventoryModel(
          id: 'inc1',
          batchId: 'B1',
          fruit: 'Pisang',
          supplierId: 's1',
          supplierName: 'OrchardPro',
          receivedQty: 400,
          arrivalDate: DateTime(2026, 12, 2),
          lastUpdated: DateTime(2026, 12, 2),
        ),
      ];

      final dueAlerts = buildStockAlerts(
        inventory: const [],
        incoming: incomingThisMonth,
        suppliers: suppliers,
        settings: const SystemSettings(monthlyOrderDay: 5, lowThreshold: 300, criticalThreshold: 100),
        t: enT,
        now: DateTime(2026, 12, 10),
      );
      final dueMonthly = dueAlerts.firstWhere((a) => a.type == StockAlertType.monthlyOrder);
      expect(dueMonthly.severity, StockAlertSeverity.critical);
      expect(dueMonthly.title, 'Monthly Supplier Order Due (Dec 2026)');
      expect(dueMonthly.message, contains('Lotus Fresh'));
      expect(dueMonthly.message, isNot(contains('OrchardPro')));

      final upcomingAlerts = buildStockAlerts(
        inventory: const [],
        incoming: incomingThisMonth,
        suppliers: suppliers,
        settings: const SystemSettings(monthlyOrderDay: 15, lowThreshold: 300, criticalThreshold: 100),
        t: enT,
        now: DateTime(2026, 12, 10),
      );
      final upcomingMonthly =
          upcomingAlerts.firstWhere((a) => a.type == StockAlertType.monthlyOrder);
      expect(upcomingMonthly.severity, StockAlertSeverity.warning);
    });

    test('generates On Track info alert with next month order date when all active suppliers ordered', () {
      const suppliers = [
        SupplierModel(
          id: 's1',
          name: 'OrchardPro',
          contactEmail: 'a@b.com',
          location: 'Selangor',
          isActive: true,
          goodRate: 0.9,
          totalInspections: 5,
        ),
      ];
      final incomingThisMonth = [
        IncomingInventoryModel(
          id: 'inc1',
          batchId: 'B1',
          fruit: 'Pisang',
          supplierId: 's1',
          supplierName: 'OrchardPro',
          receivedQty: 500,
          arrivalDate: DateTime(2026, 12, 3),
          lastUpdated: DateTime(2026, 12, 3),
        ),
      ];

      final alerts = buildStockAlerts(
        inventory: const [],
        incoming: incomingThisMonth,
        suppliers: suppliers,
        settings: const SystemSettings(monthlyOrderDay: 1, lowThreshold: 300, criticalThreshold: 100),
        t: enT,
        now: DateTime(2026, 12, 27),
      );
      final monthly = alerts.firstWhere((a) => a.type == StockAlertType.monthlyOrder);
      expect(monthly.severity, StockAlertSeverity.info);
      expect(monthly.title, 'Monthly Supplier Order On Track (Dec 2026)');
      expect(monthly.message, contains('1 Jan 2027'));
    });

    test('generates outOfStock, criticalStock, and lowStock alerts accurately and localizes BM', () {
      final inv = [
        InventoryModel(
          id: 'i1',
          fruit: 'Pisang',
          location: 'Warehouse A',
          good: 0,
          ripe: 0,
          unripe: 0,
          rotten: 5,
        ),
        InventoryModel(
          id: 'i2',
          fruit: 'Oren',
          location: 'Warehouse A',
          good: 80,
          ripe: 0,
          unripe: 0,
          rotten: 0,
        ),
        InventoryModel(
          id: 'i3',
          fruit: 'Mango',
          location: 'Warehouse A',
          good: 200,
          ripe: 0,
          unripe: 0,
          rotten: 0,
        ),
      ];

      final alertsEn = buildStockAlerts(
        inventory: inv,
        incoming: const [],
        suppliers: const [],
        settings: const SystemSettings(lowThreshold: 300, criticalThreshold: 100),
        t: enT,
        now: DateTime(2026, 12, 10),
      );

      expect(
        alertsEn.any((a) => a.type == StockAlertType.outOfStock && a.title == 'Banana Out of Stock'),
        isTrue,
      );
      expect(
        alertsEn.any((a) => a.type == StockAlertType.criticalStock && a.title == 'Orange Critical Stock (80 PCS)'),
        isTrue,
      );
      expect(
        alertsEn.any((a) => a.type == StockAlertType.lowStock && a.title == 'Mango Low Stock (200 PCS)'),
        isTrue,
      );

      final alertsBm = buildStockAlerts(
        inventory: inv,
        incoming: const [],
        suppliers: const [],
        settings: const SystemSettings(lowThreshold: 300, criticalThreshold: 100),
        t: bmT,
        now: DateTime(2026, 12, 10),
      );
      expect(
        alertsBm.any((a) => a.title == 'Pesanan Bulanan Pembekal Diperlukan (Dis 2026)' || a.title == 'Peringatan Pesanan Bulanan Pembekal (Dis 2026)'),
        isTrue,
      );
      expect(alertsBm.any((a) => a.title == 'Stok Pisang Habis'), isTrue);
      expect(alertsBm.any((a) => a.title == 'Stok Kritikal Oren (80 PCS)'), isTrue);
    });
  });

  group('Stock Alerts UI Widget Tests', () {
    List<SupplierModel> mockSuppliers() => const [
          SupplierModel(
            id: 'sup_1',
            name: 'Ladang Segar',
            contactEmail: 'ladang@agrograde.com',
            location: 'Johor',
            isActive: true,
            goodRate: 0.92,
            totalInspections: 10,
          ),
        ];

    List<InventoryModel> mockInventory() => [
          InventoryModel(
            id: 'inv_1',
            fruit: 'Pisang',
            location: 'Warehouse A',
            good: 50,
            ripe: 0,
            unripe: 0,
            rotten: 0,
          ),
        ];

    testWidgets('AdminShell mobile notification bell opens panel and clears unread badge',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/admin/overview',
        routes: [
          GoRoute(
            path: '/admin/overview',
            builder: (_, _) => const AdminShell(child: SizedBox()),
          ),
          GoRoute(
            path: '/admin/suppliers',
            builder: (_, _) => const AdminShell(child: Text('Suppliers Route')),
          ),
          GoRoute(
            path: '/admin/inventory',
            builder: (_, _) => const AdminShell(child: Text('Inventory Route')),
          ),
          GoRoute(
            path: '/admin/settings',
            builder: (_, _) => const AdminShell(child: Text('Settings Route')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            suppliersProvider.overrideWith((ref) => Stream.value(mockSuppliers())),
            inventoryProvider.overrideWith((ref) => Stream.value(mockInventory())),
            incomingInventoryProvider.overrideWith((ref) => Stream.value(const <IncomingInventoryModel>[])),
            settingsProvider.overrideWith((ref) => Stream.value(const SystemSettings(monthlyOrderDay: 1))),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bellBtn = find.byKey(const ValueKey('admin_notifications_button_mobile'));
      expect(bellBtn, findsOneWidget);
      expect(
        find.descendant(of: bellBtn, matching: find.text('2')),
        findsOneWidget,
      );

      await tester.tap(bellBtn);
      await tester.pumpAndSettle();

      expect(find.text('Stock Alerts & Notifications'), findsOneWidget);
      expect(find.textContaining('Monthly Supplier Order Due'), findsOneWidget);
      expect(find.textContaining('Banana Critical Stock (50 PCS)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('stock_alerts_mark_all_read')));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.descendant(of: bellBtn, matching: find.text('2')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AdminShell desktop sidebar notifications button opens panel without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/admin/overview',
        routes: [
          GoRoute(
            path: '/admin/overview',
            builder: (_, _) => const AdminShell(child: SizedBox()),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            suppliersProvider.overrideWith((ref) => Stream.value(mockSuppliers())),
            inventoryProvider.overrideWith((ref) => Stream.value(mockInventory())),
            incomingInventoryProvider.overrideWith((ref) => Stream.value(const <IncomingInventoryModel>[])),
            settingsProvider.overrideWith((ref) => Stream.value(const SystemSettings(monthlyOrderDay: 1))),
          ],
          child: MaterialApp.router(
            theme: AppTheme.dark,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sidebarBtn = find.byKey(const ValueKey('admin_notifications_button_sidebar'));
      expect(sidebarBtn, findsOneWidget);

      await tester.tap(sidebarBtn);
      await tester.pumpAndSettle();

      expect(find.text('Stock Alerts & Notifications'), findsOneWidget);
      expect(find.textContaining('Monthly Supplier Order Due'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SystemSettingsScreen renders stock alert controls in EN and BM without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          settingsProvider.overrideWith((ref) => Stream.value(const SystemSettings(monthlyOrderDay: 15))),
          suppliersProvider.overrideWith((ref) => Stream.value(mockSuppliers())),
          inventoryProvider.overrideWith((ref) => Stream.value(mockInventory())),
          incomingInventoryProvider.overrideWith((ref) => Stream.value(const <IncomingInventoryModel>[])),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: SystemSettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final viewAlertsBtn = find.byKey(const ValueKey('settings_view_alerts_button'));
      await tester.ensureVisible(viewAlertsBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('settings_stock_alerts_toggle')), findsOneWidget);
      expect(find.byKey(const ValueKey('settings_monthly_order_day_dropdown')), findsOneWidget);
      expect(find.text('View Stock Alerts'), findsOneWidget);
      expect(find.text('Day 15'), findsOneWidget);
      expect(tester.takeException(), isNull);

      container.read(languageProvider.notifier).setLanguage(AppLanguage.malay);
      await tester.pumpAndSettle();

      expect(find.text('Amaran Stok & Pesanan Bulanan'), findsOneWidget);
      expect(find.text('Hari Pesanan Bulanan Pembekal'), findsOneWidget);
      expect(find.text('Lihat Amaran Stok'), findsOneWidget);
      expect(find.text('Hari 15'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

