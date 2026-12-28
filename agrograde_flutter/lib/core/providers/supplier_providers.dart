import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/supplier_repository.dart';
import '../services/firestore_service.dart';
import '../../shared/models/inspection_model.dart';
import '../../shared/models/supplier_model.dart';
import 'inspection_providers.dart';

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

// ── Real-time supplier Good Rate (%) calculation ──────────────────────────

double computeSupplierGoodRate({
  required SupplierModel supplier,
  required List<InspectionModel> inspections,
}) {
  final Map<String, InspectionModel> uniqueById = {};
  for (final insp in inspections) {
    uniqueById[insp.id] = insp;
  }

  final nameKey = supplier.name.trim().toLowerCase();
  final matched = uniqueById.values.where((i) {
    if (i.supplierId.isNotEmpty &&
        supplier.id.isNotEmpty &&
        i.supplierId == supplier.id) {
      return true;
    }
    if (nameKey.isNotEmpty && i.supplierName.trim().toLowerCase() == nameKey) {
      return true;
    }
    return false;
  }).toList();

  if (matched.isNotEmpty) {
    final goodCount = matched.where((i) => i.isGood).length;
    return (goodCount / matched.length) * 100.0;
  }

  double fallback = supplier.goodRate;
  if (fallback > 0.0 && fallback <= 1.0) {
    fallback *= 100.0;
  }
  return fallback.clamp(0.0, 100.0).toDouble();
}

final supplierGoodRatesProvider = Provider<Map<String, double>>((ref) {
  final suppliers = ref.watch(suppliersProvider).maybeWhen(
        data: (items) => items,
        orElse: () => const <SupplierModel>[],
      );
  final inspections = ref.watch(allInspectionsProvider).maybeWhen(
        data: (items) => items,
        orElse: () => const <InspectionModel>[],
      );

  final Map<String, double> rates = {};
  for (final sup in suppliers) {
    rates[sup.id] = computeSupplierGoodRate(
      supplier: sup,
      inspections: inspections,
    );
  }
  return rates;
});
