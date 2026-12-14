import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing inventory stock received from suppliers that is
/// waiting to be inspected (Bahagian 1: Belum Diperiksa).
class IncomingInventoryModel {
  final String id;
  final String batchId;
  final String fruit;
  final String supplierId;
  final String supplierName;
  final int receivedQty;
  final int inspectedQty;
  final DateTime arrivalDate;
  final String location;
  final String status; // 'Menunggu Pemeriksaan', 'Sedang Diperiksa', 'Selesai'
  final String deliveryOrderNo;
  final String notes;
  final DateTime lastUpdated;

  const IncomingInventoryModel({
    required this.id,
    required this.batchId,
    required this.fruit,
    this.supplierId = '',
    this.supplierName = '',
    required this.receivedQty,
    this.inspectedQty = 0,
    required this.arrivalDate,
    this.location = 'Warehouse A',
    this.status = 'Menunggu Pemeriksaan',
    this.deliveryOrderNo = '',
    this.notes = '',
    required this.lastUpdated,
  });

  /// Remaining quantity that has not yet undergone quality inspection
  int get remainingQty => (receivedQty - inspectedQty).clamp(0, receivedQty);

  /// Status calculation based on inspected quantity vs received quantity
  static String calculateStatus(int received, int inspected) {
    if (inspected <= 0) return 'Menunggu Pemeriksaan';
    if (inspected < received) return 'Sedang Diperiksa';
    return 'Selesai';
  }

  factory IncomingInventoryModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    final id = doc.id;

    DateTime parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    final arrivalDate = d['arrivalDate'] != null
        ? parseDate(d['arrivalDate'])
        : (d['createdAt'] != null ? parseDate(d['createdAt']) : DateTime.now());
    final lastUpdated = d['lastUpdated'] != null
        ? parseDate(d['lastUpdated'])
        : arrivalDate;

    final received = (d['receivedQty'] as num?)?.toInt() ??
        (d['qty'] as num?)?.toInt() ??
        0;
    final inspected = (d['inspectedQty'] as num?)?.toInt() ?? 0;
    final status = (d['status'] as String?)?.isNotEmpty == true
        ? d['status'] as String
        : calculateStatus(received, inspected);

    final batchId = (d['batchId'] as String?)?.isNotEmpty == true
        ? d['batchId'] as String
        : 'BATCH-IN-${id.length >= 6 ? id.substring(0, 6).toUpperCase() : id.toUpperCase()}';

    return IncomingInventoryModel(
      id: id,
      batchId: batchId,
      fruit: d['fruit'] ?? 'Pisang',
      supplierId: d['supplierId'] ?? '',
      supplierName: d['supplierName'] ?? '',
      receivedQty: received,
      inspectedQty: inspected,
      arrivalDate: arrivalDate,
      location: d['location'] ?? 'Warehouse A',
      status: status,
      deliveryOrderNo: d['deliveryOrderNo'] ?? '',
      notes: d['notes'] ?? '',
      lastUpdated: lastUpdated,
    );
  }

  factory IncomingInventoryModel.fromMap(Map<String, dynamic> d, {String id = ''}) {
    DateTime parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    final arrivalDate = d['arrivalDate'] != null
        ? parseDate(d['arrivalDate'])
        : DateTime.now();
    final lastUpdated = d['lastUpdated'] != null
        ? parseDate(d['lastUpdated'])
        : arrivalDate;

    final received = (d['receivedQty'] as num?)?.toInt() ??
        (d['qty'] as num?)?.toInt() ??
        0;
    final inspected = (d['inspectedQty'] as num?)?.toInt() ?? 0;

    return IncomingInventoryModel(
      id: id.isNotEmpty ? id : (d['id'] ?? ''),
      batchId: d['batchId'] ?? '',
      fruit: d['fruit'] ?? 'Pisang',
      supplierId: d['supplierId'] ?? '',
      supplierName: d['supplierName'] ?? '',
      receivedQty: received,
      inspectedQty: inspected,
      arrivalDate: arrivalDate,
      location: d['location'] ?? 'Warehouse A',
      status: d['status'] ?? calculateStatus(received, inspected),
      deliveryOrderNo: d['deliveryOrderNo'] ?? '',
      notes: d['notes'] ?? '',
      lastUpdated: lastUpdated,
    );
  }

  Map<String, dynamic> toMap() => {
        'batchId': batchId,
        'fruit': fruit,
        'supplierId': supplierId,
        'supplierName': supplierName,
        'receivedQty': receivedQty,
        'inspectedQty': inspectedQty,
        'arrivalDate': Timestamp.fromDate(arrivalDate),
        'location': location,
        'status': status,
        'deliveryOrderNo': deliveryOrderNo,
        'notes': notes,
        'lastUpdated': Timestamp.fromDate(lastUpdated),
      };

  IncomingInventoryModel copyWith({
    String? id,
    String? batchId,
    String? fruit,
    String? supplierId,
    String? supplierName,
    int? receivedQty,
    int? inspectedQty,
    DateTime? arrivalDate,
    String? location,
    String? status,
    String? deliveryOrderNo,
    String? notes,
    DateTime? lastUpdated,
  }) {
    final r = receivedQty ?? this.receivedQty;
    final i = inspectedQty ?? this.inspectedQty;
    return IncomingInventoryModel(
      id: id ?? this.id,
      batchId: batchId ?? this.batchId,
      fruit: fruit ?? this.fruit,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      receivedQty: r,
      inspectedQty: i,
      arrivalDate: arrivalDate ?? this.arrivalDate,
      location: location ?? this.location,
      status: status ?? calculateStatus(r, i),
      deliveryOrderNo: deliveryOrderNo ?? this.deliveryOrderNo,
      notes: notes ?? this.notes,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
