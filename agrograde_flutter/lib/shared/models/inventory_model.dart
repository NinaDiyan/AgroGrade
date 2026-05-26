import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryModel {
  final String id;
  final String fruit;
  final String location;
  final int qty;
  final int lowThreshold;
  final int criticalThreshold;

  const InventoryModel({
    required this.id,
    required this.fruit,
    required this.location,
    required this.qty,
    this.lowThreshold = 300,
    this.criticalThreshold = 100,
  });

  /// Status is auto-determined based on qty vs thresholds:
  /// - Critical: qty <= criticalThreshold
  /// - Low: qty <= lowThreshold
  /// - Normal: qty > lowThreshold
  String get status {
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
      lowThreshold: (d['lowThreshold'] ?? 300) as int,
      criticalThreshold: (d['criticalThreshold'] ?? 100) as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'fruit': fruit,
        'location': location,
        'qty': qty,
        'lowThreshold': lowThreshold,
        'criticalThreshold': criticalThreshold,
      };
}
