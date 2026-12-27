import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';

class SystemSettings {
  final int lowThreshold;
  final int criticalThreshold;
  final bool emailAlerts;
  final bool autoGrading;
  final bool offlineMode;
  final double confidenceThreshold;
  final String language;
  final bool stockAlertsEnabled;
  final int monthlyOrderDay;

  const SystemSettings({
    this.lowThreshold = 300,
    this.criticalThreshold = 100,
    this.emailAlerts = true,
    this.autoGrading = true,
    this.offlineMode = false,
    this.confidenceThreshold = 85.0,
    this.language = 'en',
    this.stockAlertsEnabled = true,
    this.monthlyOrderDay = 1,
  });

  factory SystemSettings.fromMap(Map<String, dynamic> d) {
    final rawOrderDay = (d['monthlyOrderDay'] as num?)?.toInt() ?? 1;
    return SystemSettings(
      lowThreshold: (d['lowThreshold'] ?? 300) as int,
      criticalThreshold: (d['criticalThreshold'] ?? 100) as int,
      emailAlerts: (d['emailAlerts'] ?? true) as bool,
      autoGrading: (d['autoGrading'] ?? true) as bool,
      offlineMode: (d['offlineMode'] ?? false) as bool,
      confidenceThreshold: ((d['confidenceThreshold'] ?? 85.0) as num).toDouble(),
      language: (d['language'] ?? 'en') as String,
      stockAlertsEnabled: (d['stockAlertsEnabled'] ?? true) as bool,
      monthlyOrderDay: rawOrderDay.clamp(1, 28),
    );
  }

  factory SystemSettings.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists) return const SystemSettings();
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return SystemSettings.fromMap(d);
  }

  Map<String, dynamic> toMap() => {
        'lowThreshold': lowThreshold,
        'criticalThreshold': criticalThreshold,
        'emailAlerts': emailAlerts,
        'autoGrading': autoGrading,
        'offlineMode': offlineMode,
        'confidenceThreshold': confidenceThreshold,
        'language': language,
        'stockAlertsEnabled': stockAlertsEnabled,
        'monthlyOrderDay': monthlyOrderDay.clamp(1, 28),
      };
}

final settingsProvider = StreamProvider<SystemSettings>((ref) {
  if (!FirestoreService.isFirebaseAvailable) {
    return Stream.value(const SystemSettings());
  }
  return FirebaseFirestore.instance
      .collection('app_config')
      .doc('settings')
      .snapshots()
      .map((doc) => SystemSettings.fromFirestore(doc));
});
