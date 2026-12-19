import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/inspection_repository.dart';
import '../services/export_history_service.dart';
import '../services/firestore_service.dart';
import '../../shared/models/inspection_model.dart';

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
  return ExportHistoryService.watchExports();
});
