import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../shared/models/inspection_model.dart';

/// Repository for inspection CRUD operations.
/// Handles Firebase/sandbox switching and atomic counter updates.
class InspectionRepository {
  final bool _isFirebaseAvailable;

  InspectionRepository({required bool isFirebaseAvailable})
      : _isFirebaseAvailable = isFirebaseAvailable;

  // ── Convenience ─────────────────────────────────────────────────────────
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('inspections');

  // ── Mock dataset & real-time broadcast controller (sandbox) ─────────────
  static final StreamController<List<InspectionModel>> _mockStreamController =
      StreamController<List<InspectionModel>>.broadcast();

  static final List<InspectionModel> _mockInspections = [
    InspectionModel(
      id: 'insp_1',
      staffId: 'mock_staff_uid',
      staffName: 'Mock Inspector',
      supplierId: 'sup_1',
      supplierName: 'OrchardPro Farms',
      fruit: 'Pisang',
      grade: FruitGrade.aPlus,
      status: InspectionStatus.good,
      aiConfidence: 0.97,
      timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
      imageUrl: '',
    ),
    InspectionModel(
      id: 'insp_2',
      staffId: 'mock_staff_uid',
      staffName: 'Mock Inspector',
      supplierId: 'sup_2',
      supplierName: 'Valley Fresh Produce',
      fruit: 'Oren',
      grade: FruitGrade.defective,
      status: InspectionStatus.rotten,
      aiConfidence: 0.89,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      imageUrl: '',
    ),
    InspectionModel(
      id: 'insp_4',
      staffId: 'mock_staff_uid',
      staffName: 'Mock Inspector',
      supplierId: 'sup_1',
      supplierName: 'OrchardPro Farms',
      fruit: 'Pisang',
      grade: FruitGrade.a,
      status: InspectionStatus.ripe,
      aiConfidence: 0.94,
      timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
      imageUrl: '',
    ),
    InspectionModel(
      id: 'insp_5',
      staffId: 'mock_staff_uid',
      staffName: 'Mock Inspector',
      supplierId: 'sup_2',
      supplierName: 'Valley Fresh Produce',
      fruit: 'Oren',
      grade: FruitGrade.b,
      status: InspectionStatus.unripe,
      aiConfidence: 0.91,
      timestamp: DateTime.now().subtract(const Duration(minutes: 45)),
      imageUrl: '',
    ),
    InspectionModel(
      id: 'insp_3',
      staffId: 'mock_staff_uid',
      staffName: 'Mock Inspector',
      supplierId: 'sup_1',
      supplierName: 'OrchardPro Farms',
      fruit: 'Pisang',
      grade: FruitGrade.a,
      status: InspectionStatus.good,
      aiConfidence: 0.92,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      imageUrl: '',
    ),
  ];

  /// Strictly allowed fruits: only Pisang and Oren (and standard aliases)
  static bool isAllowedFruit(String fruit) {
    final f = fruit.trim().toLowerCase();
    return f == 'pisang' || f == 'oren' || f == 'banana' || f == 'orange';
  }

  static String normalizeFruit(String fruit) {
    final f = fruit.trim().toLowerCase();
    if (f == 'banana' || f == 'pisang') return 'Pisang';
    if (f == 'orange' || f == 'oren') return 'Oren';
    return fruit.trim();
  }

  // ── Streams ─────────────────────────────────────────────────────────────

  /// Staff: stream of their own inspections, newest first (only Pisang & Oren).
  Stream<List<InspectionModel>> watchByStaff(String staffId, {int limit = 500}) async* {
    if (!_isFirebaseAvailable) {
      yield _mockInspections.where((x) => x.staffId == staffId && isAllowedFruit(x.fruit)).toList();
      yield* _mockStreamController.stream.map(
        (list) => list.where((x) => x.staffId == staffId && isAllowedFruit(x.fruit)).toList(),
      );
      return;
    }
    yield* _collection
        .where('staffId', isEqualTo: staffId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs
            .map(InspectionModel.fromFirestore)
            .where((m) => isAllowedFruit(m.fruit))
            .toList());
  }

  /// Admin: stream of ALL inspections, newest first (only Pisang & Oren).
  Stream<List<InspectionModel>> watchAll({int limit = 200}) async* {
    if (!_isFirebaseAvailable) {
      yield _mockInspections.where((x) => isAllowedFruit(x.fruit)).toList();
      yield* _mockStreamController.stream.map(
        (list) => list.where((x) => isAllowedFruit(x.fruit)).toList(),
      );
      return;
    }
    yield* _collection
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs
            .map(InspectionModel.fromFirestore)
            .where((m) => isAllowedFruit(m.fruit))
            .toList());
  }

  // ── Write ───────────────────────────────────────────────────────────────

  /// Save a new inspection and atomically update related counters.
  Future<String> addInspection(InspectionModel inspection) async {
    if (!_isFirebaseAvailable) {
      _mockInspections.insert(0, inspection);
      _mockStreamController.add(List.unmodifiable(_mockInspections));
      return inspection.id;
    }

    final docRef = await _collection.add(inspection.toMap());

    // Atomic counter updates on related documents
    try {
      final batch = _db.batch();
      batch.update(
        _db.collection('users').doc(inspection.staffId),
        {'totalInspections': FieldValue.increment(1)},
      );
      if (inspection.supplierId.isNotEmpty) {
        batch.update(
          _db.collection('suppliers').doc(inspection.supplierId),
          {
            'totalInspections': FieldValue.increment(1),
            'lastInspectionAt': FieldValue.serverTimestamp(),
          },
        );
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[InspectionRepository] Counter update failed (non-critical): $e');
    }

    await _updateSupplierGoodRate(
      inspection.supplierId,
      inspection.supplierName,
    );

    return docRef.id;
  }

  /// Delete a batch of inspections and atomically decrement counters.
  Future<void> deleteInspections(List<InspectionModel> inspections) async {
    if (!_isFirebaseAvailable) {
      final ids = inspections.map((x) => x.id).toSet();
      _mockInspections.removeWhere((x) => ids.contains(x.id));
      _mockStreamController.add(List.unmodifiable(_mockInspections));
      return;
    }

    for (final inspection in inspections) {
      // 1. Delete the inspection document itself (critical write)
      await _collection.doc(inspection.id).delete();

      // 2. Decrement user counter (non-critical, try-catch + exist check)
      try {
        final userRef = _db.collection('users').doc(inspection.staffId);
        final doc = await userRef.get();
        if (doc.exists) {
          await userRef.update({'totalInspections': FieldValue.increment(-1)});
        }
      } catch (e) {
        debugPrint('[InspectionRepository] User counter decrement failed (non-critical): $e');
      }

      // 3. Decrement supplier counter (non-critical, try-catch + exist check)
      if (inspection.supplierId.isNotEmpty) {
        try {
          final supplierRef = _db.collection('suppliers').doc(inspection.supplierId);
          final doc = await supplierRef.get();
          if (doc.exists) {
            await supplierRef.update({'totalInspections': FieldValue.increment(-1)});
          }
        } catch (e) {
          debugPrint('[InspectionRepository] Supplier counter decrement failed (non-critical): $e');
        }
        await _updateSupplierGoodRate(
          inspection.supplierId,
          inspection.supplierName,
        );
      }
    }
  }

  Future<void> _updateSupplierGoodRate(
    String supplierId,
    String supplierName,
  ) async {
    if (!_isFirebaseAvailable || supplierId.isEmpty) return;
    try {
      QuerySnapshot<Map<String, dynamic>> snap = await _collection
          .where('supplierId', isEqualTo: supplierId)
          .get();

      if (snap.docs.isEmpty && supplierName.trim().isNotEmpty) {
        snap = await _collection
            .where('supplierName', isEqualTo: supplierName.trim())
            .get();
      }

      int total = 0;
      int good = 0;
      for (final doc in snap.docs) {
        final data = doc.data();
        final fruit = data['fruit'] as String? ?? '';
        if (!isAllowedFruit(fruit)) continue;
        total++;
        final status = InspectionModel.statusFromString(
          data['status'] as String?,
        );
        if (status != InspectionStatus.rotten) {
          good++;
        }
      }

      final double rate = total > 0
          ? double.parse(((good / total) * 100.0).toStringAsFixed(1))
          : 0.0;

      final supplierRef = _db.collection('suppliers').doc(supplierId);
      final supDoc = await supplierRef.get();
      if (supDoc.exists) {
        await supplierRef.update({'goodRate': rate});
      }
    } catch (e) {
      debugPrint('[InspectionRepository] Supplier goodRate sync failed (non-critical): $e');
    }
  }

  // ── Aggregates ──────────────────────────────────────────────────────────

  /// Stream today's inspection counts (Ripe, Unripe, Good, Rotten, Total) in real-time.
  Stream<Map<String, int>> watchTodayCounts([String? staffId]) async* {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    if (!_isFirebaseAvailable) {
      Map<String, int> compute(List<InspectionModel> list) {
        final todayList = list.where(
          (x) =>
              (staffId == null || staffId.isEmpty || x.staffId == staffId) &&
              !x.timestamp.isBefore(startOfDay),
        );
        int ripe = 0;
        int unripe = 0;
        int good = 0;
        int rotten = 0;
        for (final item in todayList) {
          switch (item.status) {
            case InspectionStatus.ripe:
              ripe++;
              break;
            case InspectionStatus.unripe:
              unripe++;
              break;
            case InspectionStatus.good:
              good++;
              break;
            case InspectionStatus.rotten:
              rotten++;
              break;
          }
        }
        return {
          'total': todayList.length,
          'ripe': ripe,
          'unripe': unripe,
          'good': good,
          'rotten': rotten,
          'defective': rotten + unripe,
        };
      }

      yield compute(_mockInspections);
      yield* _mockStreamController.stream.map(compute);
      return;
    }

    Query<Map<String, dynamic>> query = _collection
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay));
    if (staffId != null && staffId.isNotEmpty) {
      query = query.where('staffId', isEqualTo: staffId);
    }

    yield* query
        .snapshots()
        .map((snap) {
          int ripe = 0;
          int unripe = 0;
          int good = 0;
          int rotten = 0;

          int total = 0;
          for (final doc in snap.docs) {
            final data = doc.data();
            final fruit = data['fruit'] as String? ?? '';
            if (!isAllowedFruit(fruit)) continue;
            total++;
            final statusStr = data['status'] as String? ?? '';
            final status = InspectionModel.statusFromString(statusStr);
            switch (status) {
              case InspectionStatus.ripe:
                ripe++;
                break;
              case InspectionStatus.unripe:
                unripe++;
                break;
              case InspectionStatus.good:
                good++;
                break;
              case InspectionStatus.rotten:
                rotten++;
                break;
            }
          }

          return {
            'total': total,
            'ripe': ripe,
            'unripe': unripe,
            'good': good,
            'rotten': rotten,
            'defective': rotten + unripe,
          };
        })
        .handleError((e) {
          debugPrint('[InspectionRepository] watchTodayCounts stream error: $e');
          return {
            'total': 0,
            'ripe': 0,
            'unripe': 0,
            'good': 0,
            'rotten': 0,
            'defective': 0,
          };
        });
  }

  /// Today's inspection counts for a staff member (Ripe, Unripe, Good, Rotten, Total).
  Future<Map<String, int>> todayCounts([String? staffId]) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    if (!_isFirebaseAvailable) {
      final todayList = _mockInspections.where(
        (x) =>
            (staffId == null || staffId.isEmpty || x.staffId == staffId) &&
            !x.timestamp.isBefore(startOfDay) &&
            isAllowedFruit(x.fruit),
      );
      int ripe = 0;
      int unripe = 0;
      int good = 0;
      int rotten = 0;
      for (final item in todayList) {
        switch (item.status) {
          case InspectionStatus.ripe:
            ripe++;
            break;
          case InspectionStatus.unripe:
            unripe++;
            break;
          case InspectionStatus.good:
            good++;
            break;
          case InspectionStatus.rotten:
            rotten++;
            break;
        }
      }
      return {
        'total': todayList.length,
        'ripe': ripe,
        'unripe': unripe,
        'good': good,
        'rotten': rotten,
        'defective': rotten + unripe,
      };
    }

    try {
      Query<Map<String, dynamic>> query = _collection
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay));
      if (staffId != null && staffId.isNotEmpty) {
        query = query.where('staffId', isEqualTo: staffId);
      }
      final snap = await query.get();

      int ripe = 0;
      int unripe = 0;
      int good = 0;
      int rotten = 0;
      int total = 0;

      for (final doc in snap.docs) {
        final data = doc.data();
        final fruit = data['fruit'] as String? ?? '';
        if (!isAllowedFruit(fruit)) continue;
        total++;
        final statusStr = data['status'] as String? ?? '';
        final status = InspectionModel.statusFromString(statusStr);
        switch (status) {
          case InspectionStatus.ripe:
            ripe++;
            break;
          case InspectionStatus.unripe:
            unripe++;
            break;
          case InspectionStatus.good:
            good++;
            break;
          case InspectionStatus.rotten:
            rotten++;
            break;
        }
      }
      return {
        'total': total,
        'ripe': ripe,
        'unripe': unripe,
        'good': good,
        'rotten': rotten,
        'defective': rotten + unripe,
      };
    } catch (e) {
      debugPrint('[InspectionRepository] todayCounts error: $e');
      return {
        'total': 0,
        'ripe': 0,
        'unripe': 0,
        'good': 0,
        'rotten': 0,
        'defective': 0,
      };
    }
  }

  /// Permanently purge legacy fruits (Mango, Papaya, Banana, Orange) from Firestore
  Future<int> purgeLegacyFruits() async {
    if (!_isFirebaseAvailable) return 0;
    try {
      final snap = await _collection.get();
      int count = 0;
      final batch = _db.batch();
      for (final doc in snap.docs) {
        final fruit = doc.data()['fruit'] as String? ?? '';
        if (!isAllowedFruit(fruit)) {
          batch.delete(doc.reference);
          count++;
        }
      }
      if (count > 0) {
        await batch.commit();
        debugPrint('[InspectionRepository] Successfully deleted $count legacy records from Firestore.');
      }
      return count;
    } catch (e) {
      debugPrint('[InspectionRepository] purgeLegacyFruits error: $e');
      return 0;
    }
  }
}
