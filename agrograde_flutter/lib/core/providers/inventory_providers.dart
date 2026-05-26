import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/inventory_repository.dart';
import '../services/firestore_service.dart';
import '../../shared/models/inventory_model.dart';

// ── Repository singleton ──────────────────────────────────────────────────

final inventoryRepoProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(
    isFirebaseAvailable: FirestoreService.isFirebaseAvailable,
  );
});

// ── All inventory stream ──────────────────────────────────────────────────

final inventoryProvider = StreamProvider<List<InventoryModel>>((ref) {
  final repo = ref.read(inventoryRepoProvider);
  return repo.watchAll();
});
