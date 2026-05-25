import 'package:cloud_firestore/cloud_firestore.dart';

class SupplierModel {
  final String id;
  final String name;
  final String contactEmail;
  final String location;
  final bool isActive;
  final double goodRate;
  final int totalInspections;

  const SupplierModel({
    required this.id,
    required this.name,
    required this.contactEmail,
    required this.location,
    required this.isActive,
    required this.goodRate,
    required this.totalInspections,
  });

  factory SupplierModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SupplierModel(
      id: doc.id,
      name: d['name'] ?? '',
      contactEmail: d['contactEmail'] ?? '',
      location: d['location'] ?? '',
      isActive: d['isActive'] ?? true,
      goodRate: (d['goodRate'] ?? 0.0).toDouble(),
      totalInspections: (d['totalInspections'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'contactEmail': contactEmail,
        'location': location,
        'isActive': isActive,
        'goodRate': goodRate,
        'totalInspections': totalInspections,
      };
}
