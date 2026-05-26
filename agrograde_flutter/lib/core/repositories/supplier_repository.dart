import 'package:cloud_firestore/cloud_firestore.dart';
import '../../shared/models/supplier_model.dart';

/// Repository for supplier CRUD operations.
class SupplierRepository {
  final bool _isFirebaseAvailable;

  SupplierRepository({required bool isFirebaseAvailable})
      : _isFirebaseAvailable = isFirebaseAvailable;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('suppliers');

  // ── Mock dataset (sandbox) ──────────────────────────────────────────────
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

  // ── Streams ─────────────────────────────────────────────────────────────

  Stream<List<SupplierModel>> watchAll() {
    if (!_isFirebaseAvailable) return Stream.value(_mockSuppliers);
    return _collection
        .orderBy('name')
        .snapshots()
        .map((s) => s.docs.map(SupplierModel.fromFirestore).toList());
  }

  // ── Write ───────────────────────────────────────────────────────────────

  Future<String> add(SupplierModel supplier) async {
    if (!_isFirebaseAvailable) {
      final mockId = 'sup_${DateTime.now().millisecondsSinceEpoch}';
      _mockSuppliers.add(SupplierModel(
        id: mockId,
        name: supplier.name,
        contactEmail: supplier.contactEmail,
        location: supplier.location,
        isActive: supplier.isActive,
        goodRate: supplier.goodRate,
        totalInspections: supplier.totalInspections,
      ));
      return mockId;
    }
    final docRef = await _collection.add(supplier.toMap());
    return docRef.id;
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    if (!_isFirebaseAvailable) {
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
      return;
    }
    await _collection.doc(id).update(data);
  }

  Future<void> delete(String id) async {
    if (!_isFirebaseAvailable) {
      _mockSuppliers.removeWhere((s) => s.id == id);
      return;
    }
    await _collection.doc(id).delete();
  }
}
