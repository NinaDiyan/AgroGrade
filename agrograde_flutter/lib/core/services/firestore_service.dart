import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../shared/models/inspection_model.dart';
import '../../shared/models/supplier_model.dart';
import '../../shared/models/user_model.dart';

class FirestoreService {
  // ── Firebase active check ──────────────────────────────────────────────────
  static bool get isFirebaseAvailable {
    try {
      Firebase.app();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Mock dataset for Sandbox Mode ──────────────────────────────────────────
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

  static final List<SupplierModel> _mockSuppliers = [
    const SupplierModel(
      id: 'sup_1',
      name: 'OrchardPro Farms',
      contactEmail: 'contact@orchardpro.com',
      location: 'Selangor, MY',
      isActive: true,
      goodRate: 0.95,
      totalInspections: 12,
    ),
    const SupplierModel(
      id: 'sup_2',
      name: 'Valley Fresh Produce',
      contactEmail: 'sales@valleyfresh.com',
      location: 'Pahang, MY',
      isActive: true,
      goodRate: 0.88,
      totalInspections: 8,
    ),
    const SupplierModel(
      id: 'sup_3',
      name: 'Golden Harvest Co.',
      contactEmail: 'info@goldenharvest.com',
      location: 'Johor, MY',
      isActive: true,
      goodRate: 0.79,
      totalInspections: 5,
    ),
  ];

  static final List<UserModel> _mockUsers = [
    UserModel(
      uid: 'mock_admin_uid',
      name: 'Mock Administrator',
      email: 'admin@agrograde.io',
      role: UserRole.admin,
      isActive: true,
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    ),
    UserModel(
      uid: 'mock_staff_uid',
      name: 'Mock Inspector',
      email: 'inspector@agrograde.io',
      role: UserRole.staff,
      isActive: true,
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    ),
    UserModel(
      uid: 'mock_staff_2',
      name: 'Sarah Connor',
      email: 'sarah@agrograde.io',
      role: UserRole.staff,
      isActive: true,
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
    ),
    UserModel(
      uid: 'mock_staff_3',
      name: 'John Doe',
      email: 'john@agrograde.io',
      role: UserRole.staff,
      isActive: false,
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
  ];

  // ── Inspections ───────────────────────────────────────────────────────────

  /// Staff: stream of their own inspections, newest first.
  static Stream<List<InspectionModel>> staffInspectionStream(String staffId) {
    try {
      if (isFirebaseAvailable) {
        return FirebaseFirestore.instance
            .collection('inspections')
            .where('staffId', isEqualTo: staffId)
            .orderBy('timestamp', descending: true)
            .limit(50)
            .snapshots()
            .map((s) => s.docs.map(InspectionModel.fromFirestore).toList());
      }
    } catch (_) {}
    return Stream.value(_mockInspections.where((x) => x.staffId == staffId).toList());
  }

  /// Admin: stream of ALL inspections, newest first.
  static Stream<List<InspectionModel>> allInspectionsStream() {
    try {
      if (isFirebaseAvailable) {
        return FirebaseFirestore.instance
            .collection('inspections')
            .orderBy('timestamp', descending: true)
            .limit(200)
            .snapshots()
            .map((s) => s.docs.map(InspectionModel.fromFirestore).toList());
      }
    } catch (_) {}
    return Stream.value(_mockInspections);
  }

  /// Save a new inspection record.
  static Future<void> addInspection(InspectionModel inspection) async {
    try {
      if (isFirebaseAvailable) {
        await FirebaseFirestore.instance.collection('inspections').add(inspection.toMap());
        return;
      }
    } catch (_) {}
    // Add to local list in Sandbox mode
    _mockInspections.insert(0, inspection);
  }

  // ── Suppliers ─────────────────────────────────────────────────────────────

  static Stream<List<SupplierModel>> suppliersStream() {
    try {
      if (isFirebaseAvailable) {
        return FirebaseFirestore.instance
            .collection('suppliers')
            .orderBy('name')
            .snapshots()
            .map((s) => s.docs.map(SupplierModel.fromFirestore).toList());
      }
    } catch (_) {}
    return Stream.value(_mockSuppliers);
  }

  static Future<void> addSupplier(SupplierModel supplier) async {
    try {
      if (isFirebaseAvailable) {
        await FirebaseFirestore.instance.collection('suppliers').add(supplier.toMap());
        return;
      }
    } catch (_) {}
    _mockSuppliers.add(supplier);
  }

  static Future<void> updateSupplier(String id, Map<String, dynamic> data) async {
    try {
      if (isFirebaseAvailable) {
        await FirebaseFirestore.instance.collection('suppliers').doc(id).update(data);
        return;
      }
    } catch (_) {}
    final index = _mockSuppliers.indexWhere((s) => s.id == id);
    if (index != -1) {
      final existing = _mockSuppliers[index];
      _mockSuppliers[index] = SupplierModel(
        id: existing.id,
        name: data['name'] ?? existing.name,
        contactEmail: data['contactEmail'] ?? existing.contactEmail,
        location: data['location'] ?? existing.location,
        isActive: data['isActive'] ?? existing.isActive,
        goodRate: data['goodRate']?.toDouble() ?? existing.goodRate,
        totalInspections: data['totalInspections'] ?? existing.totalInspections,
      );
    }
  }

  // ── Users ─────────────────────────────────────────────────────────────────

  static Stream<List<UserModel>> staffUsersStream() {
    try {
      if (isFirebaseAvailable) {
        return FirebaseFirestore.instance
            .collection('users')
            .orderBy('name')
            .snapshots()
            .map((s) => s.docs
                .map(UserModel.fromFirestore)
                .where((u) => u.role == UserRole.staff)
                .toList());
      }
    } catch (_) {}
    return Stream.value(_mockUsers.where((u) => u.role == UserRole.staff).toList());
  }

  static Future<UserModel?> getUserById(String uid) async {
    try {
      if (isFirebaseAvailable) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        if (doc.exists) {
          return UserModel.fromFirestore(doc);
        }
      }
    } catch (_) {}
    final list = _mockUsers.where((u) => u.uid == uid);
    return list.isNotEmpty ? list.first : null;
  }

  // ── Aggregates (for admin dashboard KPIs) ─────────────────────────────────

  static Future<Map<String, int>> todayStaffCounts(String staffId) async {
    try {
      if (isFirebaseAvailable) {
        final now = DateTime.now();
        final startOfDay = DateTime(now.year, now.month, now.day);
        final snap = await FirebaseFirestore.instance
            .collection('inspections')
            .where('staffId', isEqualTo: staffId)
            .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
            .get();

        int good = 0, defective = 0;
        for (final doc in snap.docs) {
          final status = doc['status'] as String? ?? '';
          if (status == 'Good') {
            good++;
          } else if (status == 'Defective' || status == 'Rejected') {
            defective++;
          }
        }
        return {'total': snap.docs.length, 'good': good, 'defective': defective};
      }
    } catch (_) {}

    // Sandbox Mock Aggregates
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final todayList = _mockInspections.where((x) =>
        x.staffId == staffId && x.timestamp.isAfter(startOfDay));
    final good = todayList.where((x) => x.status == InspectionStatus.good).length;
    final defective = todayList.where((x) => x.status != InspectionStatus.good).length;
    return {'total': todayList.length, 'good': good, 'defective': defective};
  }
}
