import 'package:cloud_firestore/cloud_firestore.dart';

enum InspectionStatus { good, ripe, unripe, rotten }
enum FruitGrade { aPlus, a, b, c, defective }

class InspectionModel {
  final String id;
  final String staffId;
  final String staffName;
  final String supplierId;
  final String supplierName;
  final String fruit;
  final FruitGrade grade;
  final InspectionStatus status;
  final String? imageUrl;
  final double aiConfidence;
  final DateTime timestamp;

  const InspectionModel({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.supplierId,
    required this.supplierName,
    required this.fruit,
    required this.grade,
    required this.status,
    this.imageUrl,
    required this.aiConfidence,
    required this.timestamp,
  });

  static InspectionStatus statusFromString(String? s) {
    final str = (s ?? '').trim().toLowerCase();
    switch (str) {
      case 'good':
      case 'elok':
        return InspectionStatus.good;
      case 'ripe':
      case 'matang':
      case 'matang & elok':
      case 'matang (elok)':
      case 'ripe (good)':
        return InspectionStatus.ripe;
      case 'unripe':
      case 'belum matang':
      case 'belum_matang':
      case 'belum matang (elok)':
      case 'unripe (good)':
      case 'minor defect':
        return InspectionStatus.unripe;
      case 'rotten':
      case 'rosak':
      case 'defective':
      case 'rejected':
        return InspectionStatus.rotten;
      default:
        return InspectionStatus.good;
    }
  }

  static InspectionStatus _statusFromString(String? s) => statusFromString(s);

  static FruitGrade _gradeFromString(String? g) {
    switch (g) {
      case 'A+':  return FruitGrade.aPlus;
      case 'A':   return FruitGrade.a;
      case 'B':   return FruitGrade.b;
      case 'C':   return FruitGrade.c;
      case 'D':
      case 'Defective': return FruitGrade.defective;
      default:    return FruitGrade.defective;
    }
  }

  factory InspectionModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return InspectionModel(
      id: doc.id,
      staffId: d['staffId'] ?? '',
      staffName: d['staffName'] ?? '',
      supplierId: d['supplierId'] ?? '',
      supplierName: d['supplierName'] ?? '',
      fruit: d['fruit'] ?? '',
      grade: _gradeFromString(d['grade']),
      status: _statusFromString(d['status']),
      imageUrl: d['imageUrl'],
      aiConfidence: (d['aiConfidence'] ?? 0.0).toDouble(),
      timestamp: (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'staffId': staffId,
        'staffName': staffName,
        'supplierId': supplierId,
        'supplierName': supplierName,
        'fruit': fruit,
        'grade': gradeLabel,
        'status': statusLabel,
        'imageUrl': imageUrl,
        'aiConfidence': aiConfidence,
        'timestamp': Timestamp.fromDate(timestamp),
      };

  bool get isGood => status != InspectionStatus.rotten;

  String get statusLabel {
    switch (status) {
      case InspectionStatus.good:   return 'Elok';
      case InspectionStatus.ripe:   return 'Matang';
      case InspectionStatus.unripe: return 'Belum Matang';
      case InspectionStatus.rotten: return 'Rosak';
    }
  }

  String get displayStatusLabel {
    switch (status) {
      case InspectionStatus.good:   return 'Elok';
      case InspectionStatus.ripe:   return 'Matang (Elok)';
      case InspectionStatus.unripe: return 'Belum Matang (Elok)';
      case InspectionStatus.rotten: return 'Rosak';
    }
  }

  String get gradeLabel {
    switch (grade) {
      case FruitGrade.aPlus:    return 'A+';
      case FruitGrade.a:        return 'A';
      case FruitGrade.b:        return 'B';
      case FruitGrade.c:        return 'C';
      case FruitGrade.defective: return 'D';
    }
  }
}
