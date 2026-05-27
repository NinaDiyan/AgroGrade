import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../shared/models/user_model.dart';

/// Repository for user profile operations.
class UserRepository {
  final bool _isFirebaseAvailable;

  UserRepository({required bool isFirebaseAvailable})
      : _isFirebaseAvailable = isFirebaseAvailable;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('users');

  // ── Mock dataset (sandbox) ──────────────────────────────────────────────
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

  // ── Reads ───────────────────────────────────────────────────────────────

  Future<UserModel?> getById(String uid) async {
    if (!_isFirebaseAvailable) {
      final list = _mockUsers.where((u) => u.uid == uid);
      return list.isNotEmpty ? list.first : null;
    }
    try {
      final doc = await _collection.doc(uid).get();
      if (doc.exists) return UserModel.fromFirestore(doc);
    } catch (e) {
      debugPrint('[UserRepository] Error fetching user $uid: $e');
    }
    return null;
  }

  /// Admin: stream of all staff users.
  Stream<List<UserModel>> watchStaff() {
    if (!_isFirebaseAvailable) {
      return Stream.value(_mockUsers.where((u) => u.role == UserRole.staff).toList());
    }
    return _collection
        .orderBy('name')
        .snapshots()
        .map((s) => s.docs
            .map(UserModel.fromFirestore)
            .where((u) => u.role == UserRole.staff)
            .toList());
  }

  /// Admin: stream of ALL users (admin + staff).
  Stream<List<UserModel>> watchAll() {
    if (!_isFirebaseAvailable) return Stream.value(_mockUsers);
    return _collection
        .orderBy('name')
        .snapshots()
        .map((s) => s.docs.map(UserModel.fromFirestore).toList());
  }

  /// Admin: delete a user document from Firestore.
  Future<void> delete(String uid) async {
    if (!_isFirebaseAvailable) {
      _mockUsers.removeWhere((u) => u.uid == uid);
      return;
    }
    await _collection.doc(uid).delete();
  }

  /// Admin: update user fields.
  Future<void> update(String uid, Map<String, dynamic> data) async {
    if (!_isFirebaseAvailable) return;
    await _collection.doc(uid).update(data);
  }
}
