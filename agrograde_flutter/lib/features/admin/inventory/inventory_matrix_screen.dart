import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/translations.dart';
import '../../../core/services/file_saver/file_saver.dart';
import '../../../core/services/firestore_service.dart';
import '../../../shared/models/inventory_model.dart';
import '../../../shared/models/incoming_inventory_model.dart';
import '../../../core/providers/inventory_providers.dart';
import '../../../core/providers/settings_providers.dart';
import 'widgets/inventory_form_dialog.dart';
import 'widgets/inventory_details_dialog.dart';
import 'widgets/inventory_history_dialog.dart';
import 'widgets/incoming_stock_form_dialog.dart';
import 'widgets/transfer_inspection_dialog.dart';

enum InventorySortBy {
  lastUpdatedDesc,
  lastUpdatedAsc,
  quantityDesc,
  quantityAsc,
  fruitAsc,
  dateDesc,
}

class InventoryMatrixScreen extends ConsumerStatefulWidget {
  const InventoryMatrixScreen({super.key});

  @override
  ConsumerState<InventoryMatrixScreen> createState() =>
      _InventoryMatrixScreenState();
}

class _InventoryMatrixScreenState extends ConsumerState<InventoryMatrixScreen>
    with SingleTickerProviderStateMixin {
  // Tab 0: Bahagian 1 (Stok Masuk Belum Diperiksa)
  // Tab 1: Bahagian 2 (Stok Selesai Diperiksa)
  int _activeTabIndex = 1; // Default to Bahagian 2 as requested ("kekalkan sebagai bahagian 2")

  // Bahagian 2 state
  late final TextEditingController _searchCtrl;
  String _selectedFruitFilter = 'ALL';
  String _selectedStatusFilter = 'ALL';
  DateTimeRange? _selectedDateRange;
  InventorySortBy _sortBy = InventorySortBy.lastUpdatedDesc;
  bool _isExporting = false;

  // Bahagian 1 (Incoming) state
  late final TextEditingController _incomingSearchCtrl;
  String _selectedIncomingFruit = 'ALL';
  String _selectedIncomingStatus = 'ALL';

  late final AnimationController _pulseAnim;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _incomingSearchCtrl = TextEditingController();

    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    // Don't repeat infinitely during widget tests
    final isTest =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    if (!isTest) {
      _pulseAnim.repeat(reverse: true);
      // Auto-sync real inspection data from Firebase and purge legacy dummy data
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(inventoryRepoProvider).syncFromRealInspections();
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _incomingSearchCtrl.dispose();
    _pulseAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(inventoryProvider);
    final incomingAsync = ref.watch(incomingInventoryProvider);
    final metrics = ref.watch(inventoryMetricsProvider);
    final incomingMetrics = ref.watch(incomingInventoryMetricsProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompact = MediaQuery.of(context).size.width < 900;
    final t = ref.watch(translationsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header Bar & Live Sync Status ─────────────────────────────────
          _buildHeaderBar(context, isDark, isCompact, t),
          const SizedBox(height: 20),

          // ── Two-Part Navigation Tabs (Bahagian 1 vs Bahagian 2) ───────────
          _buildTwoPartSwitcher(
            isDark,
            incomingMetrics.pendingBatches,
            metrics.totalBatches,
            t,
          ),
          const SizedBox(height: 20),

          // ── Tab Content: Bahagian 1 vs Bahagian 2 ─────────────────────────
          if (_activeTabIndex == 0) ...[
            // ── BAHAGIAN 1: STOK MASUK (BELUM DIPERIKSA) ────────────────────
            _buildIncomingSection(context, incomingMetrics, incomingAsync, isDark, isCompact, t),
          ] else ...[
            // ── BAHAGIAN 2: STOK SELESAI DIPERIKSA (KEKAL SEPENUHNYA) ───────
            _buildInspectedSection(context, metrics, inventoryAsync, isDark, isCompact, t),
          ],
        ],
      ),
    );
  }

  // ── Header Bar ────────────────────────────────────────────────────────────

  Widget _buildHeaderBar(BuildContext context, bool isDark, bool isCompact, AppTranslations t) {
    final isOnline = FirestoreService.isFirebaseAvailable;

    return Wrap(
      spacing: 16,
      runSpacing: 14,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  t.pick('Real-Time Inventory Management', 'Pengurusan Inventori Real-Time'),
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 12),
                _buildSyncBadge(isOnline, isDark, t),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              t.pick(
                'Two-part inventory system (Incoming Stock & Quality-Inspected Stock)',
                'Sistem inventori dwi-bahagian (Stok Masuk & Stok Selesai Pemeriksaan Kualiti)',
              ),
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? Colors.white70 : AppColors.adminTextMuted,
              ),
            ),
          ],
        ),

        // Global Action Buttons: Live Sync & Transaction History
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(t.pick(
                      'Syncing inventory data with Firestore inspections...',
                      'Menyegerakkan data inventori dengan pemeriksaan Firestore...',
                    )),
                    duration: const Duration(seconds: 1),
                  ),
                );
                await ref
                    .read(inventoryRepoProvider)
                    .syncFromRealInspections(force: true);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t.pick(
                        'Inventory data synced successfully from Firebase!',
                        'Data inventori berjaya disegerakkan daripada Firebase!',
                      )),
                      backgroundColor: AppColors.forest,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.sync_rounded, size: 18),
              label: Text(t.pick('Live Sync', 'Segerak Live')),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => const InventoryHistoryDialog(),
                );
              },
              icon: const Icon(Icons.history_rounded, size: 18),
              label: Text(t.pick('Transaction History', 'Sejarah Transaksi')),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white : AppColors.adminText,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSyncBadge(bool isOnline, bool isDark, AppTranslations t) {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (context, child) {
        final opacity = 0.5 + (_pulseAnim.value * 0.5);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isOnline
                ? const Color(0xFF10B981).withValues(alpha: isDark ? 0.2 : 0.15)
                : Colors.grey.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isOnline
                  ? const Color(0xFF10B981).withValues(alpha: 0.4)
                  : Colors.grey.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOnline
                      ? const Color(0xFF10B981).withValues(alpha: opacity)
                      : Colors.grey,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                isOnline
                    ? 'Live Firebase'
                    : t.pick('Offline Mode', 'Mod Luar Talian'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isOnline ? const Color(0xFF10B981) : Colors.grey,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Two-Part Switcher Tab Bar ─────────────────────────────────────────────

  Widget _buildTwoPartSwitcher(
      bool isDark, int pendingIncomingBatches, int inspectedBatches, AppTranslations t) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          // Tab 0: Bahagian 1 (Stok Masuk)
          Expanded(
            child: _buildTabButton(
              index: 0,
              icon: Icons.local_shipping_outlined,
              title: t.pick(
                'Part 1: Incoming Stock (Uninspected)',
                'Bahagian 1: Stok Masuk (Belum Diperiksa)',
              ),
              subtitle: t.pick(
                'New stock arrived from suppliers awaiting inspection',
                'Stok baru sampai dari pembekal yang menunggu pemeriksaan',
              ),
              badgeCount: pendingIncomingBatches,
              badgeColor: const Color(0xFFF59E0B),
              isSelected: _activeTabIndex == 0,
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 6),

          // Tab 1: Bahagian 2 (Stok Selesai Diperiksa)
          Expanded(
            child: _buildTabButton(
              index: 1,
              icon: Icons.verified_outlined,
              title: t.pick(
                'Part 2: Graded Stock (Inspected)',
                'Bahagian 2: Stok Selesai Diperiksa',
              ),
              subtitle: t.pick(
                'Quality-graded inventory database (Good, Ripe (Good), Unripe (Good), Rotten)',
                'Database inventori bergred kualiti (Elok, Matang (Elok), Belum Matang (Elok), Rosak)',
              ),
              badgeCount: inspectedBatches,
              badgeColor: const Color(0xFF10B981),
              isSelected: _activeTabIndex == 1,
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
    required int badgeCount,
    required Color badgeColor,
    required bool isSelected,
    required bool isDark,
  }) {
    return InkWell(
      onTap: () => setState(() => _activeTabIndex = index),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF1E3527) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected && !isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? badgeColor.withValues(alpha: isDark ? 0.25 : 0.15)
                    : (isDark ? Colors.white10 : Colors.grey.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: isSelected ? badgeColor : Colors.grey,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: isSelected
                                ? (isDark ? Colors.white : AppColors.adminText)
                                : (isDark
                                    ? Colors.white60
                                    : AppColors.adminTextMuted),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (badgeCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$badgeCount',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // ── BAHAGIAN 1: STOK MASUK (BELUM DIPERIKSA) ──────────────────────────────
  // ════════════════════════════════════════════════════════════════════════════

  Widget _buildIncomingSection(
    BuildContext context,
    IncomingInventoryMetrics metrics,
    AsyncValue<List<IncomingInventoryModel>> incomingAsync,
    bool isDark,
    bool isCompact,
    AppTranslations t,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 4 Summary Cards for Incoming Stock
        _buildIncomingSummaryCards(metrics, isDark, t),
        const SizedBox(height: 20),

        // Controls: Search, Filter, and "+ Receive New Stock"
        _buildIncomingControls(context, isDark, t),
        const SizedBox(height: 16),

        // Incoming Table
        incomingAsync.when(
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.pick(
                      'Loading incoming stock from Firebase...',
                      'Memuatkan data stok masuk dari Firebase...',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white60 : AppColors.adminTextMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          error: (err, stack) => Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              t.pick('Error loading incoming stock: $err', 'Ralat memuatkan stok masuk: $err'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
          data: (rawItems) {
            final filtered = _applyIncomingFilters(rawItems);
            if (filtered.isEmpty) {
              return _buildIncomingEmptyState(isDark, rawItems.isEmpty, t);
            }
            return _buildIncomingTable(context, filtered, isDark, t);
          },
        ),
      ],
    );
  }

  Widget _buildIncomingSummaryCards(
      IncomingInventoryMetrics metrics, bool isDark, AppTranslations t) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cardWidth = width > 900
            ? (width - (3 * 12)) / 4
            : (width > 600 ? (width - 12) / 2 : width);

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildStatCard(
              title: t.pick('Total Arrived', 'Jumlah Sampai'),
              subtitle: t.pick('Quantity Received from Suppliers', 'Kuantiti Diterima dari Pembekal'),
              value: '${metrics.totalReceivedQty}',
              unit: 'PCS',
              icon: Icons.local_shipping_rounded,
              color: const Color(0xFF0284C7),
              cardWidth: cardWidth,
              isDark: isDark,
            ),
            _buildStatCard(
              title: t.pick('Pending Inspection', 'Menunggu Pemeriksaan'),
              subtitle: t.pick('Uninspected Balance', 'Baki Belum Diperiksa'),
              value: '${metrics.totalRemainingQty}',
              unit: 'PCS',
              icon: Icons.hourglass_top_rounded,
              color: const Color(0xFFF59E0B),
              cardWidth: cardWidth,
              isDark: isDark,
            ),
            _buildStatCard(
              title: t.pick('Inspected', 'Selesai Diperiksa'),
              subtitle: t.pick('Transferred to Part 2', 'Telah Masuk ke Bahagian 2'),
              value: '${metrics.totalInspectedQty}',
              unit: 'PCS',
              icon: Icons.task_alt_rounded,
              color: const Color(0xFF10B981),
              cardWidth: cardWidth,
              isDark: isDark,
            ),
            _buildStatCard(
              title: t.pick('Total Incoming Batches', 'Jumlah Batch Masuk'),
              subtitle: t.pick(
                '${metrics.pendingBatches} Pending • ${metrics.completedBatches} Done',
                '${metrics.pendingBatches} Menunggu • ${metrics.completedBatches} Selesai',
              ),
              value: '${metrics.totalBatches}',
              unit: 'Batch',
              icon: Icons.inventory_rounded,
              color: const Color(0xFF8B5CF6),
              cardWidth: cardWidth,
              isDark: isDark,
            ),
          ],
        );
      },
    );
  }

  Widget _buildIncomingControls(BuildContext context, bool isDark, AppTranslations t) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : AppColors.adminBorder,
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Search input
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _incomingSearchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  decoration: InputDecoration(
                    hintText: t.pick('Search Fruit / Batch / DO...', 'Cari Buah / Batch / DO...'),
                    hintStyle: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? Colors.white38
                          : AppColors.adminTextFaint,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF1E3527)
                        : const Color(0xFFF3F4F6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              // Fruit Filter
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E3527)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButton<String>(
                  value: _selectedIncomingFruit,
                  dropdownColor:
                      isDark ? const Color(0xFF14241B) : Colors.white,
                  underline: const SizedBox(),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  items: [
                    DropdownMenuItem(value: 'ALL', child: Text(t.pick('All Fruits', 'Semua Buah'))),
                    const DropdownMenuItem(value: 'Pisang', child: Text('Pisang')),
                    const DropdownMenuItem(value: 'Oren', child: Text('Oren')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedIncomingFruit = val);
                    }
                  },
                ),
              ),

              // Status Filter
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E3527)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButton<String>(
                  value: _selectedIncomingStatus,
                  dropdownColor:
                      isDark ? const Color(0xFF14241B) : Colors.white,
                  underline: const SizedBox(),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white : AppColors.adminText,
                  ),
                  items: [
                    DropdownMenuItem(value: 'ALL', child: Text(t.pick('All Statuses', 'Semua Status'))),
                    DropdownMenuItem(
                        value: 'Menunggu Pemeriksaan',
                        child: Text(t.translateIncomingStatus('Menunggu Pemeriksaan'))),
                    DropdownMenuItem(
                        value: 'Sedang Diperiksa',
                        child: Text(t.translateIncomingStatus('Sedang Diperiksa'))),
                    DropdownMenuItem(
                        value: 'Selesai', child: Text(t.translateIncomingStatus('Selesai'))),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedIncomingStatus = val);
                    }
                  },
                ),
              ),
            ],
          ),

          // Add Incoming Stock Button
          ElevatedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => const IncomingStockFormDialog(),
              );
            },
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(t.pick('Receive New Stock', 'Terima Stok Baru')),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  List<IncomingInventoryModel> _applyIncomingFilters(
      List<IncomingInventoryModel> items) {
    final search = _incomingSearchCtrl.text.trim().toLowerCase();

    return items.where((item) {
      if (search.isNotEmpty) {
        final matchFruit = item.fruit.toLowerCase().contains(search);
        final matchBatch = item.batchId.toLowerCase().contains(search);
        final matchDo = item.deliveryOrderNo.toLowerCase().contains(search);
        final matchSup = item.supplierName.toLowerCase().contains(search);
        if (!matchFruit && !matchBatch && !matchDo && !matchSup) return false;
      }
      if (_selectedIncomingFruit != 'ALL' &&
          item.fruit.toLowerCase() != _selectedIncomingFruit.toLowerCase()) {
        return false;
      }
      if (_selectedIncomingStatus != 'ALL' &&
          item.status != _selectedIncomingStatus) {
        return false;
      }
      return true;
    }).toList();
  }

  Widget _buildIncomingTable(BuildContext context,
      List<IncomingInventoryModel> items, bool isDark, AppTranslations t) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : AppColors.adminBorder,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 1100),
            child: DataTable(
              columnSpacing: 16,
              horizontalMargin: 18,
              headingRowHeight: 46,
              dataRowMinHeight: 52,
              dataRowMaxHeight: 58,
              headingRowColor: WidgetStateProperty.all(
                isDark ? const Color(0xFF192C21) : const Color(0xFFF9FAFB),
              ),
              columns: [
                const DataColumn(label: Text('ITEM', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataColumn(label: Text(t.pick('INCOMING BATCH ID', 'BATCH ID MASUK'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataColumn(label: Text(t.pick('SUPPLIER', 'PEMBEKAL'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataColumn(label: Text(t.pick('DO NO.', 'NO. DO'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataColumn(label: Text(t.pick('ARRIVAL DATE', 'TARIKH SAMPAI'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataColumn(label: Text(t.pick('LOCATION', 'LOKASI'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataColumn(numeric: true, label: Text(t.pick('TOTAL (PCS)', 'JUMLAH (PCS)'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataColumn(numeric: true, label: Text(t.pick('UNINSPECTED BAL.', 'BAKI BELUM PERIKSA'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFF59E0B)))),
                DataColumn(label: Text(t.pick('INSPECTION STATUS', 'STATUS PEMERIKSAAN'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                DataColumn(label: Text(t.pick('ACTION', 'TINDAKAN'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
              ],
              rows: items.asMap().entries.map((entry) {
                final item = entry.value;
                final isEven = entry.key.isEven;
                return DataRow(
                  color: WidgetStateProperty.all(
                    isDark
                        ? (isEven ? const Color(0xFF14241B) : const Color(0xFF17291F))
                        : (isEven ? Colors.white : const Color(0xFFFAFAFA)),
                  ),
                  cells: [
                    // Item
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _getFruitAvatar(item.fruit, isDark),
                          const SizedBox(width: 8),
                          Text(item.fruit, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                    ),
                    // Batch ID
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E3527) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.batchId,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AppColors.adminText,
                          ),
                        ),
                      ),
                    ),
                    // Supplier
                    DataCell(Text(item.supplierName.isNotEmpty ? item.supplierName : t.pick('General', 'Umum'), style: const TextStyle(fontSize: 12))),
                    // DO No.
                    DataCell(Text(item.deliveryOrderNo.isNotEmpty ? item.deliveryOrderNo : '-', style: const TextStyle(fontSize: 11, fontFamily: 'monospace'))),
                    // Arrival date
                    DataCell(Text(DateFormat('dd/MM/yyyy').format(item.arrivalDate), style: const TextStyle(fontSize: 12))),
                    // Location
                    DataCell(Text(item.location, style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : AppColors.adminTextMuted))),
                    // Received Qty
                    DataCell(Text('${item.receivedQty}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                    // Remaining Qty
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${item.remainingQty}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      ),
                    ),
                    // Status
                    DataCell(_buildIncomingStatusBadge(item.status, isDark, t)),
                    // Actions
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Button to inspect & transfer directly into Bahagian 2
                          ElevatedButton.icon(
                            onPressed: item.remainingQty <= 0
                                ? null
                                : () {
                                    showDialog(
                                      context: context,
                                      builder: (_) => TransferInspectionDialog(incomingItem: item),
                                    );
                                  },
                            icon: const Icon(Icons.fact_check_rounded, size: 14),
                            label: Text(
                              t.pick('Inspect & Move to P2', 'Periksa & Masuk B2'),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            tooltip: t.pick('Update', 'Kemaskini'),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => IncomingStockFormDialog(existing: item),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 16),
                            tooltip: t.delete,
                            color: const Color(0xFFEF4444),
                            onPressed: () => _confirmDeleteIncoming(context, item, isDark, t),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIncomingStatusBadge(String status, bool isDark, AppTranslations t) {
    Color bg;
    Color fg;
    switch (status) {
      case 'Selesai':
        bg = const Color(0xFF10B981);
        fg = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46);
        break;
      case 'Sedang Diperiksa':
        bg = const Color(0xFF3B82F6);
        fg = isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF);
        break;
      default:
        bg = const Color(0xFFF59E0B);
        fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: isDark ? 0.2 : 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        t.translateIncomingStatus(status),
        style: TextStyle(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildIncomingEmptyState(bool isDark, bool isCompletelyEmpty, AppTranslations t) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.local_shipping_outlined, size: 52, color: isDark ? Colors.white38 : Colors.grey.shade400),
            const SizedBox(height: 14),
            Text(
              isCompletelyEmpty
                  ? t.pick('No uninspected incoming stock records', 'Tiada rekod stok masuk yang belum diperiksa')
                  : t.pick('No incoming stock records match the filter', 'Tiada rekod stok masuk sepadan dengan tapisan'),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : AppColors.adminTextMuted),
            ),
            const SizedBox(height: 6),
            Text(
              t.pick(
                'Click "+ Receive New Stock" to record a new supplier stock delivery.',
                'Tekan butang "+ Terima Stok Baru" untuk merekod penghantaran stok baharu dari pembekal.',
              ),
              style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : AppColors.adminTextFaint),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteIncoming(BuildContext context, IncomingInventoryModel item, bool isDark, AppTranslations t) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444)),
            const SizedBox(width: 8),
            Text(t.pick('Delete Incoming Stock Record?', 'Padam Rekod Stok Masuk?')),
          ],
        ),
        content: Text(t.pick(
          'Are you sure you want to delete incoming stock record "${item.batchId}" (${item.fruit})?',
          'Adakah anda pasti mahu memadam rekod stok masuk "${item.batchId}" (${item.fruit})?',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(t.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              await ref.read(inventoryRepoProvider).deleteIncoming(item);
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white),
            child: Text(t.delete),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // ── BAHAGIAN 2: STOK SELESAI DIPERIKSA (KEKAL SEPENUHNYA SEPERTI ASAL) ──────
  // ════════════════════════════════════════════════════════════════════════════

  Widget _buildInspectedSection(
    BuildContext context,
    InventoryMetrics metrics,
    AsyncValue<List<InventoryModel>> inventoryAsync,
    bool isDark,
    bool isCompact,
    AppTranslations t,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Real-Time Dashboard Summary Cards (6 Cards)
        _buildSummaryCards(metrics, isDark, t),
        const SizedBox(height: 24),

        // Search, Filters & Export Controls
        _buildFilterControls(context, isDark, inventoryAsync.value ?? [], t),
        const SizedBox(height: 16),

        // Live Inventory Data Table
        inventoryAsync.when(
          loading: () => Container(
            height: 300,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 12),
                Text(t.pick('Connecting to Firebase Firestore...', 'Menyambung ke Firebase Firestore...')),
              ],
            ),
          ),
          error: (err, stack) => Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.error),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t.pick('Error loading Firebase inventory data: $err', 'Ralat memuatkan data inventori Firebase: $err'),
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
          data: (rawItems) {
            final filtered = _applyFiltersAndSort(rawItems);

            if (filtered.isEmpty) {
              return _buildEmptyState(isDark, rawItems.isEmpty, t);
            }

            if (isCompact) {
              return Column(
                children: filtered
                    .asMap()
                    .entries
                    .map((e) => _buildCompactCard(
                          context,
                          e.key + 1,
                          e.value,
                          isDark,
                          t,
                        ))
                    .toList(),
              );
            }

            return _buildDetailedTable(context, filtered, isDark, t);
          },
        ),
      ],
    );
  }

  // ── 6 Summary Cards for Bahagian 2 ────────────────────────────────────────

  Widget _buildSummaryCards(InventoryMetrics metrics, bool isDark, AppTranslations t) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cardWidth = width > 1100
            ? (width - (5 * 12)) / 6
            : (width > 680 ? (width - (2 * 12)) / 3 : (width - 12) / 2);

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildStatCard(
              title: t.pick('Total Inventory', 'Jumlah Inventori'),
              subtitle: t.pick('Overall Quantity', 'Jumlah Keseluruhan'),
              value: '${metrics.totalInventory}',
              unit: 'PCS',
              icon: Icons.inventory_2_rounded,
              color: const Color(0xFF0284C7),
              cardWidth: cardWidth,
              isDark: isDark,
            ),
            _buildStatCard(
              title: t.pick('Total Good', 'Jumlah Elok'),
              subtitle: t.pick('Good Quality', 'Kualiti Elok'),
              value: '${metrics.totalGood}',
              unit: 'PCS',
              icon: Icons.check_circle_rounded,
              color: const Color(0xFF10B981), // Green
              cardWidth: cardWidth,
              isDark: isDark,
            ),
            _buildStatCard(
              title: t.pick('Total Ripe (Good)', 'Jumlah Matang (Elok)'),
              subtitle: t.pick('Ripe (Good) Quality', 'Kualiti Matang (Elok)'),
              value: '${metrics.totalRipe}',
              unit: 'PCS',
              icon: Icons.wb_sunny_rounded,
              color: const Color(0xFFF59E0B), // Orange
              cardWidth: cardWidth,
              isDark: isDark,
            ),
            _buildStatCard(
              title: t.pick('Total Unripe (Good)', 'Jumlah Belum Matang (Elok)'),
              subtitle: t.pick('Unripe (Good)', 'Belum Matang (Elok)'),
              value: '${metrics.totalUnripe}',
              unit: 'PCS',
              icon: Icons.eco_rounded,
              color: const Color(0xFFEAB308), // Yellow
              cardWidth: cardWidth,
              isDark: isDark,
            ),
            _buildStatCard(
              title: t.pick('Total Rotten', 'Jumlah Rosak'),
              subtitle: t.pick('Spoiled Fruit', 'Buah Rosak'),
              value: '${metrics.totalRotten}',
              unit: 'PCS',
              icon: Icons.cancel_rounded,
              color: const Color(0xFFEF4444), // Red
              cardWidth: cardWidth,
              isDark: isDark,
            ),
            _buildStatCard(
              title: t.pick('Total Batches', 'Jumlah Batch'),
              subtitle: t.pick('Batch Count', 'Bilangan Batch'),
              value: '${metrics.totalBatches}',
              unit: 'Batch',
              icon: Icons.layers_rounded,
              color: const Color(0xFF8B5CF6), // Purple
              cardWidth: cardWidth,
              isDark: isDark,
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required String title,
    required String subtitle,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
    required double cardWidth,
    required bool isDark,
  }) {
    return Container(
      width: cardWidth,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : AppColors.adminBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.adminText,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 10,
              color: isDark ? Colors.white38 : AppColors.adminTextFaint,
            ),
          ),
        ],
      ),
    );
  }

  // ── Search & Filter Controls for Bahagian 2 ────────────────────────────────

  Widget _buildFilterControls(
      BuildContext context, bool isDark, List<InventoryModel> allItems, AppTranslations t) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : AppColors.adminBorder,
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          // Search Box
          SizedBox(
            width: 240,
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white : AppColors.adminText,
              ),
              decoration: InputDecoration(
                hintText: t.pick('Search Fruit Name / Batch ID...', 'Cari Nama Buah / Batch ID...'),
                hintStyle: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                ),
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 16),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF1E3527)
                    : const Color(0xFFF3F4F6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Fruit Filter
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E3527) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButton<String>(
              value: _selectedFruitFilter,
              dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
              underline: const SizedBox(),
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white : AppColors.adminText,
              ),
              items: [
                DropdownMenuItem(value: 'ALL', child: Text(t.pick('All Fruits', 'Semua Buah'))),
                const DropdownMenuItem(value: 'Pisang', child: Text('Pisang')),
                const DropdownMenuItem(value: 'Oren', child: Text('Oren')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedFruitFilter = val);
              },
            ),
          ),

          // Status Filter
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E3527) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButton<String>(
              value: _selectedStatusFilter,
              dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
              underline: const SizedBox(),
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white : AppColors.adminText,
              ),
              items: [
                DropdownMenuItem(value: 'ALL', child: Text(t.pick('All Statuses', 'Semua Status'))),
                DropdownMenuItem(value: 'Available', child: Text(t.translateStockStatus('Available'))),
                DropdownMenuItem(value: 'Low Stock', child: Text(t.translateStockStatus('Low Stock'))),
                DropdownMenuItem(
                    value: 'Out of Stock', child: Text(t.translateStockStatus('Out of Stock'))),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedStatusFilter = val);
              },
            ),
          ),

          // Date Range Filter
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
                initialDateRange: _selectedDateRange,
              );
              if (picked != null) {
                setState(() => _selectedDateRange = picked);
              }
            },
            icon: const Icon(Icons.date_range_rounded, size: 16),
            label: Text(
              _selectedDateRange == null
                  ? t.date
                  : '${DateFormat('dd/MM').format(_selectedDateRange!.start)} - ${DateFormat('dd/MM').format(_selectedDateRange!.end)}',
              style: const TextStyle(fontSize: 12),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              foregroundColor: isDark ? Colors.white : AppColors.adminText,
            ),
          ),
          if (_selectedDateRange != null)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 16),
              onPressed: () => setState(() => _selectedDateRange = null),
            ),

          // Sort Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E3527) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButton<InventorySortBy>(
              value: _sortBy,
              dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
              underline: const SizedBox(),
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white : AppColors.adminText,
              ),
              items: [
                DropdownMenuItem(
                  value: InventorySortBy.lastUpdatedDesc,
                  child: Text(t.pick('Latest (Updated)', 'Terkini (Kemaskini)')),
                ),
                DropdownMenuItem(
                  value: InventorySortBy.quantityDesc,
                  child: Text(t.pick('Quantity (High ➔ Low)', 'Kuantiti (Tinggi ➔ Rendah)')),
                ),
                DropdownMenuItem(
                  value: InventorySortBy.quantityAsc,
                  child: Text(t.pick('Quantity (Low ➔ High)', 'Kuantiti (Rendah ➔ Tinggi)')),
                ),
                DropdownMenuItem(
                  value: InventorySortBy.fruitAsc,
                  child: Text(t.pick('Fruit Name (A-Z)', 'Nama Buah (A-Z)')),
                ),
                DropdownMenuItem(
                  value: InventorySortBy.dateDesc,
                  child: Text(t.pick('Record Date', 'Tarikh Rekod')),
                ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _sortBy = val);
              },
            ),
          ),

          // Add Batch Button (Bahagian 2)
          ElevatedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => const InventoryFormDialog(),
              );
            },
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(t.pick('Add Batch', 'Tambah Batch')),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: isDark ? AppColors.mint : AppColors.forest,
              foregroundColor: isDark ? const Color(0xFF0D1B13) : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
          ),

          // Export Button (CSV / Excel)
          PopupMenuButton<String>(
            tooltip: t.pick('Export Inventory Data', 'Eksport Data Inventori'),
            onSelected: (format) => _handleExport(context, allItems, format, t),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'csv',
                child: Row(
                  children: [
                    const Icon(Icons.description_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text(t.pick('Export to CSV (.csv)', 'Eksport ke CSV (.csv)')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'xlsx',
                child: Row(
                  children: [
                    const Icon(Icons.table_chart_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text(t.pick('Export to Excel (.xlsx)', 'Eksport ke Excel (.xlsx)')),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E3527) : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : AppColors.adminBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _isExporting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.download_rounded,
                          size: 16,
                          color: isDark ? AppColors.mint : AppColors.forest,
                        ),
                  const SizedBox(width: 6),
                  Text(
                    t.export,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.adminText,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down_rounded, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Filter and Sort Pipeline for Bahagian 2 ───────────────────────────────

  List<InventoryModel> _applyFiltersAndSort(List<InventoryModel> items) {
    final search = _searchCtrl.text.trim().toLowerCase();

    var result = items.where((item) {
      if (search.isNotEmpty) {
        final matchFruit = item.fruit.toLowerCase().contains(search);
        final matchBatch = item.batchId.toLowerCase().contains(search);
        final matchLocation = item.location.toLowerCase().contains(search);
        if (!matchFruit && !matchBatch && !matchLocation) return false;
      }

      if (_selectedFruitFilter != 'ALL' &&
          item.fruit.toLowerCase() != _selectedFruitFilter.toLowerCase()) {
        return false;
      }

      if (_selectedStatusFilter != 'ALL' &&
          item.status.toLowerCase() != _selectedStatusFilter.toLowerCase()) {
        return false;
      }

      if (_selectedDateRange != null) {
        final date = item.date;
        final start = _selectedDateRange!.start;
        final end = _selectedDateRange!.end.add(const Duration(days: 1));
        if (date.isBefore(start) || date.isAfter(end)) return false;
      }

      return true;
    }).toList();

    switch (_sortBy) {
      case InventorySortBy.lastUpdatedDesc:
        result.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
        break;
      case InventorySortBy.lastUpdatedAsc:
        result.sort((a, b) => a.lastUpdated.compareTo(b.lastUpdated));
        break;
      case InventorySortBy.quantityDesc:
        result.sort((a, b) => b.totalQty.compareTo(a.totalQty));
        break;
      case InventorySortBy.quantityAsc:
        result.sort((a, b) => a.totalQty.compareTo(b.totalQty));
        break;
      case InventorySortBy.fruitAsc:
        result.sort((a, b) =>
            a.fruit.toLowerCase().compareTo(b.fruit.toLowerCase()));
        break;
      case InventorySortBy.dateDesc:
        result.sort((a, b) => b.date.compareTo(a.date));
        break;
    }

    return result;
  }

  // ── 13-Column Detailed Table (Bahagian 2) ─────────────────────────────────

  Widget _buildDetailedTable(
      BuildContext context, List<InventoryModel> items, bool isDark, AppTranslations t) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : AppColors.adminBorder,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 1280),
            child: DataTable(
              columnSpacing: 16,
              horizontalMargin: 18,
              headingRowHeight: 46,
              dataRowMinHeight: 52,
              dataRowMaxHeight: 58,
              headingRowColor: WidgetStateProperty.all(
                isDark ? const Color(0xFF192C21) : const Color(0xFFF9FAFB),
              ),
              columns: [
                const DataColumn(label: Text('ITEM', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                DataColumn(numeric: true, label: Text(t.pick('TOTAL QTY (PCS)', 'JUMLAH BIL (PCS)'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                DataColumn(numeric: true, label: Text(t.good.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF10B981)))),
                DataColumn(numeric: true, label: Text(t.ripe.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFF59E0B)))),
                DataColumn(numeric: true, label: Text(t.unripe.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFEAB308)))),
                DataColumn(numeric: true, label: Text(t.rotten.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFEF4444)))),
                DataColumn(label: Text(t.pick('DATE', 'TARIKH'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                const DataColumn(label: Text('BATCH ID', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                DataColumn(label: Text(t.pick('SUPPLIER', 'PEMBEKAL'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                DataColumn(label: Text(t.pick('LOCATION', 'LOKASI'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                DataColumn(label: Text(t.pick('STOCK STATUS', 'STATUS STOK'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                DataColumn(label: Text(t.pick('LAST UPDATED', 'DIKEMASKINI'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                DataColumn(label: Text(t.pick('ACTION', 'TINDAKAN'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
              ],
              rows: items.asMap().entries.map((entry) {
                final item = entry.value;
                final isEven = entry.key.isEven;
                return DataRow(
                  color: WidgetStateProperty.all(
                    isDark
                        ? (isEven ? const Color(0xFF14241B) : const Color(0xFF17291F))
                        : (isEven ? Colors.white : const Color(0xFFFAFAFA)),
                  ),
                  cells: [
                    // 1. ITEM
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _getFruitAvatar(item.fruit, isDark),
                          const SizedBox(width: 8),
                          Text(item.fruit, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                    ),
                    // 2. TOTAL BIL (PCS)
                    DataCell(Text('${item.totalQty}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
                    // 3. GOOD
                    DataCell(_buildQuantityBadge('${item.good}', const Color(0xFF10B981), isDark)),
                    // 4. RIPE
                    DataCell(_buildQuantityBadge('${item.ripe}', const Color(0xFFF59E0B), isDark)),
                    // 5. UNRIPE
                    DataCell(_buildQuantityBadge('${item.unripe}', const Color(0xFFEAB308), isDark)),
                    // 6. ROTTEN
                    DataCell(_buildQuantityBadge('${item.rotten}', const Color(0xFFEF4444), isDark)),
                    // 7. TARIKH
                    DataCell(Text(DateFormat('dd/MM/yyyy').format(item.date), style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : AppColors.adminText))),
                    // 8. BATCH ID
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E3527) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.batchId,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AppColors.adminText,
                          ),
                        ),
                      ),
                    ),
                    // 9. SUPPLIER
                    DataCell(
                      Text(
                        item.supplierName.isNotEmpty ? item.supplierName : t.pick('General', 'Umum'),
                        style: TextStyle(
                          fontSize: 12,
                          color: item.supplierName.isNotEmpty
                              ? (isDark ? Colors.white70 : AppColors.adminText)
                              : (isDark ? Colors.white38 : AppColors.adminTextFaint),
                        ),
                      ),
                    ),
                    // 10. LOCATION
                    DataCell(Text(item.location, style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : AppColors.adminTextMuted))),
                    // 11. STOCK STATUS
                    DataCell(_buildStockStatusBadge(item.status, isDark, t)),
                    // 12. LAST UPDATED
                    DataCell(Text(DateFormat('dd/MM/yyyy HH:mm').format(item.lastUpdated), style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : AppColors.adminTextFaint))),
                    // 13. ACTION
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            tooltip: t.pick('View Details', 'Lihat Terperinci'),
                            color: isDark ? AppColors.mint : AppColors.forest,
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => InventoryDetailsDialog(item: item),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            tooltip: t.pick('Update', 'Kemaskini'),
                            color: isDark ? Colors.white70 : AppColors.adminText,
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => InventoryFormDialog(existing: item),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            tooltip: t.delete,
                            color: const Color(0xFFEF4444),
                            onPressed: () => _confirmDelete(context, item, isDark, t),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  // ── Compact Mobile Card View for Bahagian 2 ───────────────────────────────

  Widget _buildCompactCard(
      BuildContext context, int index, InventoryModel item, bool isDark, AppTranslations t) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : AppColors.adminBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _getFruitAvatar(item.fruit, isDark),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.fruit, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(item.batchId, style: TextStyle(fontFamily: 'monospace', fontSize: 11, color: isDark ? Colors.white54 : AppColors.adminTextMuted)),
                    ],
                  ),
                ],
              ),
              _buildStockStatusBadge(item.status, isDark, t),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.pick('TOTAL QTY (PCS)', 'JUMLAH BIL (PCS)'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : AppColors.adminTextFaint)),
                  Text('${item.totalQty}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              Wrap(
                spacing: 6,
                children: [
                  _buildQuantityBadge('${item.good}', const Color(0xFF10B981), isDark, prefix: 'G: '),
                  _buildQuantityBadge('${item.ripe}', const Color(0xFFF59E0B), isDark, prefix: 'R: '),
                  _buildQuantityBadge('${item.unripe}', const Color(0xFFEAB308), isDark, prefix: 'U: '),
                  _buildQuantityBadge('${item.rotten}', const Color(0xFFEF4444), isDark, prefix: 'ROT: '),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${t.location}: ${item.location} • ${DateFormat('dd/MM/yyyy').format(item.date)}',
                style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : AppColors.adminTextMuted),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => InventoryDetailsDialog(item: item),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => InventoryFormDialog(existing: item),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    color: const Color(0xFFEF4444),
                    onPressed: () => _confirmDelete(context, item, isDark, t),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Helper Badges & Utilities ─────────────────────────────────────────────

  Widget _getFruitAvatar(String fruit, bool isDark) {
    Color bg;
    IconData icon;
    final lower = fruit.toLowerCase();
    if (lower.contains('pisang') || lower.contains('banana')) {
      bg = const Color(0xFFF59E0B);
      icon = Icons.eco_rounded;
    } else if (lower.contains('oren') || lower.contains('orange')) {
      bg = const Color(0xFFF97316);
      icon = Icons.circle_rounded;
    } else {
      bg = const Color(0xFF10B981);
      icon = Icons.spa_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: isDark ? 0.2 : 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: bg, size: 16),
    );
  }

  Widget _buildQuantityBadge(String count, Color color, bool isDark,
      {String prefix = ''}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        '$prefix$count',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStockStatusBadge(String status, bool isDark, AppTranslations t) {
    Color bg;
    Color fg;
    switch (status) {
      case 'Available':
        bg = const Color(0xFF10B981);
        fg = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46);
        break;
      case 'Low Stock':
        bg = const Color(0xFFF59E0B);
        fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
        break;
      default:
        bg = const Color(0xFFEF4444);
        fg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: isDark ? 0.2 : 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        t.translateStockStatus(status),
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, bool isCompletelyEmpty, AppTranslations t) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(48),
        child: Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: isDark ? Colors.white38 : Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              isCompletelyEmpty
                  ? t.pick('No inventory records in database', 'Tiada rekod inventori dalam pangkalan data')
                  : t.pick('No inventory records match the filter', 'Tiada rekod inventori yang sepadan dengan tapisan'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : AppColors.adminTextMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isCompletelyEmpty
                  ? t.pick('Click "Add Batch" to register new inventory.', 'Tekan butang "Tambah Batch" untuk mendaftar inventori baru.')
                  : t.pick('Please adjust your search or filter selections.', 'Sila laraskan carian atau pilihan tapisan anda.'),
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white38 : AppColors.adminTextFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, InventoryModel item, bool isDark, AppTranslations t) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Color(0xFFEF4444), size: 24),
            const SizedBox(width: 10),
            Text(
              t.pick('Delete Inventory Batch?', 'Padam Batch Inventori?'),
              style: TextStyle(
                color: isDark ? Colors.white : AppColors.adminText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.pick(
                'Are you sure you want to delete this inventory record?',
                'Adakah anda pasti mahu memadam rekod inventori ini?',
              ),
              style: TextStyle(
                color: isDark ? Colors.white70 : AppColors.adminText,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E3527)
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Item: ${item.fruit}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Batch ID: ${item.batchId}',
                      style: const TextStyle(fontFamily: 'monospace')),
                  Text('${t.pick('Total Quantity', 'Jumlah Kuantiti')}: ${item.totalQty} PCS'),
                  Text('${t.location}: ${item.location}'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              t.cancel,
              style: TextStyle(
                color: isDark ? Colors.white70 : AppColors.adminTextMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              try {
                await ref.read(inventoryRepoProvider).delete(item);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t.pick(
                        'Batch ${item.batchId} deleted successfully!',
                        'Batch ${item.batchId} berjaya dipadam!',
                      )),
                      backgroundColor: AppColors.forest,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t.pick('Failed to delete: $e', 'Gagal memadam: $e')),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: Text(t.pick('Yes, Delete', 'Ya, Padam')),
          ),
        ],
      ),
    );
  }

  // ── CSV & Excel Export Handler ────────────────────────────────────────────

  Future<void> _handleExport(
      BuildContext context, List<InventoryModel> allItems, String format, AppTranslations t) async {
    final filtered = _applyFiltersAndSort(allItems);
    if (filtered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.pick('No inventory data to export.', 'Tiada data inventori untuk dieksport.')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isExporting = true);
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());

    try {
      if (format == 'csv') {
        final fileName = 'agrograde_inventory_$timestamp.csv';
        final buffer = StringBuffer();
        buffer.writeln(
            '"ITEM","TOTAL BIL (PCS)","GOOD","RIPE","UNRIPE","ROTTEN","TARIKH","BATCH ID","SUPPLIER","LOCATION","STOCK STATUS","LAST UPDATED"');

        for (final item in filtered) {
          final fruit = item.fruit.replaceAll('"', '""');
          final total = item.totalQty;
          final good = item.good;
          final ripe = item.ripe;
          final unripe = item.unripe;
          final rotten = item.rotten;
          final tarikh = DateFormat('yyyy-MM-dd').format(item.date);
          final batchId = item.batchId.replaceAll('"', '""');
          final supplier = item.supplierName.replaceAll('"', '""');
          final location = item.location.replaceAll('"', '""');
          final status = item.status.replaceAll('"', '""');
          final lastUpdated =
              DateFormat('yyyy-MM-dd HH:mm:ss').format(item.lastUpdated);

          buffer.writeln(
              '"$fruit",$total,$good,$ripe,$unripe,$rotten,"$tarikh","$batchId","$supplier","$location","$status","$lastUpdated"');
        }

        final csvString = buffer.toString();
        final success = await FileSaver.saveCsv(csvString, fileName);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success
                  ? t.pick('CSV file "$fileName" exported successfully!', 'Fail CSV "$fileName" berjaya dieksport!')
                  : t.pick('Failed to export CSV file.', 'Gagal mengeksport fail CSV.')),
              backgroundColor: success ? AppColors.forest : AppColors.error,
            ),
          );
        }
      } else if (format == 'xlsx') {
        final fileName = 'agrograde_inventory_$timestamp.xlsx';
        final xlsio.Workbook workbook = xlsio.Workbook();
        final xlsio.Worksheet sheet = workbook.worksheets[0];
        sheet.name = 'Inventory';

        final headers = [
          'ITEM',
          'TOTAL BIL (PCS)',
          'GOOD',
          'RIPE',
          'UNRIPE',
          'ROTTEN',
          'TARIKH',
          'BATCH ID',
          'SUPPLIER',
          'LOCATION',
          'STOCK STATUS',
          'LAST UPDATED',
        ];

        for (int c = 0; c < headers.length; c++) {
          final cell = sheet.getRangeByIndex(1, c + 1);
          cell.setText(headers[c]);
          cell.cellStyle.bold = true;
        }

        for (int r = 0; r < filtered.length; r++) {
          final item = filtered[r];
          sheet.getRangeByIndex(r + 2, 1).setText(item.fruit);
          sheet.getRangeByIndex(r + 2, 2).setNumber(item.totalQty.toDouble());
          sheet.getRangeByIndex(r + 2, 3).setNumber(item.good.toDouble());
          sheet.getRangeByIndex(r + 2, 4).setNumber(item.ripe.toDouble());
          sheet.getRangeByIndex(r + 2, 5).setNumber(item.unripe.toDouble());
          sheet.getRangeByIndex(r + 2, 6).setNumber(item.rotten.toDouble());
          sheet
              .getRangeByIndex(r + 2, 7)
              .setText(DateFormat('yyyy-MM-dd').format(item.date));
          sheet.getRangeByIndex(r + 2, 8).setText(item.batchId);
          sheet.getRangeByIndex(r + 2, 9).setText(item.supplierName);
          sheet.getRangeByIndex(r + 2, 10).setText(item.location);
          sheet.getRangeByIndex(r + 2, 11).setText(item.status);
          sheet
              .getRangeByIndex(r + 2, 12)
              .setText(DateFormat('yyyy-MM-dd HH:mm:ss').format(item.lastUpdated));
        }

        final List<int> bytes = workbook.saveAsStream();
        workbook.dispose();

        final success = await FileSaver.saveBytes(
          bytes,
          fileName,
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success
                  ? t.pick('Excel file "$fileName" exported successfully!', 'Fail Excel "$fileName" berjaya dieksport!')
                  : t.pick('Failed to export Excel file.', 'Gagal mengeksport fail Excel.')),
              backgroundColor: success ? AppColors.forest : AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.pick('Export error: $e', 'Ralat eksport: $e')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }
}
