import 'package:cloud_firestore/cloud_firestore.dart';

class QuotationItem {
  final String fruit;
  final String grade;
  final double quantity;
  final String unit;
  final double unitPrice;

  const QuotationItem({
    required this.fruit,
    required this.grade,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
  });

  double get total => quantity * unitPrice;

  Map<String, dynamic> toMap() => {
        'fruit': fruit,
        'grade': grade,
        'quantity': quantity,
        'unit': unit,
        'unitPrice': unitPrice,
      };

  factory QuotationItem.fromMap(Map<String, dynamic> map) {
    return QuotationItem(
      fruit: map['fruit'] ?? '',
      grade: map['grade'] ?? 'Gred A (Premium)',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit'] ?? 'kg',
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0.0,
    );
  }

  QuotationItem copyWith({
    String? fruit,
    String? grade,
    double? quantity,
    String? unit,
    double? unitPrice,
  }) {
    return QuotationItem(
      fruit: fruit ?? this.fruit,
      grade: grade ?? this.grade,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}

class QuotationModel {
  final String id;
  final String quotationNumber;
  final DateTime date;
  final DateTime validUntil;
  final String supplierId;
  final String supplierName;
  final String supplierEmail;
  final String supplierLocation;
  final List<QuotationItem> items;
  final double taxRate; // e.g. 0.0 for 0%, 0.06 for 6%
  final double deliveryFee;
  final String paymentTerms;
  final String deliveryLocation;
  final String notes;
  final String preparedBy;
  final String status; // 'Draft', 'Issued', 'Accepted'

  const QuotationModel({
    required this.id,
    required this.quotationNumber,
    required this.date,
    required this.validUntil,
    required this.supplierId,
    required this.supplierName,
    required this.supplierEmail,
    required this.supplierLocation,
    required this.items,
    this.taxRate = 0.0,
    this.deliveryFee = 0.0,
    this.paymentTerms = 'Net 30 Days (Pindahan Bank)',
    this.deliveryLocation = 'Pusat Pengedaran Utama (Warehouse A)',
    this.notes = 'Hasil pertanian tertakluk kepada pengesahan piawaian kualiti AI AgroGrade semasa penerimaan.',
    this.preparedBy = 'Admin AgroGrade',
    this.status = 'Issued',
  });

  double get subtotal => items.fold(0.0, (acc, item) => acc + item.total);
  double get taxAmount => subtotal * taxRate;
  double get grandTotal => subtotal + taxAmount + deliveryFee;

  Map<String, dynamic> toMap() => {
        'quotationNumber': quotationNumber,
        'date': Timestamp.fromDate(date),
        'validUntil': Timestamp.fromDate(validUntil),
        'supplierId': supplierId,
        'supplierName': supplierName,
        'supplierEmail': supplierEmail,
        'supplierLocation': supplierLocation,
        'items': items.map((i) => i.toMap()).toList(),
        'taxRate': taxRate,
        'deliveryFee': deliveryFee,
        'paymentTerms': paymentTerms,
        'deliveryLocation': deliveryLocation,
        'notes': notes,
        'preparedBy': preparedBy,
        'status': status,
      };

  factory QuotationModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return QuotationModel(
      id: doc.id,
      quotationNumber: d['quotationNumber'] ?? '',
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      validUntil: (d['validUntil'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 14)),
      supplierId: d['supplierId'] ?? '',
      supplierName: d['supplierName'] ?? '',
      supplierEmail: d['supplierEmail'] ?? '',
      supplierLocation: d['supplierLocation'] ?? '',
      items: ((d['items'] as List<dynamic>?) ?? [])
          .map((item) => QuotationItem.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
      taxRate: (d['taxRate'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (d['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      paymentTerms: d['paymentTerms'] ?? 'Net 30 Days (Pindahan Bank)',
      deliveryLocation: d['deliveryLocation'] ?? 'Warehouse A',
      notes: d['notes'] ?? '',
      preparedBy: d['preparedBy'] ?? 'Admin AgroGrade',
      status: d['status'] ?? 'Issued',
    );
  }

  QuotationModel copyWith({
    String? id,
    String? quotationNumber,
    DateTime? date,
    DateTime? validUntil,
    String? supplierId,
    String? supplierName,
    String? supplierEmail,
    String? supplierLocation,
    List<QuotationItem>? items,
    double? taxRate,
    double? deliveryFee,
    String? paymentTerms,
    String? deliveryLocation,
    String? notes,
    String? preparedBy,
    String? status,
  }) {
    return QuotationModel(
      id: id ?? this.id,
      quotationNumber: quotationNumber ?? this.quotationNumber,
      date: date ?? this.date,
      validUntil: validUntil ?? this.validUntil,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      supplierEmail: supplierEmail ?? this.supplierEmail,
      supplierLocation: supplierLocation ?? this.supplierLocation,
      items: items ?? this.items,
      taxRate: taxRate ?? this.taxRate,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      paymentTerms: paymentTerms ?? this.paymentTerms,
      deliveryLocation: deliveryLocation ?? this.deliveryLocation,
      notes: notes ?? this.notes,
      preparedBy: preparedBy ?? this.preparedBy,
      status: status ?? this.status,
    );
  }
}
