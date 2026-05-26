import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/supplier_repository.dart';
import '../services/firestore_service.dart';
import '../../shared/models/supplier_model.dart';

// ── Repository singleton ──────────────────────────────────────────────────

final supplierRepoProvider = Provider<SupplierRepository>((ref) {
  return SupplierRepository(
    isFirebaseAvailable: FirestoreService.isFirebaseAvailable,
  );
});

// ── All suppliers stream ──────────────────────────────────────────────────

final suppliersProvider = StreamProvider<List<SupplierModel>>((ref) {
  final repo = ref.read(supplierRepoProvider);
  return repo.watchAll();
});
