import 'package:cloud_firestore/cloud_firestore.dart';
import '../../shared/models/quotation_model.dart';

class QuotationRepository {
  final bool _isFirebaseAvailable;

  QuotationRepository({required bool isFirebaseAvailable})
      : _isFirebaseAvailable = isFirebaseAvailable;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('quotations');

  // Pre-seeded standard quotations for sandbox
  static final List<QuotationModel> _mockQuotations = [
    QuotationModel(
      id: 'quote_1',
      quotationNumber: 'QT-202611-0101',
      date: DateTime.now().subtract(const Duration(days: 2)),
      validUntil: DateTime.now().add(const Duration(days: 12)),
      supplierId: 'sup_1',
      supplierName: 'OrchardPro Farms',
      supplierEmail: 'contact@orchardpro.com',
      supplierLocation: 'Selangor, MY',
      items: const [
        QuotationItem(
          fruit: 'Pisang Cavendish',
          grade: 'Gred A (Export Premium)',
          quantity: 1200,
          unit: 'kg',
          unitPrice: 3.80,
        ),
        QuotationItem(
          fruit: 'Oren Valencia',
          grade: 'Gred A (Pasar Segar)',
          quantity: 800,
          unit: 'kg',
          unitPrice: 5.50,
        ),
      ],
      taxRate: 0.0,
      deliveryFee: 150.0,
      paymentTerms: 'Net 30 Days (Pindahan Bank)',
      deliveryLocation: 'Warehouse A - CDC Serdang',
      notes: 'Hasil pertanian segar tertakluk kepada toleransi defek <5% melalui imbasan AI AgroGrade.',
      preparedBy: 'Admin AgroGrade',
      status: 'Issued',
    ),
    QuotationModel(
      id: 'quote_2',
      quotationNumber: 'QT-202611-0102',
      date: DateTime.now().subtract(const Duration(days: 5)),
      validUntil: DateTime.now().add(const Duration(days: 9)),
      supplierId: 'sup_2',
      supplierName: 'Valley Fresh Produce',
      supplierEmail: 'sales@valleyfresh.com',
      supplierLocation: 'Pahang, MY',
      items: const [
        QuotationItem(
          fruit: 'Epal Fuji',
          grade: 'Gred A (Gred Super)',
          quantity: 500,
          unit: 'kg',
          unitPrice: 6.20,
        ),
      ],
      taxRate: 0.0,
      deliveryFee: 0.0,
      paymentTerms: 'Net 14 Days',
      deliveryLocation: 'Cold Store 1 - CDC Serdang',
      notes: 'Penghantaran menggunakan lori bertemperatur sejuk (chilled truck).',
      preparedBy: 'Admin AgroGrade',
      status: 'Accepted',
    ),
  ];

  Stream<List<QuotationModel>> watchAll() {
    if (!_isFirebaseAvailable) return Stream.value(_mockQuotations);
    return _collection
        .orderBy('date', descending: true)
        .snapshots()
        .map((s) => s.docs.map(QuotationModel.fromFirestore).toList());
  }

  Future<String> saveQuotation(QuotationModel quotation) async {
    if (!_isFirebaseAvailable) {
      _mockQuotations.insert(0, quotation);
      return quotation.id;
    }
    final docRef = await _collection.add(quotation.toMap());
    return docRef.id;
  }
}
