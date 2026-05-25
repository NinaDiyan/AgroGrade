import 'package:cloud_firestore/cloud_firestore.dart';

enum InspectionStatus { good, minorDefect, defective, rejected }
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

  static InspectionStatus _statusFromString(String? s) {
    switch (s) {
      case 'Good':        return InspectionStatus.good;
      case 'Minor Defect': return InspectionStatus.minorDefect;
      case 'Defective':   return InspectionStatus.defective;
      case 'Rejected':    return InspectionStatus.rejected;
      default:            return InspectionStatus.good;
    }
  }

  static FruitGrade _gradeFromString(String? g) {
    switch (g) {
      case 'A+':  return FruitGrade.aPlus;
      case 'A':   return FruitGrade.a;
      case 'B':   return FruitGrade.b;
      case 'C':   return FruitGrade.c;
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

  bool get isGood => status == InspectionStatus.good;

  String get statusLabel {
    switch (status) {
      case InspectionStatus.good:        return 'Good';
      case InspectionStatus.minorDefect: return 'Minor Defect';
      case InspectionStatus.defective:   return 'Defective';
      case InspectionStatus.rejected:    return 'Rejected';
    }
  }

  String get gradeLabel {
    switch (grade) {
      case FruitGrade.aPlus:    return 'A+';
      case FruitGrade.a:        return 'A';
      case FruitGrade.b:        return 'B';
      case FruitGrade.c:        return 'C';
      case FruitGrade.defective: return 'Defective';
    }
  }
}
