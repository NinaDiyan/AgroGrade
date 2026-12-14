import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../../shared/models/inventory_model.dart';
import '../../shared/models/inventory_history_model.dart';
import '../../shared/models/incoming_inventory_model.dart';
import '../../shared/models/inspection_model.dart';
import 'inspection_repository.dart';

/// Repository for real-time inventory CRUD, calculations, history tracking,
/// incoming stock (Bahagian 1) and inspected inventory (Bahagian 2).
class InventoryRepository {
  final bool _isFirebaseAvailable;

  InventoryRepository({required bool isFirebaseAvailable})
      : _isFirebaseAvailable = isFirebaseAvailable;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('inventory');
  CollectionReference<Map<String, dynamic>> get _incomingCollection =>
      _db.collection('incoming_inventory');
  CollectionReference<Map<String, dynamic>> get _historyCollection =>
      _db.collection('inventory_history');

  // In-memory mock list for offline / fallback
  final List<InventoryModel> _mockInventory = [];
  final List<IncomingInventoryModel> _mockIncoming = [];
  final List<InventoryHistoryModel> _mockHistory = [];
  final StreamController<List<InventoryModel>> _mockInventoryStream =
      StreamController<List<InventoryModel>>.broadcast();
  final StreamController<List<IncomingInventoryModel>> _mockIncomingStream =
      StreamController<List<IncomingInventoryModel>>.broadcast();
  final StreamController<List<InventoryHistoryModel>> _mockHistoryStream =
      StreamController<List<InventoryHistoryModel>>.broadcast();

  // ── Real-time Streams ─────────────────────────────────────────────────────

  /// Stream of all inventory records in real time (strictly allowed fruits: Pisang & Oren).
  Stream<List<InventoryModel>> watchAll() {
    if (!_isFirebaseAvailable) {
      return Stream.multi((controller) {
        controller.add(List.unmodifiable(_mockInventory.where(
            (item) => InspectionRepository.isAllowedFruit(item.fruit))));
        final sub = _mockInventoryStream.stream.listen((list) => controller.add(
            list
                .where((item) =>
                    InspectionRepository.isAllowedFruit(item.fruit))
                .toList()));
        controller.onCancel = () => sub.cancel();
      });
    }

    return Stream.multi((controller) {
      StreamSubscription? sub;
      sub = _collection.snapshots().listen(
        (snapshot) {
          try {
            final items = snapshot.docs
                .map(InventoryModel.fromFirestore)
                .where((item) => InspectionRepository.isAllowedFruit(item.fruit))
                .toList();
            // Sort by lastUpdated descending by default
            items.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
            controller.add(items);
          } catch (e, st) {
            debugPrint('[InventoryRepository] watchAll parse error: $e\n$st');
            controller.add(<InventoryModel>[]);
          }
        },
        onError: (error) {
          debugPrint('[InventoryRepository] watchAll stream error: $error');
          controller.add(List.unmodifiable(_mockInventory.where(
              (item) => InspectionRepository.isAllowedFruit(item.fruit))));
        },
      );
      controller.onCancel = () => sub?.cancel();
    });
  }

  /// Stream of all incoming uninspected inventory records (Bahagian 1: Belum Diperiksa).
  Stream<List<IncomingInventoryModel>> watchIncomingAll() {
    if (!_isFirebaseAvailable) {
      return Stream.multi((controller) {
        controller.add(List.unmodifiable(_mockIncoming.where(
            (item) => InspectionRepository.isAllowedFruit(item.fruit))));
        final sub = _mockIncomingStream.stream.listen((list) => controller.add(
            list
                .where((item) =>
                    InspectionRepository.isAllowedFruit(item.fruit))
                .toList()));
        controller.onCancel = () => sub.cancel();
      });
    }

    return Stream.multi((controller) {
      StreamSubscription? sub;
      sub = _incomingCollection.snapshots().listen(
        (snapshot) {
          try {
            final items = snapshot.docs
                .map(IncomingInventoryModel.fromFirestore)
                .where((item) => InspectionRepository.isAllowedFruit(item.fruit))
                .toList();
            items.sort((a, b) => b.arrivalDate.compareTo(a.arrivalDate));
            controller.add(items);
          } catch (e, st) {
            debugPrint('[InventoryRepository] watchIncomingAll parse error: $e\n$st');
            controller.add(<IncomingInventoryModel>[]);
          }
        },
        onError: (error) {
          debugPrint('[InventoryRepository] watchIncomingAll stream error: $error');
          // If Firestore is unreachable or permission error, emit fallback so UI NEVER hangs
          controller.add(List.unmodifiable(_mockIncoming.where(
              (item) => InspectionRepository.isAllowedFruit(item.fruit))));
        },
      );
      controller.onCancel = () => sub?.cancel();
    });
  }

  /// Stream of inventory history records in real time with optional filters.
  Stream<List<InventoryHistoryModel>> watchHistory({
    String? batchId,
    DateTime? date,
  }) {
    if (!_isFirebaseAvailable) {
      return Stream.multi((controller) {
        var list = List<InventoryHistoryModel>.from(_mockHistory);
        if (batchId != null && batchId.isNotEmpty) {
          list = list
              .where((h) =>
                  h.batchId.toLowerCase().contains(batchId.toLowerCase()))
              .toList();
        }
        if (date != null) {
          list = list
              .where((h) =>
                  h.timestamp.year == date.year &&
                  h.timestamp.month == date.month &&
                  h.timestamp.day == date.day)
              .toList();
        }
        controller.add(List.unmodifiable(list));
        final sub = _mockHistoryStream.stream.listen((all) {
          var filtered = List<InventoryHistoryModel>.from(all);
          if (batchId != null && batchId.isNotEmpty) {
            filtered = filtered
                .where((h) =>
                    h.batchId.toLowerCase().contains(batchId.toLowerCase()))
                .toList();
          }
          if (date != null) {
            filtered = filtered
                .where((h) =>
                    h.timestamp.year == date.year &&
                    h.timestamp.month == date.month &&
                    h.timestamp.day == date.day)
                .toList();
          }
          controller.add(List.unmodifiable(filtered));
        });
        controller.onCancel = () => sub.cancel();
      });
    }

    return _historyCollection.snapshots().map((snapshot) {
      var list = snapshot.docs
          .map(InventoryHistoryModel.fromFirestore)
          .toList();

      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      if (batchId != null && batchId.isNotEmpty) {
        list = list
            .where((h) =>
                h.batchId.toLowerCase().contains(batchId.toLowerCase()))
            .toList();
      }
      if (date != null) {
        list = list
            .where((h) =>
                h.timestamp.year == date.year &&
                h.timestamp.month == date.month &&
                h.timestamp.day == date.day)
            .toList();
      }

      return list;
    }).handleError((error) {
      debugPrint('[InventoryRepository] watchHistory stream error: $error');
      return <InventoryHistoryModel>[];
    });
  }

  // ── Write / Mutations ─────────────────────────────────────────────────────

  /// Generate a unique Batch ID: BATCH-YYYYMMDD-XXX
  String generateBatchId() {
    final now = DateTime.now();
    final datePart = DateFormat('yyyyMMdd').format(now);
    final randomPart = (Random().nextInt(900) + 100).toString();
    return 'BATCH-$datePart-$randomPart';
  }

  /// Add a new inventory record and record transaction history.
  Future<String> add(
    InventoryModel item, {
    String performedBy = 'Admin',
  }) async {
    final validBatchId =
        item.batchId.isNotEmpty ? item.batchId : generateBatchId();
    final calculatedTotal =
        item.good + item.ripe + item.unripe + item.rotten;
    final total = calculatedTotal > 0 ? calculatedTotal : item.totalQty;
    final status = InventoryModel.calculateStatus(total);

    final finalItem = item.copyWith(
      batchId: validBatchId,
      totalQty: total,
      status: status,
      lastUpdated: DateTime.now(),
    );

    if (!_isFirebaseAvailable) {
      final mockId = 'mock_inv_${DateTime.now().millisecondsSinceEpoch}';
      final itemWithId = finalItem.copyWith(id: mockId);
      _mockInventory.insert(0, itemWithId);
      _mockInventoryStream.add(List.unmodifiable(_mockInventory));

      _mockHistory.insert(
        0,
        InventoryHistoryModel(
          id: 'mock_hist_${DateTime.now().millisecondsSinceEpoch}',
          inventoryId: mockId,
          batchId: validBatchId,
          fruit: finalItem.fruit,
          action: 'ADD',
          previousQty: 0,
          newQty: total,
          changeDetails:
              'Batch created (Good: ${finalItem.good}, Ripe: ${finalItem.ripe}, Unripe: ${finalItem.unripe}, Rotten: ${finalItem.rotten})',
          timestamp: DateTime.now(),
          performedBy: performedBy,
        ),
      );
      _mockHistoryStream.add(List.unmodifiable(_mockHistory));
      return mockId;
    }

    final docRef = await _collection.add(finalItem.toMap());

    // Record history log
    try {
      await _historyCollection.add({
        'inventoryId': docRef.id,
        'batchId': validBatchId,
        'fruit': finalItem.fruit,
        'action': 'ADD',
        'previousQty': 0,
        'newQty': total,
        'changeDetails':
            'Batch created (Good: ${finalItem.good}, Ripe: ${finalItem.ripe}, Unripe: ${finalItem.unripe}, Rotten: ${finalItem.rotten})',
        'timestamp': FieldValue.serverTimestamp(),
        'performedBy': performedBy,
      });
    } catch (e) {
      debugPrint('[InventoryRepository] History log failed: $e');
    }

    return docRef.id;
  }

  /// Update an inventory record and log changes in history.
  Future<void> update(
    String id,
    dynamic dataOrItem, {
    InventoryModel? previousItem,
    String performedBy = 'Admin',
  }) async {
    InventoryModel updatedItem;
    if (dataOrItem is InventoryModel) {
      final sum = dataOrItem.good +
          dataOrItem.ripe +
          dataOrItem.unripe +
          dataOrItem.rotten;
      final total = sum > 0 ? sum : dataOrItem.totalQty;
      updatedItem = dataOrItem.copyWith(
        id: id,
        totalQty: total,
        status: InventoryModel.calculateStatus(total),
        lastUpdated: DateTime.now(),
      );
    } else if (dataOrItem is Map<String, dynamic>) {
      final good = (dataOrItem['good'] ?? previousItem?.good ?? 0) as int;
      final ripe = (dataOrItem['ripe'] ?? previousItem?.ripe ?? 0) as int;
      final unripe = (dataOrItem['unripe'] ?? previousItem?.unripe ?? 0) as int;
      final rotten = (dataOrItem['rotten'] ?? previousItem?.rotten ?? 0) as int;
      final legacyQty =
          (dataOrItem['qty'] ?? previousItem?.totalQty ?? 0) as int;
      final sum = good + ripe + unripe + rotten;
      final total = sum > 0 ? sum : legacyQty;

      updatedItem = InventoryModel(
        id: id,
        batchId: dataOrItem['batchId'] ?? previousItem?.batchId ?? '',
        fruit: dataOrItem['fruit'] ?? previousItem?.fruit ?? '',
        good: good,
        ripe: ripe,
        unripe: unripe,
        rotten: rotten,
        totalQty: total,
        date: previousItem?.date ?? DateTime.now(),
        lastUpdated: DateTime.now(),
        supplierId: dataOrItem['supplierId'] ?? previousItem?.supplierId ?? '',
        supplierName:
            dataOrItem['supplierName'] ?? previousItem?.supplierName ?? '',
        location: dataOrItem['location'] ??
            previousItem?.location ??
            'Warehouse A',
        status: InventoryModel.calculateStatus(total),
      );
    } else {
      throw ArgumentError('dataOrItem must be InventoryModel or Map');
    }

    if (!_isFirebaseAvailable) {
      final idx = _mockInventory.indexWhere((x) => x.id == id);
      if (idx != -1) {
        final prev = _mockInventory[idx];
        _mockInventory[idx] = updatedItem;
        _mockInventoryStream.add(List.unmodifiable(_mockInventory));

        _mockHistory.insert(
          0,
          InventoryHistoryModel(
            id: 'mock_hist_${DateTime.now().millisecondsSinceEpoch}',
            inventoryId: id,
            batchId: updatedItem.batchId,
            fruit: updatedItem.fruit,
            action: 'UPDATE',
            previousQty: prev.totalQty,
            newQty: updatedItem.totalQty,
            changeDetails:
                'Updated quantities (Good: ${prev.good}->${updatedItem.good}, Ripe: ${prev.ripe}->${updatedItem.ripe}, Unripe: ${prev.unripe}->${updatedItem.unripe}, Rotten: ${prev.rotten}->${updatedItem.rotten})',
            timestamp: DateTime.now(),
            performedBy: performedBy,
          ),
        );
        _mockHistoryStream.add(List.unmodifiable(_mockHistory));
      }
      return;
    }

    await _collection.doc(id).set(updatedItem.toMap(), SetOptions(merge: true));

    // Record history log
    try {
      final prevGood = previousItem?.good ?? '?';
      final prevRipe = previousItem?.ripe ?? '?';
      final prevUnripe = previousItem?.unripe ?? '?';
      final prevRotten = previousItem?.rotten ?? '?';

      await _historyCollection.add({
        'inventoryId': id,
        'batchId': updatedItem.batchId,
        'fruit': updatedItem.fruit,
        'action': 'UPDATE',
        'previousQty': previousItem?.totalQty ?? 0,
        'newQty': updatedItem.totalQty,
        'changeDetails':
            'Updated quantities (Good: $prevGood->${updatedItem.good}, Ripe: $prevRipe->${updatedItem.ripe}, Unripe: $prevUnripe->${updatedItem.unripe}, Rotten: $prevRotten->${updatedItem.rotten})',
        'timestamp': FieldValue.serverTimestamp(),
        'performedBy': performedBy,
      });
    } catch (e) {
      debugPrint('[InventoryRepository] Update history log failed: $e');
    }
  }

  /// Delete an inventory record and log deletion in history.
  Future<void> delete(
    dynamic idOrItem, {
    String performedBy = 'Admin',
  }) async {
    String id;
    InventoryModel? item;

    if (idOrItem is InventoryModel) {
      id = idOrItem.id;
      item = idOrItem;
    } else if (idOrItem is String) {
      id = idOrItem;
    } else {
      throw ArgumentError('idOrItem must be String or InventoryModel');
    }

    if (!_isFirebaseAvailable) {
      final idx = _mockInventory.indexWhere((x) => x.id == id);
      if (idx != -1) {
        final deleted = _mockInventory.removeAt(idx);
        _mockInventoryStream.add(List.unmodifiable(_mockInventory));

        _mockHistory.insert(
          0,
          InventoryHistoryModel(
            id: 'mock_hist_${DateTime.now().millisecondsSinceEpoch}',
            inventoryId: id,
            batchId: deleted.batchId,
            fruit: deleted.fruit,
            action: 'DELETE',
            previousQty: deleted.totalQty,
            newQty: 0,
            changeDetails: 'Batch deleted: ${deleted.batchId} (${deleted.fruit})',
            timestamp: DateTime.now(),
            performedBy: performedBy,
          ),
        );
        _mockHistoryStream.add(List.unmodifiable(_mockHistory));
      }
      return;
    }

    // If item was not passed, fetch it to get batchId and fruit for history
    if (item == null) {
      try {
        final doc = await _collection.doc(id).get();
        if (doc.exists) {
          item = InventoryModel.fromFirestore(doc);
        }
      } catch (e) {
        debugPrint('[InventoryRepository] Error fetching item for delete: $e');
      }
    }

    await _collection.doc(id).delete();

    // Record history log
    try {
      await _historyCollection.add({
        'inventoryId': id,
        'batchId': item?.batchId ?? '',
        'fruit': item?.fruit ?? '',
        'action': 'DELETE',
        'previousQty': item?.totalQty ?? 0,
        'newQty': 0,
        'changeDetails':
            'Batch deleted: ${item?.batchId ?? id} (${item?.fruit ?? 'Item'})',
        'timestamp': FieldValue.serverTimestamp(),
        'performedBy': performedBy,
      });
    } catch (e) {
      debugPrint('[InventoryRepository] Delete history log failed: $e');
    }
  }

  // ── Bahagian 1: Incoming Inventory (Stok Masuk Belum Diperiksa) ───────────

  /// Generate a unique Incoming Batch ID: BATCH-IN-YYYYMMDD-XXX
  String generateIncomingBatchId() {
    final now = DateTime.now();
    final datePart = DateFormat('yyyyMMdd').format(now);
    final randomPart = (Random().nextInt(900) + 100).toString();
    return 'BATCH-IN-$datePart-$randomPart';
  }

  /// Add newly received stock from supplier (Bahagian 1: Belum Diperiksa)
  Future<String> addIncoming(
    IncomingInventoryModel item, {
    String performedBy = 'Admin',
  }) async {
    final validBatchId =
        item.batchId.isNotEmpty ? item.batchId : generateIncomingBatchId();
    final normalizedFruit = InspectionRepository.normalizeFruit(item.fruit);

    final finalItem = item.copyWith(
      batchId: validBatchId,
      fruit: normalizedFruit,
      lastUpdated: DateTime.now(),
    );

    if (!_isFirebaseAvailable) {
      final mockId = 'mock_inc_${DateTime.now().millisecondsSinceEpoch}';
      final itemWithId = finalItem.copyWith(id: mockId);
      _mockIncoming.insert(0, itemWithId);
      _mockIncomingStream.add(List.unmodifiable(_mockIncoming));

      _mockHistory.insert(
        0,
        InventoryHistoryModel(
          id: 'mock_hist_${DateTime.now().millisecondsSinceEpoch}',
          inventoryId: mockId,
          batchId: validBatchId,
          fruit: normalizedFruit,
          action: 'INCOMING_RECEIVED',
          previousQty: 0,
          newQty: finalItem.receivedQty,
          changeDetails:
              'Stok baru diterima dari pembekal ${finalItem.supplierName}: ${finalItem.receivedQty} PCS (DO: ${finalItem.deliveryOrderNo})',
          timestamp: DateTime.now(),
          performedBy: performedBy,
        ),
      );
      _mockHistoryStream.add(List.unmodifiable(_mockHistory));
      return mockId;
    }

    final docRef = await _incomingCollection.add(finalItem.toMap());

    // Record history log (fire-and-forget so the dialog never waits on it)
    _historyCollection.add({
      'inventoryId': docRef.id,
      'batchId': validBatchId,
      'fruit': normalizedFruit,
      'action': 'INCOMING_RECEIVED',
      'previousQty': 0,
      'newQty': finalItem.receivedQty,
      'changeDetails':
          'Stok baru diterima dari pembekal ${finalItem.supplierName}: ${finalItem.receivedQty} PCS (DO: ${finalItem.deliveryOrderNo})',
      'timestamp': FieldValue.serverTimestamp(),
      'performedBy': performedBy,
    }).catchError((e) {
      debugPrint('[InventoryRepository] Incoming history log failed: $e');
      return _historyCollection.doc();
    });

    return docRef.id;
  }

  /// Update an incoming shipment record
  Future<void> updateIncoming(
    String id,
    IncomingInventoryModel item, {
    String performedBy = 'Admin',
  }) async {
    final normalizedFruit = InspectionRepository.normalizeFruit(item.fruit);
    final updated = item.copyWith(
      id: id,
      fruit: normalizedFruit,
      lastUpdated: DateTime.now(),
    );

    if (!_isFirebaseAvailable) {
      final idx = _mockIncoming.indexWhere((x) => x.id == id);
      if (idx != -1) {
        _mockIncoming[idx] = updated;
        _mockIncomingStream.add(List.unmodifiable(_mockIncoming));
      }
      return;
    }

    await _incomingCollection.doc(id).set(updated.toMap(), SetOptions(merge: true));
  }

  /// Delete an incoming shipment record
  Future<void> deleteIncoming(
    IncomingInventoryModel item, {
    String performedBy = 'Admin',
  }) async {
    if (!_isFirebaseAvailable) {
      _mockIncoming.removeWhere((x) => x.id == item.id);
      _mockIncomingStream.add(List.unmodifiable(_mockIncoming));
      return;
    }

    await _incomingCollection.doc(item.id).delete();

    try {
      await _historyCollection.add({
        'inventoryId': item.id,
        'batchId': item.batchId,
        'fruit': item.fruit,
        'action': 'INCOMING_DELETE',
        'previousQty': item.receivedQty,
        'newQty': 0,
        'changeDetails': 'Batch stok masuk dipadam: ${item.batchId}',
        'timestamp': FieldValue.serverTimestamp(),
        'performedBy': performedBy,
      });
    } catch (e) {
      debugPrint('[InventoryRepository] Incoming delete history log failed: $e');
    }
  }

  /// Transfer inspected quantity from Bahagian 1 (Incoming) directly into Bahagian 2 (Inspected Inventory)
  Future<void> transferIncomingToInspected({
    required IncomingInventoryModel incomingItem,
    required int good,
    required int ripe,
    required int unripe,
    required int rotten,
    String? targetLocation,
    String performedBy = 'Admin / Inspector',
  }) async {
    final inspectedTotal = good + ripe + unripe + rotten;
    if (inspectedTotal <= 0) return;

    final newInspectedQty = incomingItem.inspectedQty + inspectedTotal;
    final updatedStatus = IncomingInventoryModel.calculateStatus(
      incomingItem.receivedQty,
      newInspectedQty,
    );

    // 1. Update Bahagian 1 (Incoming Stock)
    final updatedIncoming = incomingItem.copyWith(
      inspectedQty: newInspectedQty,
      status: updatedStatus,
      lastUpdated: DateTime.now(),
    );

    if (!_isFirebaseAvailable) {
      final idx = _mockIncoming.indexWhere((x) => x.id == incomingItem.id);
      if (idx != -1) {
        _mockIncoming[idx] = updatedIncoming;
        _mockIncomingStream.add(List.unmodifiable(_mockIncoming));
      }
    } else {
      await _incomingCollection.doc(incomingItem.id).set(
            updatedIncoming.toMap(),
            SetOptions(merge: true),
          );
    }

    // 2. Add / Transfer directly into Bahagian 2 (Inspected Inventory)
    final inspectedBatchId =
        incomingItem.batchId.replaceFirst('BATCH-IN-', 'BATCH-QC-');
    final inspectedModel = InventoryModel(
      id: '',
      batchId: inspectedBatchId,
      fruit: InspectionRepository.normalizeFruit(incomingItem.fruit),
      good: good,
      ripe: ripe,
      unripe: unripe,
      rotten: rotten,
      totalQty: inspectedTotal,
      date: DateTime.now(),
      lastUpdated: DateTime.now(),
      supplierId: incomingItem.supplierId,
      supplierName: incomingItem.supplierName,
      location: targetLocation ?? incomingItem.location,
      status: InventoryModel.calculateStatus(inspectedTotal),
    );

    await add(inspectedModel, performedBy: performedBy);

    // 3. Log transfer in inventory_history
    if (!_isFirebaseAvailable) {
      _mockHistory.insert(
        0,
        InventoryHistoryModel(
          id: 'hist_${DateTime.now().millisecondsSinceEpoch}',
          inventoryId: incomingItem.id,
          batchId: incomingItem.batchId,
          fruit: incomingItem.fruit,
          action: 'INSPECTION_TRANSFER',
          previousQty: incomingItem.inspectedQty,
          newQty: newInspectedQty,
          changeDetails:
              'Pemeriksaan selesai: $inspectedTotal PCS dipindahkan ke Bahagian 2 (Good: $good, Ripe: $ripe, Unripe: $unripe, Rotten: $rotten)',
          timestamp: DateTime.now(),
          performedBy: performedBy,
        ),
      );
      _mockHistoryStream.add(List.unmodifiable(_mockHistory));
    } else {
      try {
        await _historyCollection.add({
          'inventoryId': incomingItem.id,
          'batchId': incomingItem.batchId,
          'fruit': incomingItem.fruit,
          'action': 'INSPECTION_TRANSFER',
          'previousQty': incomingItem.inspectedQty,
          'newQty': newInspectedQty,
          'changeDetails':
              'Pemeriksaan selesai: $inspectedTotal PCS dipindahkan ke Bahagian 2 (Good: $good, Ripe: $ripe, Unripe: $unripe, Rotten: $rotten)',
          'timestamp': FieldValue.serverTimestamp(),
          'performedBy': performedBy,
        });
      } catch (e) {
        debugPrint('[InventoryRepository] Transfer history log failed: $e');
      }
    }
  }

  // ── Fruit Detection Automatic Sync ────────────────────────────────────────

  /// Synchronize fruit detection scan directly into Firebase real-time inventory.
  /// Prevents duplicate updates from the same scanning transaction.
  Future<void> syncFromScanInspection(InspectionModel inspection) async {
    final scanLogDocId = 'scan_${inspection.id}';

    // Normalize fruit name (e.g., 'Banana' or 'Orange')
    final fruitName = inspection.fruit.trim().isNotEmpty
        ? inspection.fruit.trim()
        : 'Banana';

    // Quality category
    final isGood = inspection.status == InspectionStatus.good;
    final isRipe = inspection.status == InspectionStatus.ripe;
    final isUnripe = inspection.status == InspectionStatus.unripe;
    final isRotten = inspection.status == InspectionStatus.rotten;

    final qualityLabel = isGood
        ? 'Good'
        : isRipe
            ? 'Ripe'
            : isUnripe
                ? 'Unripe'
                : 'Rotten';

    if (!_isFirebaseAvailable) {
      // Check deduplication in mock history
      if (_mockHistory.any((h) => h.id == scanLogDocId)) {
        debugPrint(
            '[InventoryRepository] Duplicate scan ignored: ${inspection.id}');
        return;
      }

      // Find or create batch in mock
      final idx = _mockInventory.indexWhere(
        (x) => x.fruit.toLowerCase() == fruitName.toLowerCase(),
      );

      InventoryModel target;
      int prevQty = 0;
      if (idx != -1) {
        final curr = _mockInventory[idx];
        prevQty = curr.totalQty;
        target = curr.copyWith(
          good: curr.good + (isGood ? 1 : 0),
          ripe: curr.ripe + (isRipe ? 1 : 0),
          unripe: curr.unripe + (isUnripe ? 1 : 0),
          rotten: curr.rotten + (isRotten ? 1 : 0),
          totalQty: curr.totalQty + 1,
          status: InventoryModel.calculateStatus(curr.totalQty + 1),
          lastUpdated: DateTime.now(),
        );
        _mockInventory[idx] = target;
      } else {
        final batchId = generateBatchId();
        target = InventoryModel(
          id: 'mock_inv_${DateTime.now().millisecondsSinceEpoch}',
          batchId: batchId,
          fruit: fruitName,
          good: isGood ? 1 : 0,
          ripe: isRipe ? 1 : 0,
          unripe: isUnripe ? 1 : 0,
          rotten: isRotten ? 1 : 0,
          totalQty: 1,
          supplierId: inspection.supplierId,
          supplierName: inspection.supplierName,
          location: 'Warehouse A',
          date: inspection.timestamp,
          lastUpdated: DateTime.now(),
        );
        _mockInventory.insert(0, target);
      }

      _mockInventoryStream.add(List.unmodifiable(_mockInventory));

      _mockHistory.insert(
        0,
        InventoryHistoryModel(
          id: scanLogDocId,
          inventoryId: target.id,
          batchId: target.batchId,
          fruit: fruitName,
          action: 'SCAN_DETECTION',
          previousQty: prevQty,
          newQty: target.totalQty,
          changeDetails:
              'Scanned 1 $qualityLabel $fruitName (Inspector: ${inspection.staffName})',
          timestamp: inspection.timestamp,
          performedBy: inspection.staffName.isNotEmpty
              ? inspection.staffName
              : 'Fruit Scanner',
        ),
      );
      _mockHistoryStream.add(List.unmodifiable(_mockHistory));
      return;
    }

    // Firebase Firestore Deduplication check
    try {
      final historyDoc = await _historyCollection.doc(scanLogDocId).get();
      if (historyDoc.exists) {
        debugPrint(
            '[InventoryRepository] Duplicate scan inspection already processed: ${inspection.id}');
        return;
      }

      // Query for an existing inventory record for this fruit
      final querySnapshot = await _collection
          .where('fruit', isEqualTo: fruitName)
          .limit(1)
          .get();

      String targetInvId;
      String batchId;
      int prevQty = 0;
      int newQty = 1;

      if (querySnapshot.docs.isNotEmpty) {
        final existingDoc = querySnapshot.docs.first;
        targetInvId = existingDoc.id;
        final currModel = InventoryModel.fromFirestore(existingDoc);
        batchId = currModel.batchId;
        prevQty = currModel.totalQty;
        newQty = prevQty + 1;

        // Atomic increments to prevent race conditions during simultaneous scans
        final updateMap = <String, dynamic>{
          'lastUpdated': FieldValue.serverTimestamp(),
          'totalQty': FieldValue.increment(1),
          'qty': FieldValue.increment(1),
        };
        if (isGood) updateMap['good'] = FieldValue.increment(1);
        if (isRipe) updateMap['ripe'] = FieldValue.increment(1);
        if (isUnripe) updateMap['unripe'] = FieldValue.increment(1);
        if (isRotten) updateMap['rotten'] = FieldValue.increment(1);

        await _collection.doc(targetInvId).update(updateMap);
      } else {
        // Create new batch for this fruit
        batchId = generateBatchId();
        final newBatch = InventoryModel(
          id: '',
          batchId: batchId,
          fruit: fruitName,
          good: isGood ? 1 : 0,
          ripe: isRipe ? 1 : 0,
          unripe: isUnripe ? 1 : 0,
          rotten: isRotten ? 1 : 0,
          totalQty: 1,
          date: inspection.timestamp,
          lastUpdated: DateTime.now(),
          supplierId: inspection.supplierId,
          supplierName: inspection.supplierName,
          location: 'Warehouse A',
          status: 'Available',
        );
        final docRef = await _collection.add(newBatch.toMap());
        targetInvId = docRef.id;
      }

      // Atomic write to inventory_history with doc ID scan_{inspectionId} to guarantee idempotency
      await _historyCollection.doc(scanLogDocId).set({
        'inventoryId': targetInvId,
        'batchId': batchId,
        'fruit': fruitName,
        'action': 'SCAN_DETECTION',
        'previousQty': prevQty,
        'newQty': newQty,
        'changeDetails':
            'Scanned 1 $qualityLabel $fruitName (Inspector: ${inspection.staffName})',
        'timestamp': Timestamp.fromDate(inspection.timestamp),
        'performedBy': inspection.staffName.isNotEmpty
            ? inspection.staffName
            : 'Fruit Scanner',
      });

      debugPrint(
          '[InventoryRepository] Successfully synced scan ${inspection.id} to batch $batchId ($fruitName +1 $qualityLabel)');
    } catch (e) {
      debugPrint('[InventoryRepository] Error in syncFromScanInspection: $e');
    }
  }

  // ── Real Data Synchronization & Legacy Purge ──────────────────────────────

  /// Permanently delete legacy dummy inventory items (Papaya, Apple, etc.) from Firestore
  Future<int> purgeLegacyDummyInventory() async {
    if (!_isFirebaseAvailable) return 0;
    try {
      final snap = await _collection.get();
      int count = 0;
      final batch = _db.batch();
      for (final doc in snap.docs) {
        final fruit = doc.data()['fruit'] as String? ?? '';
        if (!InspectionRepository.isAllowedFruit(fruit)) {
          batch.delete(doc.reference);
          count++;
          debugPrint(
              '[InventoryRepository] Purging dummy inventory record: $fruit (${doc.id})');
        }
      }
      if (count > 0) {
        await batch.commit();
        debugPrint(
            '[InventoryRepository] Successfully purged $count legacy dummy inventory records.');
      }
      return count;
    } catch (e) {
      debugPrint('[InventoryRepository] purgeLegacyDummyInventory error: $e');
      return 0;
    }
  }

  bool _isSyncing = false;
  DateTime? _lastSyncTime;

  /// Automatically synchronize inventory with real inspection data from Firestore
  Future<void> syncFromRealInspections({bool force = false}) async {
    if (!_isFirebaseAvailable) return;
    if (_isSyncing) return;
    if (!force &&
        _lastSyncTime != null &&
        DateTime.now().difference(_lastSyncTime!).inSeconds < 45) {
      return;
    }
    _isSyncing = true;
    try {
      _lastSyncTime = DateTime.now();
      // 1. Purge legacy dummy items (Papaya, Apple, etc.)
      await purgeLegacyDummyInventory();

      // 2. Fetch real inspections from Firestore
      final inspSnap = await _db.collection('inspections').get();
      final validInspections = inspSnap.docs
          .map(InspectionModel.fromFirestore)
          .where((m) => InspectionRepository.isAllowedFruit(m.fruit))
          .toList();

      if (validInspections.isEmpty) {
        debugPrint(
            '[InventoryRepository] No Firestore inspections found to aggregate.');
        return;
      }

      // Group inspections by fruit (Pisang, Oren) and supplier
      final Map<String, List<InspectionModel>> groups = {};
      for (final insp in validInspections) {
        final fruit = InspectionRepository.normalizeFruit(insp.fruit);
        final key =
            '${fruit}_${insp.supplierName.isNotEmpty ? insp.supplierName : 'OrchardPro Farms'}';
        groups.putIfAbsent(key, () => []).add(insp);
      }

      // Query current inventory batches in Firestore
      final invSnap = await _collection.get();
      final currentBatches =
          invSnap.docs.map(InventoryModel.fromFirestore).toList();

      final batch = _db.batch();

      for (final entry in groups.entries) {
        final inspList = entry.value;
        final sample = inspList.first;
        final fruit = InspectionRepository.normalizeFruit(sample.fruit);
        final supplierName = sample.supplierName.isNotEmpty
            ? sample.supplierName
            : 'OrchardPro Farms';
        final supplierId = sample.supplierId;

        int good = 0;
        int ripe = 0;
        int unripe = 0;
        int rotten = 0;

        DateTime latestDate = inspList.first.timestamp;
        for (final item in inspList) {
          if (item.timestamp.isAfter(latestDate)) {
            latestDate = item.timestamp;
          }
          switch (item.status) {
            case InspectionStatus.good:
              good++;
              break;
            case InspectionStatus.ripe:
              ripe++;
              break;
            case InspectionStatus.unripe:
              unripe++;
              break;
            case InspectionStatus.rotten:
              rotten++;
              break;
          }
        }

        final total = good + ripe + unripe + rotten;

        // Check if an existing batch matches this fruit & supplier
        final existing = currentBatches
            .where((b) =>
                InspectionRepository.normalizeFruit(b.fruit) == fruit &&
                (b.supplierName == supplierName || b.supplierName.isEmpty))
            .firstOrNull;

        if (existing != null) {
          final docRef = _collection.doc(existing.id);
          batch.update(docRef, {
            'fruit': fruit,
            'good': good,
            'ripe': ripe,
            'unripe': unripe,
            'rotten': rotten,
            'totalQty': total,
            'qty': total,
            'status': InventoryModel.calculateStatus(total),
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        } else {
          final newDocRef = _collection.doc();
          final batchId =
              'BATCH-${DateFormat('yyyyMMdd').format(latestDate)}-${fruit.toUpperCase()}';
          final newInv = InventoryModel(
            id: newDocRef.id,
            batchId: batchId,
            fruit: fruit,
            good: good,
            ripe: ripe,
            unripe: unripe,
            rotten: rotten,
            totalQty: total,
            date: latestDate,
            lastUpdated: DateTime.now(),
            supplierId: supplierId,
            supplierName: supplierName,
            location: fruit == 'Pisang' ? 'Warehouse A' : 'Cold Store 1',
            status: InventoryModel.calculateStatus(total),
          );
          batch.set(newDocRef, newInv.toMap());
        }
      }

      await batch.commit();
      debugPrint(
          '[InventoryRepository] Real-time sync complete: synchronized ${groups.length} batches from ${validInspections.length} Firestore inspections.');
    } catch (e) {
      debugPrint('[InventoryRepository] syncFromRealInspections error: $e');
    } finally {
      _isSyncing = false;
    }
  }
}
