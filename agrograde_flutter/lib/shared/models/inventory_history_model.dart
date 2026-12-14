import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryHistoryModel {
  final String id;
  final String inventoryId;
  final String batchId;
  final String fruit;
  final String action; // 'ADD', 'UPDATE', 'DELETE', 'SCAN_DETECTION'
  final int previousQty;
  final int newQty;
  final String changeDetails;
  final DateTime timestamp;
  final String performedBy;

  const InventoryHistoryModel({
    required this.id,
    required this.inventoryId,
    required this.batchId,
    required this.fruit,
    required this.action,
    required this.previousQty,
    required this.newQty,
    required this.changeDetails,
    required this.timestamp,
    this.performedBy = 'System',
  });

  int get quantityDelta => newQty - previousQty;

  factory InventoryHistoryModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    final id = doc.id;

    DateTime parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    return InventoryHistoryModel(
      id: id,
      inventoryId: d['inventoryId'] ?? '',
      batchId: d['batchId'] ?? '',
      fruit: d['fruit'] ?? '',
      action: d['action'] ?? 'UPDATE',
      previousQty: (d['previousQty'] ?? 0) as int,
      newQty: (d['newQty'] ?? 0) as int,
      changeDetails: d['changeDetails'] ?? '',
      timestamp: parseDate(d['timestamp']),
      performedBy: d['performedBy'] ?? 'System',
    );
  }

  factory InventoryHistoryModel.fromMap(Map<String, dynamic> d, {String id = ''}) {
    DateTime parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    return InventoryHistoryModel(
      id: id.isNotEmpty ? id : (d['id'] ?? ''),
      inventoryId: d['inventoryId'] ?? '',
      batchId: d['batchId'] ?? '',
      fruit: d['fruit'] ?? '',
      action: d['action'] ?? 'UPDATE',
      previousQty: (d['previousQty'] ?? 0) as int,
      newQty: (d['newQty'] ?? 0) as int,
      changeDetails: d['changeDetails'] ?? '',
      timestamp: parseDate(d['timestamp']),
      performedBy: d['performedBy'] ?? 'System',
    );
  }

  Map<String, dynamic> toMap() => {
        'inventoryId': inventoryId,
        'batchId': batchId,
        'fruit': fruit,
        'action': action,
        'previousQty': previousQty,
        'newQty': newQty,
        'changeDetails': changeDetails,
        'timestamp': Timestamp.fromDate(timestamp),
        'performedBy': performedBy,
      };
}
