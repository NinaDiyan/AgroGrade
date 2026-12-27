import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../localization/translations.dart';
import '../repositories/inspection_repository.dart';
import '../router/app_router.dart';
import '../../shared/models/incoming_inventory_model.dart';
import '../../shared/models/inventory_model.dart';
import '../../shared/models/supplier_model.dart';
import 'inventory_providers.dart';
import 'settings_providers.dart';
import 'supplier_providers.dart';

enum StockAlertType { monthlyOrder, outOfStock, criticalStock, lowStock }

enum StockAlertSeverity { critical, warning, info }

class StockAlertNotification {
  final String id;
  final StockAlertType type;
  final StockAlertSeverity severity;
  final String title;
  final String message;
  final String badgeLabel;
  final String actionLabel;
  final String actionRoute;
  final DateTime timestamp;

  const StockAlertNotification({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
    required this.badgeLabel,
    required this.actionLabel,
    required this.actionRoute,
    required this.timestamp,
  });
}

const List<String> _monthsEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _monthsMs = [
  'Jan',
  'Feb',
  'Mac',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Ogo',
  'Sep',
  'Okt',
  'Nov',
  'Dis',
];

String _formatMonthYear(DateTime date, {required bool isMalay}) {
  final monthName = (isMalay ? _monthsMs : _monthsEn)[date.month - 1];
  return '$monthName ${date.year}';
}

String _displayFruitName(String normalizedFruit, AppTranslations t) {
  switch (normalizedFruit.trim().toLowerCase()) {
    case 'pisang':
    case 'banana':
      return t.pick('Banana', 'Pisang');
    case 'oren':
    case 'orange':
      return t.pick('Orange', 'Oren');
    default:
      return normalizedFruit;
  }
}

/// Pure function generating real-time stock level & monthly supplier order alerts.
List<StockAlertNotification> buildStockAlerts({
  required List<InventoryModel> inventory,
  required List<IncomingInventoryModel> incoming,
  required List<SupplierModel> suppliers,
  required SystemSettings settings,
  required AppTranslations t,
  DateTime? now,
}) {
  if (!settings.stockAlertsEnabled) {
    return const [];
  }

  final currentDate = now ?? DateTime.now();
  final orderDay = settings.monthlyOrderDay.clamp(1, 28);
  final monthYear = _formatMonthYear(currentDate, isMalay: t.isMalay);
  final nextMonth = DateTime(currentDate.year, currentDate.month + 1, 1);
  final nextMonthYear = _formatMonthYear(nextMonth, isMalay: t.isMalay);
  final nextOrderDateStr = '$orderDay $nextMonthYear';
  final monthKey =
      '${currentDate.year}-${currentDate.month.toString().padLeft(2, '0')}';

  final alerts = <StockAlertNotification>[];

  // 1. Monthly Supplier Order Reminder / Status
  final activeSuppliers = suppliers
      .where((s) => s.isActive && s.name.trim().isNotEmpty)
      .toList();
  final thisMonthIncoming = incoming
      .where(
        (i) =>
            i.arrivalDate.year == currentDate.year &&
            i.arrivalDate.month == currentDate.month,
      )
      .toList();

  final pendingSuppliers = activeSuppliers.where((s) {
    final sName = s.name.trim().toLowerCase();
    return !thisMonthIncoming.any(
      (inc) =>
          (s.id.isNotEmpty && inc.supplierId == s.id) ||
          inc.supplierName.trim().toLowerCase() == sName,
    );
  }).toList();

  if (activeSuppliers.isNotEmpty && pendingSuppliers.isNotEmpty) {
    final isDue = currentDate.day >= orderDay;
    final shownNames = pendingSuppliers.take(3).map((s) => s.name.trim()).join(', ');
    final extraCount = pendingSuppliers.length - 3;
    final supplierSummary = extraCount > 0 ? '$shownNames +$extraCount' : shownNames;

    alerts.add(
      StockAlertNotification(
        id: 'monthly_order_due_$monthKey',
        type: StockAlertType.monthlyOrder,
        severity: isDue ? StockAlertSeverity.critical : StockAlertSeverity.warning,
        title: t.pick(
          'Monthly Supplier Order Due ($monthYear)',
          'Pesanan Bulanan Pembekal Diperlukan ($monthYear)',
        ),
        message: t.pick(
          'No order recorded this month for: $supplierSummary. Schedule: Day $orderDay every month.',
          'Tiada pesanan direkodkan bulan ini untuk: $supplierSummary. Jadual: Setiap hari ke-$orderDay setiap bulan.',
        ),
        badgeLabel: isDue
            ? t.pick('ORDER DUE', 'PERLU PESAN')
            : t.pick('MONTHLY ORDER', 'PESANAN BULANAN'),
        actionLabel: t.pick('Order / Suppliers', 'Pesan / Pembekal'),
        actionRoute: AppRoutes.adminSuppliers,
        timestamp: currentDate,
      ),
    );
  } else if (activeSuppliers.isEmpty && thisMonthIncoming.isEmpty) {
    final isDue = currentDate.day >= orderDay;
    alerts.add(
      StockAlertNotification(
        id: 'monthly_order_reminder_$monthKey',
        type: StockAlertType.monthlyOrder,
        severity: isDue ? StockAlertSeverity.critical : StockAlertSeverity.warning,
        title: t.pick(
          'Monthly Supplier Order Reminder ($monthYear)',
          'Peringatan Pesanan Bulanan Pembekal ($monthYear)',
        ),
        message: t.pick(
          'No supplier order has been logged for $monthYear yet. Recurring order schedule: Day $orderDay every month.',
          'Belum ada pesanan pembekal direkodkan untuk $monthYear. Jadual pesanan berulang: Setiap hari ke-$orderDay setiap bulan.',
        ),
        badgeLabel: isDue
            ? t.pick('ORDER DUE', 'PERLU PESAN')
            : t.pick('MONTHLY ORDER', 'PESANAN BULANAN'),
        actionLabel: t.pick('Receive Stock', 'Terima Stok'),
        actionRoute: AppRoutes.adminInventory,
        timestamp: currentDate,
      ),
    );
  } else {
    alerts.add(
      StockAlertNotification(
        id: 'monthly_order_ontrack_$monthKey',
        type: StockAlertType.monthlyOrder,
        severity: StockAlertSeverity.info,
        title: t.pick(
          'Monthly Supplier Order On Track ($monthYear)',
          'Pesanan Bulanan Pembekal Teratur ($monthYear)',
        ),
        message: t.pick(
          'All active suppliers are covered for $monthYear. Next monthly order date: $nextOrderDateStr.',
          'Semua pembekal aktif telah dipesan untuk $monthYear. Tarikh pesanan bulanan seterusnya: $nextOrderDateStr.',
        ),
        badgeLabel: t.pick('ON TRACK', 'TERATUR'),
        actionLabel: t.pick('View Inventory', 'Lihat Inventori'),
        actionRoute: AppRoutes.adminInventory,
        timestamp: currentDate,
      ),
    );
  }

  // 2. Real-Time Stock Level Alerts (Part 2 usable + Part 1 pending incoming)
  final Map<String, int> fruitTotals = {};

  for (final item in inventory) {
    final normalized = InspectionRepository.normalizeFruit(item.fruit);
    final usable = item.good + item.ripe + item.unripe;
    final addQty = usable > 0 ? usable : (item.rotten > 0 ? 0 : item.totalQty);
    fruitTotals[normalized] = (fruitTotals[normalized] ?? 0) + addQty;
  }

  for (final inc in incoming) {
    final normalized = InspectionRepository.normalizeFruit(inc.fruit);
    fruitTotals[normalized] = (fruitTotals[normalized] ?? 0) + inc.remainingQty;
  }

  if (fruitTotals.isEmpty) {
    alerts.add(
      StockAlertNotification(
        id: 'stock_none_recorded',
        type: StockAlertType.outOfStock,
        severity: StockAlertSeverity.warning,
        title: t.pick('No Stock Recorded', 'Tiada Stok Direkodkan'),
        message: t.pick(
          'Inventory currently has no recorded fruit stock. Please place a supplier order and log incoming stock.',
          'Inventori kini tiada stok buah yang direkodkan. Sila buat pesanan kepada pembekal dan rekod stok masuk.',
        ),
        badgeLabel: t.pick('NO STOCK', 'TIADA STOK'),
        actionLabel: t.pick('Manage Inventory', 'Urus Inventori'),
        actionRoute: AppRoutes.adminInventory,
        timestamp: currentDate,
      ),
    );
    return alerts;
  }

  final sortedFruits = fruitTotals.keys.toList()..sort();
  for (final fruitKey in sortedFruits) {
    final qty = fruitTotals[fruitKey] ?? 0;
    final fruitName = _displayFruitName(fruitKey, t);
    final safeKey = fruitKey.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');

    if (qty <= 0) {
      alerts.add(
        StockAlertNotification(
          id: 'stock_out_$safeKey',
          type: StockAlertType.outOfStock,
          severity: StockAlertSeverity.critical,
          title: t.pick(
            '$fruitName Out of Stock',
            'Stok $fruitName Habis',
          ),
          message: t.pick(
            '0 PCS available (usable inspected + pending incoming). Place a supplier order immediately.',
            '0 PCS tersedia (elok diperiksa + stok masuk belum diperiksa). Sila buat pesanan kepada pembekal segera.',
          ),
          badgeLabel: t.pick('OUT OF STOCK', 'HABIS STOK'),
          actionLabel: t.pick('Manage Inventory', 'Urus Inventori'),
          actionRoute: AppRoutes.adminInventory,
          timestamp: currentDate,
        ),
      );
    } else if (qty <= settings.criticalThreshold) {
      alerts.add(
        StockAlertNotification(
          id: 'stock_critical_$safeKey',
          type: StockAlertType.criticalStock,
          severity: StockAlertSeverity.critical,
          title: t.pick(
            '$fruitName Critical Stock ($qty PCS)',
            'Stok Kritikal $fruitName ($qty PCS)',
          ),
          message: t.pick(
            'Available stock ($qty PCS) is at or below the critical threshold (${settings.criticalThreshold} PCS). Order from supplier soon.',
            'Stok tersedia ($qty PCS) berada pada atau di bawah paras kritikal (${settings.criticalThreshold} PCS). Sila pesan daripada pembekal segera.',
          ),
          badgeLabel: t.pick('CRITICAL', 'KRITIKAL'),
          actionLabel: t.pick('Manage Inventory', 'Urus Inventori'),
          actionRoute: AppRoutes.adminInventory,
          timestamp: currentDate,
        ),
      );
    } else if (qty <= settings.lowThreshold) {
      alerts.add(
        StockAlertNotification(
          id: 'stock_low_$safeKey',
          type: StockAlertType.lowStock,
          severity: StockAlertSeverity.warning,
          title: t.pick(
            '$fruitName Low Stock ($qty PCS)',
            'Stok Rendah $fruitName ($qty PCS)',
          ),
          message: t.pick(
            'Available stock ($qty PCS) is at or below the low threshold (${settings.lowThreshold} PCS). Consider restocking from supplier.',
            'Stok tersedia ($qty PCS) berada pada atau di bawah paras rendah (${settings.lowThreshold} PCS). Pertimbangkan untuk menambah stok daripada pembekal.',
          ),
          badgeLabel: t.pick('LOW STOCK', 'STOK RENDAH'),
          actionLabel: t.pick('Manage Inventory', 'Urus Inventori'),
          actionRoute: AppRoutes.adminInventory,
          timestamp: currentDate,
        ),
      );
    }
  }

  return alerts;
}

class DismissedStockAlertIdsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void markRead(String id) {
    if (state.contains(id)) return;
    state = {...state, id};
  }

  void markAllRead(Iterable<String> ids) {
    state = {...state, ...ids};
  }

  void reset() {
    state = <String>{};
  }
}

final dismissedStockAlertIdsProvider =
    NotifierProvider<DismissedStockAlertIdsNotifier, Set<String>>(
  DismissedStockAlertIdsNotifier.new,
);

final stockAlertsProvider = Provider<List<StockAlertNotification>>((ref) {
  final inventory = ref.watch(inventoryProvider).maybeWhen(
        data: (items) => items,
        orElse: () => const <InventoryModel>[],
      );
  final incoming = ref.watch(incomingInventoryProvider).maybeWhen(
        data: (items) => items,
        orElse: () => const <IncomingInventoryModel>[],
      );
  final suppliers = ref.watch(suppliersProvider).maybeWhen(
        data: (items) => items,
        orElse: () => const <SupplierModel>[],
      );
  final settings = ref.watch(settingsProvider).maybeWhen(
        data: (s) => s,
        orElse: () => const SystemSettings(),
      );
  final t = ref.watch(translationsProvider);

  return buildStockAlerts(
    inventory: inventory,
    incoming: incoming,
    suppliers: suppliers,
    settings: settings,
    t: t,
  );
});

final unreadStockAlertsCountProvider = Provider<int>((ref) {
  final alerts = ref.watch(stockAlertsProvider);
  final dismissed = ref.watch(dismissedStockAlertIdsProvider);
  return alerts
      .where(
        (a) => !dismissed.contains(a.id) && a.severity != StockAlertSeverity.info,
      )
      .length;
});

