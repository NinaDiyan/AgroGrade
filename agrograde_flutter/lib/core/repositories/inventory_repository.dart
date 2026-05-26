import 'package:cloud_firestore/cloud_firestore.dart';
import '../../shared/models/inventory_model.dart';

/// Repository for inventory CRUD operations.
class InventoryRepository {
  final bool _isFirebaseAvailable;

  InventoryRepository({required bool isFirebaseAvailable})
      : _isFirebaseAvailable = isFirebaseAvailable;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('inventory');

  // ── Streams ─────────────────────────────────────────────────────────────

  Stream<List<InventoryModel>> watchAll() {
    if (!_isFirebaseAvailable) return Stream.value([]);
    return _collection
        .orderBy('fruit')
        .snapshots()
        .map((s) => s.docs.map(InventoryModel.fromFirestore).toList());
  }

  // ── Write ───────────────────────────────────────────────────────────────

  Future<void> add(InventoryModel item) async {
    if (!_isFirebaseAvailable) return;
    await _collection.add(item.toMap());
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    if (!_isFirebaseAvailable) return;
    await _collection.doc(id).update(data);
  }

  Future<void> delete(String id) async {
    if (!_isFirebaseAvailable) return;
    await _collection.doc(id).delete();
  }
}
