import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { admin, staff, unknown }

class UserModel {
  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final String assignedSite;
  final DateTime createdAt;
  final bool isActive;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.assignedSite = '',
    required this.createdAt,
    this.isActive = true,
  });

  static UserRole _roleFromString(String? r) {
    if (r == null) return UserRole.unknown;
    switch (r.trim().toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'staff':
        return UserRole.staff;
      default:
        return UserRole.unknown;
    }
  }

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      role: _roleFromString(d['role']),
      assignedSite: d['assignedSite'] ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: d['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'role': role.name,
        'assignedSite': assignedSite,
        'createdAt': Timestamp.fromDate(createdAt),
        'isActive': isActive,
      };

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return '?';
  }
}
