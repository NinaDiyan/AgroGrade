import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryModel {
  final String id;
  final String fruit;
  final String location;
  final int qty;

  const InventoryModel({
    required this.id,
    required this.fruit,
    required this.location,
    required this.qty,
  });

  /// Status is auto-determined based on qty vs thresholds:
  /// - Critical: qty <= criticalThreshold
  /// - Low: qty <= lowThreshold
  /// - Normal: qty > lowThreshold
  String getStatus(int lowThreshold, int criticalThreshold) {
    if (qty <= criticalThreshold) return 'Critical';
    if (qty <= lowThreshold) return 'Low';
    return 'Normal';
  }

  factory InventoryModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return InventoryModel(
      id: doc.id,
      fruit: d['fruit'] ?? '',
      location: d['location'] ?? '',
      qty: (d['qty'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'fruit': fruit,
        'location': location,
        'qty': qty,
      };
}
