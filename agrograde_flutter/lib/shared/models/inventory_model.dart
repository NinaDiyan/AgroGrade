import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryModel {
  final String id;
  final String batchId;
  final String fruit;
  final int good;
  final int ripe;
  final int unripe;
  final int rotten;
  final int totalQty;
  final DateTime date;
  final DateTime lastUpdated;
  final String supplierId;
  final String supplierName;
  final String location;
  final String status;

  InventoryModel({
    required this.id,
    required this.fruit,
    required this.location,
    int? qty,
    int? totalQty,
    this.batchId = '',
    this.good = 0,
    this.ripe = 0,
    this.unripe = 0,
    this.rotten = 0,
    DateTime? date,
    DateTime? lastUpdated,
    this.supplierId = '',
    this.supplierName = '',
    String? status,
  })  : totalQty = totalQty ??
            ((good + ripe + unripe + rotten) > 0
                ? (good + ripe + unripe + rotten)
                : (qty ?? 0)),
        date = date ?? DateTime.now(),
        lastUpdated = lastUpdated ?? DateTime.now(),
        status = status ??
            calculateStatus(totalQty ??
                ((good + ripe + unripe + rotten) > 0
                    ? (good + ripe + unripe + rotten)
                    : (qty ?? 0)));

  /// Getter for legacy code referencing item.qty
  int get qty => totalQty;

  /// Calculate stock status based on total quantity and threshold
  static String calculateStatus(int total, [int lowThreshold = 20]) {
    if (total <= 0) return 'Out of Stock';
    if (total <= lowThreshold) return 'Low Stock';
    return 'Available';
  }

  /// Status is auto-determined based on qty vs thresholds:
  /// - Out of Stock: qty <= 0
  /// - Critical / Low: qty <= lowThreshold
  /// - Available: qty > lowThreshold
  String getStatus(int lowThreshold, int criticalThreshold) {
    if (totalQty <= 0) return 'Out of Stock';
    if (totalQty <= criticalThreshold) return 'Critical';
    if (totalQty <= lowThreshold) return 'Low Stock';
    return 'Available';
  }

  factory InventoryModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    final id = doc.id;
    final good = (d['good'] as num?)?.toInt() ?? 0;
    final ripe = (d['ripe'] as num?)?.toInt() ?? 0;
    final unripe = (d['unripe'] as num?)?.toInt() ?? 0;
    final rotten = (d['rotten'] as num?)?.toInt() ?? 0;
    final legacyQty = (d['qty'] as num?)?.toInt() ?? 0;
    final sumQty = good + ripe + unripe + rotten;
    final totalQty = (d['totalQty'] as num?)?.toInt() ??
        (sumQty > 0 ? sumQty : legacyQty);

    DateTime parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    final date = d['date'] != null
        ? parseDate(d['date'])
        : (d['createdAt'] != null ? parseDate(d['createdAt']) : DateTime.now());
    final lastUpdated = d['lastUpdated'] != null
        ? parseDate(d['lastUpdated'])
        : date;

    final batchId = (d['batchId'] as String?)?.isNotEmpty == true
        ? d['batchId'] as String
        : 'BATCH-${id.length >= 6 ? id.substring(0, 6).toUpperCase() : id.toUpperCase()}';

    final status = (d['status'] as String?)?.isNotEmpty == true
        ? d['status'] as String
        : calculateStatus(totalQty);

    return InventoryModel(
      id: id,
      batchId: batchId,
      fruit: d['fruit'] ?? '',
      good: sumQty > 0 ? good : (good == 0 && legacyQty > 0 ? legacyQty : 0),
      ripe: ripe,
      unripe: unripe,
      rotten: rotten,
      totalQty: totalQty,
      date: date,
      lastUpdated: lastUpdated,
      supplierId: d['supplierId'] ?? '',
      supplierName: d['supplierName'] ?? '',
      location: d['location'] ?? 'Warehouse A',
      status: status,
    );
  }

  factory InventoryModel.fromMap(Map<String, dynamic> d, {String id = ''}) {
    final good = (d['good'] ?? 0) as int;
    final ripe = (d['ripe'] ?? 0) as int;
    final unripe = (d['unripe'] ?? 0) as int;
    final rotten = (d['rotten'] ?? 0) as int;
    final legacyQty = (d['qty'] ?? 0) as int;
    final sumQty = good + ripe + unripe + rotten;
    final totalQty = (d['totalQty'] ?? (sumQty > 0 ? sumQty : legacyQty)) as int;

    DateTime parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    final date = d['date'] != null ? parseDate(d['date']) : DateTime.now();
    final lastUpdated = d['lastUpdated'] != null ? parseDate(d['lastUpdated']) : date;

    return InventoryModel(
      id: id.isNotEmpty ? id : (d['id'] ?? ''),
      batchId: d['batchId'] ?? '',
      fruit: d['fruit'] ?? '',
      good: sumQty > 0 ? good : (good == 0 && legacyQty > 0 ? legacyQty : 0),
      ripe: ripe,
      unripe: unripe,
      rotten: rotten,
      totalQty: totalQty,
      date: date,
      lastUpdated: lastUpdated,
      supplierId: d['supplierId'] ?? '',
      supplierName: d['supplierName'] ?? '',
      location: d['location'] ?? 'Warehouse A',
      status: d['status'] ?? calculateStatus(totalQty),
    );
  }

  Map<String, dynamic> toMap() => {
        'batchId': batchId,
        'fruit': fruit,
        'good': good,
        'ripe': ripe,
        'unripe': unripe,
        'rotten': rotten,
        'totalQty': totalQty,
        'qty': totalQty,
        'date': Timestamp.fromDate(date),
        'lastUpdated': Timestamp.fromDate(lastUpdated),
        'supplierId': supplierId,
        'supplierName': supplierName,
        'location': location,
        'status': status,
      };

  InventoryModel copyWith({
    String? id,
    String? batchId,
    String? fruit,
    int? good,
    int? ripe,
    int? unripe,
    int? rotten,
    int? totalQty,
    DateTime? date,
    DateTime? lastUpdated,
    String? supplierId,
    String? supplierName,
    String? location,
    String? status,
  }) {
    final g = good ?? this.good;
    final r = ripe ?? this.ripe;
    final u = unripe ?? this.unripe;
    final rot = rotten ?? this.rotten;
    final calculatedTotal = g + r + u + rot;
    return InventoryModel(
      id: id ?? this.id,
      batchId: batchId ?? this.batchId,
      fruit: fruit ?? this.fruit,
      good: g,
      ripe: r,
      unripe: u,
      rotten: rot,
      totalQty: totalQty ?? calculatedTotal,
      date: date ?? this.date,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      location: location ?? this.location,
      status: status ?? this.status,
    );
  }
}
