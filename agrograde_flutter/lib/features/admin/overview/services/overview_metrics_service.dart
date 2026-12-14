import 'package:intl/intl.dart';
import '../../../../shared/models/inspection_model.dart';
import '../../../../shared/models/supplier_model.dart';

/// Data model representing a supplier's computed performance metric.
class SupplierPerformanceMetric {
  final String supplierId;
  final String supplierName;
  final double goodRate;
  final double defectRate;
  final int totalInspections;

  const SupplierPerformanceMetric({
    required this.supplierId,
    required this.supplierName,
    required this.goodRate,
    required this.defectRate,
    required this.totalInspections,
  });
}

/// Comprehensive aggregated metrics for Executive Overview.
class ExecutiveOverviewMetrics {
  final int totalInspections;
  final int goodCount;
  final int ripeCount;
  final int unripeCount;
  final int rottenCount;
  final double defectRate;
  final int activeSuppliers;
  final int totalSuppliers;
  final double revenueAtRisk;
  final String formattedRevenueAtRisk;
  final double totalInspectedValue;
  final List<SupplierPerformanceMetric> supplierPerformances;

  const ExecutiveOverviewMetrics({
    required this.totalInspections,
    required this.goodCount,
    required this.ripeCount,
    required this.unripeCount,
    required this.rottenCount,
    required this.defectRate,
    required this.activeSuppliers,
    required this.totalSuppliers,
    required this.revenueAtRisk,
    required this.formattedRevenueAtRisk,
    required this.totalInspectedValue,
    required this.supplierPerformances,
  });

  /// Factory calculating metrics from real inspections & suppliers lists.
  /// Strictly avoids duplicate records and handles empty lists safely.
  factory ExecutiveOverviewMetrics.compute({
    required List<InspectionModel> rawInspections,
    required List<SupplierModel> rawSuppliers,
  }) {
    // 1. Deduplicate inspections by unique document ID
    final Map<String, InspectionModel> uniqueInspectionsMap = {};
    for (final insp in rawInspections) {
      uniqueInspectionsMap[insp.id] = insp;
    }
    final inspections = uniqueInspectionsMap.values.toList();

    // 2. Deduplicate suppliers by ID
    final Map<String, SupplierModel> uniqueSuppliersMap = {};
    for (final sup in rawSuppliers) {
      uniqueSuppliersMap[sup.id] = sup;
    }
    final suppliers = uniqueSuppliersMap.values.toList();

    // 3. Inspection counts & Quality Distribution (Good, Ripe, Unripe, Rotten)
    final int totalInspections = inspections.length;
    int goodCount = 0;
    int ripeCount = 0;
    int unripeCount = 0;
    int rottenCount = 0;

    double revenueAtRisk = 0.0;
    double totalInspectedValue = 0.0;

    for (final item in inspections) {
      switch (item.status) {
        case InspectionStatus.good:
          goodCount++;
          break;
        case InspectionStatus.ripe:
          ripeCount++;
          break;
        case InspectionStatus.unripe:
          unripeCount++;
          break;
        case InspectionStatus.rotten:
          rottenCount++;
          break;
      }

      final double batchVal = estimateFruitBatchValue(item.fruit);
      totalInspectedValue += batchVal;

      final double riskWeight = getRiskFactor(item.status);
      revenueAtRisk += batchVal * riskWeight;
    }

    // 4. Defect Rate (%) calculation (includes unripe and rotten)
    final int totalDefects = unripeCount + rottenCount;
    final double defectRate = totalInspections > 0
        ? (totalDefects / totalInspections) * 100.0
        : 0.0;

    // 5. Active Suppliers
    final int activeSuppliers = suppliers.where((s) => s.isActive).length;
    final int totalSuppliers = suppliers.length;

    // 6. Currency formatting in consistent Malaysian Ringgit (e.g. RM1,500.00)
    final String formattedRevenue = formatRinggitMalaysia(revenueAtRisk);

    // 7. Supplier Performance (Good vs Defective rate per supplier)
    final List<SupplierPerformanceMetric> performances = [];

    // Prioritize suppliers that appear in the inspection logs or are registered
    final Set<String> processedSupplierNames = {};

    for (final sup in suppliers) {
      final nameKey = sup.name.trim().toLowerCase();
      if (processedSupplierNames.contains(nameKey)) continue;
      processedSupplierNames.add(nameKey);

      // Find all inspections corresponding to this supplier
      final supInspections = inspections.where((i) {
        if (i.supplierId.isNotEmpty && sup.id.isNotEmpty && i.supplierId == sup.id) {
          return true;
        }
        return i.supplierName.trim().toLowerCase() == nameKey;
      }).toList();

      if (supInspections.isNotEmpty) {
        final int supTotal = supInspections.length;
        final int supGood = supInspections.where((i) => i.isGood).length;
        final int supDefect = supTotal - supGood;

        final double goodRate = (supGood / supTotal) * 100.0;
        final double defRate = (supDefect / supTotal) * 100.0;

        performances.add(SupplierPerformanceMetric(
          supplierId: sup.id,
          supplierName: sup.name,
          goodRate: goodRate,
          defectRate: defRate,
          totalInspections: supTotal,
        ));
      } else {
        // Supplier has no inspections in current log; use their profile metrics if available
        double baseGoodRate = sup.goodRate;
        if (baseGoodRate <= 1.0 && baseGoodRate > 0.0) {
          baseGoodRate *= 100.0;
        }
        final double baseDefectRate = baseGoodRate > 0 ? (100.0 - baseGoodRate).clamp(0.0, 100.0) : 0.0;

        performances.add(SupplierPerformanceMetric(
          supplierId: sup.id,
          supplierName: sup.name,
          goodRate: baseGoodRate,
          defectRate: baseDefectRate,
          totalInspections: sup.totalInspections,
        ));
      }
    }

    // Also check if any inspections have suppliers not in registered supplier list
    for (final item in inspections) {
      final name = item.supplierName.trim();
      if (name.isEmpty) continue;
      final nameKey = name.toLowerCase();
      if (processedSupplierNames.contains(nameKey)) continue;
      processedSupplierNames.add(nameKey);

      final supInspections = inspections
          .where((i) => i.supplierName.trim().toLowerCase() == nameKey)
          .toList();
      final int supTotal = supInspections.length;
      final int supGood = supInspections.where((i) => i.isGood).length;
      final int supDefect = supTotal - supGood;

      performances.add(SupplierPerformanceMetric(
        supplierId: item.supplierId,
        supplierName: name,
        goodRate: (supGood / supTotal) * 100.0,
        defectRate: (supDefect / supTotal) * 100.0,
        totalInspections: supTotal,
      ));
    }

    // Sort by total inspections descending, take top 5
    performances.sort((a, b) => b.totalInspections.compareTo(a.totalInspections));
    final topPerformances = performances.take(5).toList();

    return ExecutiveOverviewMetrics(
      totalInspections: totalInspections,
      goodCount: goodCount,
      ripeCount: ripeCount,
      unripeCount: unripeCount,
      rottenCount: rottenCount,
      defectRate: defectRate,
      activeSuppliers: activeSuppliers,
      totalSuppliers: totalSuppliers,
      revenueAtRisk: revenueAtRisk,
      formattedRevenueAtRisk: formattedRevenue,
      totalInspectedValue: totalInspectedValue,
      supplierPerformances: topPerformances,
    );
  }

  /// Calculates estimated standard inspection lot value (RM) based on produce catalog.
  /// Standard inspection crate/lot = 50kg.
  static double estimateFruitBatchValue(String fruit) {
    final f = fruit.toLowerCase().trim();
    if (f.contains('mangga') || f.contains('mango')) return 900.0; // 50kg x RM18.00
    if (f.contains('epal') || f.contains('apple')) return 310.0;   // 50kg x RM6.20
    if (f.contains('oren') || f.contains('orange')) return 275.0; // 50kg x RM5.50
    if (f.contains('nanas') || f.contains('pineapple')) return 225.0; // 50kg x RM4.50
    if (f.contains('pisang') || f.contains('banana')) return 190.0; // 50kg x RM3.80
    if (f.contains('tembikai') || f.contains('melon')) return 160.0; // 50kg x RM3.20
    if (f.contains('betik') || f.contains('papaya')) return 140.0;  // 50kg x RM2.80
    return 250.0; // Standard batch valuation RM5.00/kg x 50kg
  }

  /// Risk factor weight by inspection status:
  /// - rotten: 100% loss (1.0)
  /// - unripe: 30% markdown risk (0.3)
  /// - ripe: 0% risk (0.0)
  /// - good: 0% risk (0.0)
  static double getRiskFactor(InspectionStatus status) {
    switch (status) {
      case InspectionStatus.rotten:
        return 1.0;
      case InspectionStatus.unripe:
        return 0.3;
      case InspectionStatus.good:
      case InspectionStatus.ripe:
        return 0.0;
    }
  }

  /// Consistent Ringgit Malaysia formatting: e.g. RM1,500.00
  static String formatRinggitMalaysia(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'en_MY',
      symbol: 'RM',
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }
}
