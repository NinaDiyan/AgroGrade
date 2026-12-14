import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/inventory_repository.dart';
import '../services/firestore_service.dart';
import '../../shared/models/inventory_model.dart';
import '../../shared/models/inventory_history_model.dart';
import '../../shared/models/incoming_inventory_model.dart';

// ── Repository singleton ──────────────────────────────────────────────────

final inventoryRepoProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(
    isFirebaseAvailable: FirestoreService.isFirebaseAvailable,
  );
});

// ── Bahagian 2: Inspected Inventory stream (Stok Selesai Diperiksa) ────────

final inventoryProvider = StreamProvider<List<InventoryModel>>((ref) {
  final repo = ref.watch(inventoryRepoProvider);
  return repo.watchAll();
});

// ── Bahagian 1: Incoming Inventory stream (Stok Masuk Belum Diperiksa) ─────

final incomingInventoryProvider =
    StreamProvider<List<IncomingInventoryModel>>((ref) {
  final repo = ref.watch(inventoryRepoProvider);
  return repo.watchIncomingAll();
});

// ── Inventory History stream ──────────────────────────────────────────────

final inventoryHistoryProvider =
    StreamProvider<List<InventoryHistoryModel>>((ref) {
  final repo = ref.watch(inventoryRepoProvider);
  return repo.watchHistory();
});

// ── Bahagian 2: Real-Time Inspected Metrics Model & Provider ──────────────

class InventoryMetrics {
  final int totalInventory;
  final int totalGood;
  final int totalRipe;
  final int totalUnripe;
  final int totalRotten;
  final int totalBatches;

  const InventoryMetrics({
    this.totalInventory = 0,
    this.totalGood = 0,
    this.totalRipe = 0,
    this.totalUnripe = 0,
    this.totalRotten = 0,
    this.totalBatches = 0,
  });

  factory InventoryMetrics.fromItems(List<InventoryModel> items) {
    int total = 0;
    int good = 0;
    int ripe = 0;
    int unripe = 0;
    int rotten = 0;
    for (final item in items) {
      good += item.good;
      ripe += item.ripe;
      unripe += item.unripe;
      rotten += item.rotten;
      total += item.totalQty;
    }
    return InventoryMetrics(
      totalInventory: total,
      totalGood: good,
      totalRipe: ripe,
      totalUnripe: unripe,
      totalRotten: rotten,
      totalBatches: items.length,
    );
  }
}

final inventoryMetricsProvider = Provider<InventoryMetrics>((ref) {
  final inventoryAsync = ref.watch(inventoryProvider);
  return inventoryAsync.maybeWhen(
    data: (items) => InventoryMetrics.fromItems(items),
    orElse: () => const InventoryMetrics(),
  );
});

// ── Bahagian 1: Incoming Inventory Metrics Model & Provider ───────────────

class IncomingInventoryMetrics {
  final int totalReceivedQty;
  final int totalInspectedQty;
  final int totalRemainingQty;
  final int totalBatches;
  final int pendingBatches;
  final int completedBatches;

  const IncomingInventoryMetrics({
    this.totalReceivedQty = 0,
    this.totalInspectedQty = 0,
    this.totalRemainingQty = 0,
    this.totalBatches = 0,
    this.pendingBatches = 0,
    this.completedBatches = 0,
  });

  factory IncomingInventoryMetrics.fromItems(
      List<IncomingInventoryModel> items) {
    int received = 0;
    int inspected = 0;
    int remaining = 0;
    int pending = 0;
    int completed = 0;

    for (final item in items) {
      received += item.receivedQty;
      inspected += item.inspectedQty;
      remaining += item.remainingQty;
      if (item.status == 'Selesai') {
        completed++;
      } else {
        pending++;
      }
    }

    return IncomingInventoryMetrics(
      totalReceivedQty: received,
      totalInspectedQty: inspected,
      totalRemainingQty: remaining,
      totalBatches: items.length,
      pendingBatches: pending,
      completedBatches: completed,
    );
  }
}

final incomingInventoryMetricsProvider =
    Provider<IncomingInventoryMetrics>((ref) {
  final incomingAsync = ref.watch(incomingInventoryProvider);
  return incomingAsync.maybeWhen(
    data: (items) => IncomingInventoryMetrics.fromItems(items),
    orElse: () => const IncomingInventoryMetrics(),
  );
});
