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

  // ── Mock dataset (sandbox) ──────────────────────────────────────────────
  static final List<InspectionModel> _mockInspections = [
    InspectionModel(
      id: 'insp_1',
      staffId: 'mock_staff_uid',
      staffName: 'Mock Inspector',
      supplierId: 'sup_1',
      supplierName: 'OrchardPro Farms',
      fruit: 'Apple',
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
      fruit: 'Orange',
      grade: FruitGrade.defective,
      status: InspectionStatus.defective,
      aiConfidence: 0.89,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      imageUrl: '',
    ),
    InspectionModel(
      id: 'insp_3',
      staffId: 'mock_staff_uid',
      staffName: 'Mock Inspector',
      supplierId: 'sup_1',
      supplierName: 'OrchardPro Farms',
      fruit: 'Banana',
      grade: FruitGrade.a,
      status: InspectionStatus.good,
      aiConfidence: 0.92,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      imageUrl: '',
    ),
  ];

  // ── Streams ─────────────────────────────────────────────────────────────

  /// Staff: stream of their own inspections, newest first.
  Stream<List<InspectionModel>> watchByStaff(String staffId, {int limit = 50}) {
    if (!_isFirebaseAvailable) {
      return Stream.value(
        _mockInspections.where((x) => x.staffId == staffId).toList(),
      );
    }
    return _collection
        .where('staffId', isEqualTo: staffId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map(InspectionModel.fromFirestore).toList());
  }

  /// Admin: stream of ALL inspections, newest first.
  Stream<List<InspectionModel>> watchAll({int limit = 200}) {
    if (!_isFirebaseAvailable) return Stream.value(_mockInspections);
    return _collection
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map(InspectionModel.fromFirestore).toList());
  }

  // ── Write ───────────────────────────────────────────────────────────────

  /// Save a new inspection and atomically update related counters.
  Future<String> addInspection(InspectionModel inspection) async {
    if (!_isFirebaseAvailable) {
      _mockInspections.insert(0, inspection);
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

    return docRef.id;
  }

  // ── Aggregates ──────────────────────────────────────────────────────────

  /// Today's inspection counts for a staff member.
  Future<Map<String, int>> todayCounts(String staffId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    if (!_isFirebaseAvailable) {
      final todayList = _mockInspections.where(
        (x) => x.staffId == staffId && x.timestamp.isAfter(startOfDay),
      );
      final good = todayList.where((x) => x.isGood).length;
      return {
        'total': todayList.length,
        'good': good,
        'defective': todayList.length - good,
      };
    }

    final snap = await _collection
        .where('staffId', isEqualTo: staffId)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .get();

    int good = 0, defective = 0;
    for (final doc in snap.docs) {
      final status = doc['status'] as String? ?? '';
      if (status == 'Good') {
        good++;
      } else {
        defective++;
      }
    }
    return {'total': snap.docs.length, 'good': good, 'defective': defective};
  }
}
