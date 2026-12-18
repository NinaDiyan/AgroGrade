import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrograde/core/providers/inventory_providers.dart';
import 'package:agrograde/core/repositories/inventory_repository.dart';
import 'package:agrograde/features/admin/inventory/inventory_matrix_screen.dart';
import 'package:agrograde/shared/models/incoming_inventory_model.dart';
import 'package:agrograde/shared/models/inspection_model.dart';
import 'package:agrograde/shared/models/inventory_model.dart';

void main() {
  group('Real-Time Inventory System Unit Tests', () {
    test('InventoryModel calculates totalQty = good + ripe + unripe + rotten', () {
      final item = InventoryModel(
        id: 'inv_1',
        fruit: 'Pisang',
        location: 'Warehouse A',
        batchId: 'BATCH-20261130-101',
        good: 50,
        ripe: 30,
        unripe: 15,
        rotten: 5,
      );

      expect(item.totalQty, equals(100));
      expect(item.qty, equals(100));
      expect(item.status, equals('Available'));
    });

    test('InventoryModel determines Stock Status correctly', () {
      expect(InventoryModel.calculateStatus(0), equals('Out of Stock'));
      expect(InventoryModel.calculateStatus(15, 20), equals('Low Stock'));
      expect(InventoryModel.calculateStatus(25, 20), equals('Available'));
    });

    test('InventoryModel serialization round-trip works', () {
      final date = DateTime(2026, 11, 30, 10, 0);
      final item = InventoryModel(
        id: 'inv_test',
        batchId: 'BATCH-TEST-01',
        fruit: 'Oren',
        location: 'Cold Store 1',
        good: 40,
        ripe: 10,
        unripe: 5,
        rotten: 2,
        date: date,
        supplierName: 'FreshFarm Ltd',
      );

      final map = item.toMap();
      expect(map['fruit'], equals('Oren'));
      expect(map['totalQty'], equals(57));
      expect(map['batchId'], equals('BATCH-TEST-01'));

      final fromMap = InventoryModel.fromMap(map, id: 'inv_test');
      expect(fromMap.fruit, equals('Oren'));
      expect(fromMap.totalQty, equals(57));
      expect(fromMap.good, equals(40));
    });

    test('IncomingInventoryModel calculates remainingQty and status correctly', () {
      final incoming = IncomingInventoryModel(
        id: 'inc_1',
        batchId: 'BATCH-IN-01',
        fruit: 'Pisang',
        supplierName: 'Agro Supplier A',
        receivedQty: 500,
        inspectedQty: 200,
        location: 'Zon Penerimaan',
        status: 'Sedang Diperiksa',
        arrivalDate: DateTime(2026, 11, 30),
        lastUpdated: DateTime(2026, 11, 30),
      );

      expect(incoming.remainingQty, equals(300));
      expect(IncomingInventoryModel.calculateStatus(500, 0), equals('Menunggu Pemeriksaan'));
      expect(IncomingInventoryModel.calculateStatus(500, 200), equals('Sedang Diperiksa'));
      expect(IncomingInventoryModel.calculateStatus(500, 500), equals('Selesai'));
    });

    test('IncomingInventoryModel serialization round-trip works', () {
      final incoming = IncomingInventoryModel(
        id: 'inc_2',
        batchId: 'BATCH-IN-02',
        fruit: 'Oren',
        supplierId: 'sup_99',
        supplierName: 'Citrus Hub',
        receivedQty: 300,
        inspectedQty: 100,
        arrivalDate: DateTime(2026, 11, 30),
        deliveryOrderNo: 'DO-9988',
        notes: 'Penghantaran dari Cameron Highlands',
        lastUpdated: DateTime(2026, 11, 30),
      );

      final map = incoming.toMap();
      expect(map['fruit'], equals('Oren'));
      expect(map['receivedQty'], equals(300));
      expect(map['deliveryOrderNo'], equals('DO-9988'));

      final fromMap = IncomingInventoryModel.fromMap(map, id: 'inc_2');
      expect(fromMap.id, equals('inc_2'));
      expect(fromMap.supplierName, equals('Citrus Hub'));
      expect(fromMap.remainingQty, equals(200));
    });

    test('InventoryRepository CRUD and history logging in mock mode', () async {
      final repo = InventoryRepository(isFirebaseAvailable: false);

      // 1. Add item
      final item = InventoryModel(
        id: '',
        fruit: 'Pisang',
        location: 'Warehouse A',
        good: 10,
        ripe: 5,
        unripe: 3,
        rotten: 2,
      );

      final addedId = await repo.add(item, performedBy: 'TestAdmin');
      expect(addedId, isNotEmpty);

      // Verify watchAll stream emits the item
      final allItems = await repo.watchAll().first;
      expect(allItems.length, equals(1));
      expect(allItems.first.fruit, equals('Pisang'));
      expect(allItems.first.totalQty, equals(20));
      expect(allItems.first.batchId, startsWith('BATCH-'));

      // Verify history stream logs the ADD action
      final historyList = await repo.watchHistory().first;
      expect(historyList.length, equals(1));
      expect(historyList.first.action, equals('ADD'));
      expect(historyList.first.newQty, equals(20));

      // 2. Update item
      final updated = allItems.first.copyWith(
        good: 15,
        ripe: 5,
        unripe: 3,
        rotten: 2,
      );
      await repo.update(addedId, updated, previousItem: allItems.first);

      final itemsAfterUpdate = await repo.watchAll().first;
      expect(itemsAfterUpdate.first.good, equals(15));
      expect(itemsAfterUpdate.first.totalQty, equals(25));

      final historyAfterUpdate = await repo.watchHistory().first;
      expect(historyAfterUpdate.first.action, equals('UPDATE'));
      expect(historyAfterUpdate.first.previousQty, equals(20));
      expect(historyAfterUpdate.first.newQty, equals(25));

      // 3. Delete item
      await repo.delete(itemsAfterUpdate.first);
      final itemsAfterDelete = await repo.watchAll().first;
      expect(itemsAfterDelete.isEmpty, isTrue);

      final historyAfterDelete = await repo.watchHistory().first;
      expect(historyAfterDelete.first.action, equals('DELETE'));
    });

    test('InventoryRepository Incoming stock CRUD and transfer to Bahagian 2 works', () async {
      final repo = InventoryRepository(isFirebaseAvailable: false);

      // 1. Add incoming stock in Bahagian 1
      final incoming = IncomingInventoryModel(
        id: '',
        batchId: 'BATCH-IN-TEST',
        fruit: 'Pisang',
        supplierName: 'Ladang Segar Sdn Bhd',
        receivedQty: 100,
        inspectedQty: 0,
        location: 'Zon Penerimaan A',
        arrivalDate: DateTime(2026, 11, 30),
        lastUpdated: DateTime(2026, 11, 30),
      );

      final incId = await repo.addIncoming(incoming, performedBy: 'Admin QA');
      expect(incId, isNotEmpty);

      var incomingList = await repo.watchIncomingAll().first;
      expect(incomingList.length, equals(1));
      expect(incomingList.first.remainingQty, equals(100));
      expect(incomingList.first.status, equals('Menunggu Pemeriksaan'));

      // 2. Transfer inspected portion into Bahagian 2 (good: 40, ripe: 20, unripe: 10, rotten: 5 = 75 pcs)
      await repo.transferIncomingToInspected(
        incomingItem: incomingList.first,
        good: 40,
        ripe: 20,
        unripe: 10,
        rotten: 5,
        targetLocation: 'Bilik Sejuk B',
        performedBy: 'Ali Pemeriksa',
      );

      // Verify Bahagian 1 incoming item updated: inspectedQty = 75, remaining = 25, status = Sedang Diperiksa
      incomingList = await repo.watchIncomingAll().first;
      expect(incomingList.first.inspectedQty, equals(75));
      expect(incomingList.first.remainingQty, equals(25));
      expect(incomingList.first.status, equals('Sedang Diperiksa'));

      // Verify Bahagian 2 inventory received the new batch with 75 pcs total
      final inspectedList = await repo.watchAll().first;
      expect(inspectedList.length, equals(1));
      expect(inspectedList.first.totalQty, equals(75));
      expect(inspectedList.first.good, equals(40));
      expect(inspectedList.first.ripe, equals(20));
      expect(inspectedList.first.unripe, equals(10));
      expect(inspectedList.first.rotten, equals(5));

      // Verify audit history was logged
      final history = await repo.watchHistory().first;
      expect(history.any((h) => h.action == 'INSPECTION_TRANSFER'), isTrue);
    });

    test('Fruit detection scan sync increments inventory and prevents duplicate scans', () async {
      final repo = InventoryRepository(isFirebaseAvailable: false);

      final inspection = InspectionModel(
        id: 'insp_101',
        staffId: 'staff_1',
        staffName: 'Ali Inspector',
        supplierId: 'sup_1',
        supplierName: 'OrchardPro Farms',
        fruit: 'Banana',
        grade: FruitGrade.a,
        status: InspectionStatus.good,
        aiConfidence: 0.95,
        timestamp: DateTime.now(),
      );

      // 1. Initial scan sync
      await repo.syncFromScanInspection(inspection);

      var items = await repo.watchAll().first;
      expect(items.length, equals(1));
      expect(items.first.fruit, equals('Banana'));
      expect(items.first.good, equals(1));
      expect(items.first.totalQty, equals(1));

      var history = await repo.watchHistory().first;
      expect(history.first.action, equals('SCAN_DETECTION'));
      expect(history.first.performedBy, equals('Ali Inspector'));

      // 2. Duplicate scan with SAME inspection ID must be ignored!
      await repo.syncFromScanInspection(inspection);

      items = await repo.watchAll().first;
      expect(items.first.totalQty, equals(1), reason: 'Duplicate scan must NOT increment inventory');
      expect(items.first.good, equals(1));

      // 3. New scan with different inspection ID increments correctly
      final inspection2 = InspectionModel(
        id: 'insp_102',
        staffId: 'staff_1',
        staffName: 'Ali Inspector',
        supplierId: 'sup_1',
        supplierName: 'OrchardPro Farms',
        fruit: 'Banana',
        grade: FruitGrade.b,
        status: InspectionStatus.ripe,
        aiConfidence: 0.88,
        timestamp: DateTime.now(),
      );

      await repo.syncFromScanInspection(inspection2);
      items = await repo.watchAll().first;
      expect(items.first.totalQty, equals(2));
      expect(items.first.good, equals(1));
      expect(items.first.ripe, equals(1));
    });

    test('Enforces strict supplier matching + FIFO auto-deduct from Part 1 into Part 2 on scan', () async {
      final repo = InventoryRepository(isFirebaseAvailable: false);

      // Ladang Lama (sup_1) has 2 Pisang batches (older + newer); Ladang Baru (sup_2) has 1 Pisang batch; Ladang Oren (sup_3) has Oren
      await repo.addIncoming(
        IncomingInventoryModel(
          id: '',
          batchId: 'BATCH-LAMA-OLD',
          fruit: 'Pisang',
          supplierId: 'sup_1',
          supplierName: 'Ladang Lama',
          receivedQty: 5,
          inspectedQty: 0,
          arrivalDate: DateTime.now().subtract(const Duration(days: 3)),
          lastUpdated: DateTime.now(),
        ),
      );
      await repo.addIncoming(
        IncomingInventoryModel(
          id: '',
          batchId: 'BATCH-LAMA-NEW',
          fruit: 'Pisang',
          supplierId: 'sup_1',
          supplierName: 'Ladang Lama',
          receivedQty: 6,
          inspectedQty: 0,
          arrivalDate: DateTime.now().subtract(const Duration(days: 1)),
          lastUpdated: DateTime.now(),
        ),
      );
      await repo.addIncoming(
        IncomingInventoryModel(
          id: '',
          batchId: 'BATCH-BARU-1',
          fruit: 'Pisang',
          supplierId: 'sup_2',
          supplierName: 'Ladang Baru',
          receivedQty: 10,
          inspectedQty: 0,
          arrivalDate: DateTime.now(),
          lastUpdated: DateTime.now(),
        ),
      );
      await repo.addIncoming(
        IncomingInventoryModel(
          id: '',
          batchId: 'BATCH-OREN-1',
          fruit: 'Oren',
          supplierId: 'sup_3',
          supplierName: 'Ladang Oren',
          receivedQty: 4,
          inspectedQty: 0,
          arrivalDate: DateTime.now(),
          lastUpdated: DateTime.now(),
        ),
      );

      // 1. Scan as Ladang Baru (sup_2): must strictly deduct BATCH-BARU-1, NOT Ladang Lama's older batch
      final scanBaru = InspectionModel(
        id: 'scan_sup_2',
        staffId: 'staff_1',
        staffName: 'Ali',
        supplierId: 'sup_2',
        supplierName: 'Ladang Baru',
        fruit: 'Banana',
        grade: FruitGrade.a,
        status: InspectionStatus.good,
        aiConfidence: 0.95,
        timestamp: DateTime.now(),
      );

      final deducted1 = await repo.syncFromScanInspection(scanBaru);
      expect(deducted1, equals('BATCH-BARU-1'));

      var incomingList = await repo.watchIncomingAll().first;
      expect(incomingList.firstWhere((b) => b.batchId == 'BATCH-BARU-1').remainingQty, equals(9));
      expect(incomingList.firstWhere((b) => b.batchId == 'BATCH-LAMA-OLD').remainingQty, equals(5));
      expect(incomingList.firstWhere((b) => b.batchId == 'BATCH-LAMA-NEW').remainingQty, equals(6));

      // 2. Scan as Ladang Lama (sup_1): FIFO deducts BATCH-LAMA-OLD (not BATCH-LAMA-NEW) & creates separate Part 2 batch
      final scanLama = InspectionModel(
        id: 'scan_sup_1',
        staffId: 'staff_1',
        staffName: 'Ali',
        supplierId: 'sup_1',
        supplierName: 'Ladang Lama',
        fruit: 'Banana',
        grade: FruitGrade.a,
        status: InspectionStatus.ripe,
        aiConfidence: 0.94,
        timestamp: DateTime.now(),
      );

      final deducted2 = await repo.syncFromScanInspection(scanLama);
      expect(deducted2, equals('BATCH-LAMA-OLD'));

      incomingList = await repo.watchIncomingAll().first;
      final oldLama = incomingList.firstWhere((b) => b.batchId == 'BATCH-LAMA-OLD');
      expect(oldLama.inspectedQty, equals(1));
      expect(oldLama.remainingQty, equals(4));
      expect(oldLama.status, equals('Sedang Diperiksa'));
      expect(incomingList.firstWhere((b) => b.batchId == 'BATCH-LAMA-NEW').remainingQty, equals(6));

      // Verify Part 2 separates inspected batches by supplier
      var inspectedList = await repo.watchAll().first;
      expect(inspectedList.length, equals(2));
      expect(inspectedList.firstWhere((x) => x.supplierId == 'sup_2').good, equals(1));
      expect(inspectedList.firstWhere((x) => x.supplierId == 'sup_1').ripe, equals(1));

      // Duplicate scan ID must NOT double-deduct Part 1 or double-increment Part 2
      final dupResult = await repo.syncFromScanInspection(scanLama);
      expect(dupResult, isNull);
      incomingList = await repo.watchIncomingAll().first;
      expect(incomingList.firstWhere((b) => b.batchId == 'BATCH-LAMA-OLD').remainingQty, equals(4));
      inspectedList = await repo.watchAll().first;
      expect(inspectedList.firstWhere((x) => x.supplierId == 'sup_1').totalQty, equals(1));

      // 3. Scanning Oren as sup_1 (who has 0 Oren pending) must NOT touch sup_3's Oren stock
      final scanNoStock = InspectionModel(
        id: 'scan_no_stock',
        staffId: 'staff_1',
        staffName: 'Ali',
        supplierId: 'sup_1',
        supplierName: 'Ladang Lama',
        fruit: 'Orange',
        grade: FruitGrade.defective,
        status: InspectionStatus.rotten,
        aiConfidence: 0.91,
        timestamp: DateTime.now(),
      );
      final deducted3 = await repo.syncFromScanInspection(scanNoStock);
      expect(deducted3, isNull);
      incomingList = await repo.watchIncomingAll().first;
      expect(incomingList.firstWhere((b) => b.batchId == 'BATCH-OREN-1').remainingQty, equals(4));

      // Part 2 still records the inspected fruit under sup_1
      inspectedList = await repo.watchAll().first;
      expect(
        inspectedList.any((x) => x.supplierId == 'sup_1' && x.rotten == 1),
        isTrue,
      );
    });

    test('Completes FIFO incoming batch to Selesai, rolls over to next batch, and stays safe at 0', () async {
      final repo = InventoryRepository(isFirebaseAvailable: false);

      await repo.addIncoming(
        IncomingInventoryModel(
          id: '',
          batchId: 'BATCH-FIRST',
          fruit: 'Pisang',
          receivedQty: 1,
          inspectedQty: 0,
          arrivalDate: DateTime.now().subtract(const Duration(days: 1)),
          lastUpdated: DateTime.now(),
        ),
      );
      await repo.addIncoming(
        IncomingInventoryModel(
          id: '',
          batchId: 'BATCH-SECOND',
          fruit: 'Pisang',
          receivedQty: 1,
          inspectedQty: 0,
          arrivalDate: DateTime.now(),
          lastUpdated: DateTime.now(),
        ),
      );

      // Scan 1 exhausts BATCH-FIRST -> Selesai (remaining 0)
      await repo.syncFromScanInspection(
        InspectionModel(
          id: 's1',
          staffId: 'u1',
          staffName: 'Staff',
          supplierId: '',
          supplierName: '',
          fruit: 'Pisang',
          grade: FruitGrade.a,
          status: InspectionStatus.good,
          aiConfidence: 0.9,
          timestamp: DateTime.now(),
        ),
      );
      var incomingList = await repo.watchIncomingAll().first;
      final first = incomingList.firstWhere((b) => b.batchId == 'BATCH-FIRST');
      expect(first.inspectedQty, equals(1));
      expect(first.remainingQty, equals(0));
      expect(first.status, equals('Selesai'));

      // Scan 2 rolls over to BATCH-SECOND -> Selesai
      await repo.syncFromScanInspection(
        InspectionModel(
          id: 's2',
          staffId: 'u1',
          staffName: 'Staff',
          supplierId: '',
          supplierName: '',
          fruit: 'Pisang',
          grade: FruitGrade.a,
          status: InspectionStatus.ripe,
          aiConfidence: 0.9,
          timestamp: DateTime.now(),
        ),
      );
      incomingList = await repo.watchIncomingAll().first;
      final second = incomingList.firstWhere((b) => b.batchId == 'BATCH-SECOND');
      expect(second.inspectedQty, equals(1));
      expect(second.remainingQty, equals(0));
      expect(second.status, equals('Selesai'));

      // Scan 3 with no pending incoming stock still adds to Part 2 without negative balance
      await repo.syncFromScanInspection(
        InspectionModel(
          id: 's3',
          staffId: 'u1',
          staffName: 'Staff',
          supplierId: '',
          supplierName: '',
          fruit: 'Pisang',
          grade: FruitGrade.b,
          status: InspectionStatus.unripe,
          aiConfidence: 0.88,
          timestamp: DateTime.now(),
        ),
      );
      incomingList = await repo.watchIncomingAll().first;
      expect(incomingList.every((b) => b.remainingQty == 0), isTrue);

      final inspectedList = await repo.watchAll().first;
      expect(inspectedList.first.totalQty, equals(3));
      expect(inspectedList.first.good, equals(1));
      expect(inspectedList.first.ripe, equals(1));
      expect(inspectedList.first.unripe, equals(1));
    });

    test('InventoryMetrics calculates grand totals and batch counts correctly', () {
      final items = [
        InventoryModel(
          id: '1',
          fruit: 'Pisang',
          location: 'Warehouse A',
          good: 20,
          ripe: 10,
          unripe: 5,
          rotten: 2,
        ),
        InventoryModel(
          id: '2',
          fruit: 'Oren',
          location: 'Cold Store 1',
          good: 15,
          ripe: 5,
          unripe: 0,
          rotten: 1,
        ),
      ];

      final metrics = InventoryMetrics.fromItems(items);
      expect(metrics.totalInventory, equals(58)); // 37 + 21
      expect(metrics.totalGood, equals(35));
      expect(metrics.totalRipe, equals(15));
      expect(metrics.totalUnripe, equals(5));
      expect(metrics.totalRotten, equals(3));
      expect(metrics.totalBatches, equals(2));
    });

    test('IncomingInventoryMetrics calculates incoming totals correctly', () {
      final List<IncomingInventoryModel> incomingItems = [
        IncomingInventoryModel(
          id: '1',
          batchId: 'BATCH-IN-01',
          fruit: 'Pisang',
          receivedQty: 500,
          inspectedQty: 200,
          status: 'Sedang Diperiksa',
          arrivalDate: DateTime(2026, 11, 30),
          lastUpdated: DateTime(2026, 11, 30),
        ),
        IncomingInventoryModel(
          id: '2',
          batchId: 'BATCH-IN-02',
          fruit: 'Oren',
          receivedQty: 300,
          inspectedQty: 0,
          status: 'Menunggu Pemeriksaan',
          arrivalDate: DateTime(2026, 11, 30),
          lastUpdated: DateTime(2026, 11, 30),
        ),
      ];

      final metrics = IncomingInventoryMetrics.fromItems(incomingItems);
      expect(metrics.totalReceivedQty, equals(800));
      expect(metrics.totalInspectedQty, equals(200));
      expect(metrics.totalRemainingQty, equals(600));
      expect(metrics.totalBatches, equals(2));
      expect(metrics.pendingBatches, equals(2));
      expect(metrics.completedBatches, equals(0));
    });
  });

  group('InventoryMatrixScreen Widget Tests', () {
    testWidgets('renders Bahagian 2 by default and switches to Bahagian 1',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final List<InventoryModel> sampleItems = [
        InventoryModel(
          id: 'inv_1',
          batchId: 'BATCH-20261130-01',
          fruit: 'Pisang',
          good: 50,
          ripe: 30,
          unripe: 15,
          rotten: 5,
          totalQty: 100,
          location: 'Warehouse A',
          supplierName: 'Sinar Farms',
          status: 'Available',
          date: DateTime(2026, 11, 30),
          lastUpdated: DateTime(2026, 11, 30, 14, 30),
        ),
      ];

      final List<IncomingInventoryModel> sampleIncoming = [
        IncomingInventoryModel(
          id: 'inc_1',
          batchId: 'BATCH-IN-001',
          fruit: 'Oren',
          supplierName: 'Citrus Fresh',
          receivedQty: 250,
          inspectedQty: 50,
          deliveryOrderNo: 'DO-4433',
          location: 'Bilik Masuk 1',
          status: 'Sedang Diperiksa',
          arrivalDate: DateTime(2026, 11, 30),
          lastUpdated: DateTime(2026, 11, 30),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            inventoryProvider.overrideWith((ref) => Stream.value(sampleItems)),
            incomingInventoryProvider.overrideWith((ref) => Stream.value(sampleIncoming)),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: InventoryMatrixScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // ── 1. Check Header and Two-Part Switcher Tabs ──────────────────────────
      expect(find.text('Real-Time Inventory Management'), findsOneWidget);
      expect(find.textContaining(RegExp(r'(Firebase|Offline)')), findsOneWidget);
      expect(find.text('Part 1: Incoming Stock (Uninspected)'), findsOneWidget);
      expect(find.text('Part 2: Graded Stock (Inspected)'), findsOneWidget);

      // ── 2. Check Bahagian 2 Default Content (6 Summary Cards & 13 Columns) ─
      expect(find.text('Total Inventory'), findsOneWidget);
      expect(find.text('Total Good'), findsOneWidget);
      expect(find.text('Total Ripe (Good)'), findsOneWidget);
      expect(find.text('Total Unripe (Good)'), findsOneWidget);
      expect(find.text('Total Rotten'), findsOneWidget);
      expect(find.text('Total Batches'), findsOneWidget);

      // Check Table headers of Bahagian 2
      expect(find.text('ITEM'), findsOneWidget);
      expect(find.text('TOTAL QTY (PCS)'), findsOneWidget);
      expect(find.text('GOOD'), findsOneWidget);
      expect(find.text('RIPE (GOOD)'), findsOneWidget);
      expect(find.text('UNRIPE (GOOD)'), findsOneWidget);
      expect(find.text('ROTTEN'), findsOneWidget);
      expect(find.text('DATE'), findsOneWidget);
      expect(find.text('BATCH ID'), findsOneWidget);
      expect(find.text('SUPPLIER'), findsOneWidget);
      expect(find.text('LOCATION'), findsOneWidget);
      expect(find.text('STOCK STATUS'), findsOneWidget);
      expect(find.text('LAST UPDATED'), findsOneWidget);
      expect(find.text('ACTION'), findsOneWidget);

      // Check Bahagian 2 Item Data
      expect(find.text('BATCH-20261130-01'), findsOneWidget);
      expect(find.text('Pisang'), findsOneWidget);
      expect(find.text('100'), findsWidgets);
      expect(find.text('50'), findsWidgets);
      expect(find.text('30'), findsWidgets);
      expect(find.text('Warehouse A'), findsOneWidget);

      // ── 3. Switch to Part 1 (Incoming Stock Uninspected) ───────────────────
      await tester.tap(find.text('Part 1: Incoming Stock (Uninspected)'));
      await tester.pumpAndSettle();

      // Verify Part 1 Summary Cards
      expect(find.text('Total Arrived'), findsOneWidget);
      expect(find.text('Pending Inspection'), findsOneWidget);
      expect(find.text('Inspected'), findsOneWidget);
      expect(find.text('Total Incoming Batches'), findsOneWidget);

      // Verify Part 1 Action Button
      expect(find.text('Receive New Stock'), findsOneWidget);

      // Verify Part 1 Table Headers
      expect(find.text('INCOMING BATCH ID'), findsOneWidget);
      expect(find.text('SUPPLIER'), findsOneWidget);
      expect(find.text('DO NO.'), findsOneWidget);
      expect(find.text('ARRIVAL DATE'), findsOneWidget);
      expect(find.text('LOCATION'), findsOneWidget);
      expect(find.text('TOTAL (PCS)'), findsOneWidget);
      expect(find.text('UNINSPECTED BAL.'), findsOneWidget);
      expect(find.text('INSPECTION STATUS'), findsOneWidget);
      expect(find.text('ACTION'), findsOneWidget);

      // Verify Part 1 Item Data
      expect(find.text('BATCH-IN-001'), findsOneWidget);
      expect(find.text('Citrus Fresh'), findsOneWidget);
      expect(find.text('DO-4433'), findsOneWidget);
      expect(find.text('250'), findsWidgets); // Received qty
      expect(find.text('200'), findsWidgets); // Remaining qty (250 - 50)
      expect(find.text('Inspect & Move to P2'), findsOneWidget);

      // ── 4. Switch back to Part 2 ───────────────────────────────────────────
      await tester.tap(find.text('Part 2: Graded Stock (Inspected)'));
      await tester.pumpAndSettle();

      expect(find.text('Total Inventory'), findsOneWidget);
      expect(find.text('TOTAL QTY (PCS)'), findsOneWidget);
      expect(find.text('BATCH-20261130-01'), findsOneWidget);
    });
  });
}

