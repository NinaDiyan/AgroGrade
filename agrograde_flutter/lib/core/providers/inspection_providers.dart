import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/inspection_repository.dart';
import '../services/firestore_service.dart';
import '../../shared/models/inspection_model.dart';
import '../../features/auth/auth_provider.dart';

// ── Repository singleton ──────────────────────────────────────────────────

final inspectionRepoProvider = Provider<InspectionRepository>((ref) {
  return InspectionRepository(
    isFirebaseAvailable: FirestoreService.isFirebaseAvailable,
  );
});

// ── Staff: inspections stream (real-time stream synced across staff & admin) ──

final staffInspectionsProvider = StreamProvider<List<InspectionModel>>((ref) {
  final repo = ref.read(inspectionRepoProvider);
  return repo.watchAll();
});

// ── Admin: all inspections stream ─────────────────────────────────────────

final allInspectionsProvider = StreamProvider<List<InspectionModel>>((ref) {
  final repo = ref.read(inspectionRepoProvider);
  return repo.watchAll();
});

// ── Today's KPI counts (Real-time Stream) ─────────────────────────────────

final todayCountsProvider = StreamProvider<Map<String, int>>((ref) {
  final repo = ref.read(inspectionRepoProvider);
  return repo.watchTodayCounts();
});

// ── Export History stream ───────────────────────────────────────────

final exportHistoryProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  if (!FirestoreService.isFirebaseAvailable) {
    return Stream.value([]);
  }
  final FirebaseFirestore db = FirebaseFirestore.instance;
  return db
      .collection('exports')
      .orderBy('timestamp', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
});
