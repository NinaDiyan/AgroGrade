import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/models/inspection_model.dart';
import '../../../core/providers/inspection_providers.dart';
import '../../../core/providers/supplier_providers.dart';
import 'services/overview_metrics_service.dart';
import 'widgets/export_report_dialog.dart';
import 'widgets/export_history_dialog.dart';
import '../../../core/localization/translations.dart';

class ExecutiveOverviewScreen extends ConsumerStatefulWidget {
  const ExecutiveOverviewScreen({super.key});

  @override
  ConsumerState<ExecutiveOverviewScreen> createState() => _ExecutiveOverviewScreenState();
}

class _ExecutiveOverviewScreenState extends ConsumerState<ExecutiveOverviewScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Auto-purge legacy records from Firestore in background if present
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0.0);
      }
      ref.read(inspectionRepoProvider).purgeLegacyFruits();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      trackVisibility: true,
      thickness: 8,
      radius: const Radius.circular(4),
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _PageHeader(),
            const SizedBox(height: 20),
            _KpiCards(),
            const SizedBox(height: 20),
            const _FruitQualityBreakdownChart(),
            const SizedBox(height: 20),
            _ChartsRow(),
            const SizedBox(height: 20),
            _RecentInspectionsTable(),
          ],
        ),
      ),
    );
  }
}

class _PageHeader extends ConsumerWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);

    return LayoutBuilder(
        builder: (ctx, constraints) {
          final isNarrow = constraints.maxWidth < 780;
          final titleWidget = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.executiveOverview,
                  style: AppTextStyles.headlineMedium
                      .copyWith(color: isDark ? Colors.white : AppColors.adminText)),
              const SizedBox(height: 2),
              Text(
                  '${t.liveData} · ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: isDark ? Colors.white60 : AppColors.adminTextMuted)),
            ],
          );

          final actionsWidget = Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF143823) : AppColors.successLight,
                    borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                            color: isDark ? AppColors.mint : AppColors.success, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(t.liveData,
                        style: AppTextStyles.labelSmall
                            .copyWith(color: isDark ? AppColors.mint : const Color(0xFF065F46))),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go(AppRoutes.adminQuotation),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: isDark ? AppColors.mint : AppColors.forest),
                  foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  minimumSize: Size.zero,
                ),
                icon: const Icon(Icons.request_quote_rounded, size: 16),
                label: Text(t.quotation),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  debugPrint('[ExecutiveOverviewScreen] Action: "Export" button clicked. Opening ExportReportDialog.');
                  showDialog(
                    context: context,
                    builder: (context) => const ExportReportDialog(),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                  foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                  elevation: 2,
                  shadowColor: const Color(0x301B4332),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  minimumSize: Size.zero,
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: Text(t.export, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  debugPrint('[ExecutiveOverviewScreen] Action: "Export History" clicked. Opening ExportHistoryDialog.');
                  showDialog(
                    context: context,
                    builder: (context) => const ExportHistoryDialog(),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: isDark ? Colors.white24 : AppColors.adminBorder),
                  foregroundColor: isDark ? Colors.white : AppColors.adminText,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  minimumSize: Size.zero,
                ),
                icon: Icon(Icons.history_rounded, size: 16, color: isDark ? Colors.white70 : AppColors.adminTextMuted),
                label: Text(t.exportHistory),
              ),
            ],
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleWidget,
                const SizedBox(height: 12),
                actionsWidget,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              titleWidget,
              const SizedBox(width: 16),
              const Spacer(),
              Flexible(child: actionsWidget),
            ],
          );
        },
      );
  }
}

class _KpiCards extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspectionsAsync = ref.watch(allInspectionsProvider);
    final suppliersAsync = ref.watch(suppliersProvider);
    final t = ref.watch(translationsProvider);

    return inspectionsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('${t.pick('Error loading KPIs', 'Ralat memuatkan KPI')}: $err')),
      data: (items) {
        return suppliersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('${t.pick('Error loading suppliers', 'Ralat memuatkan pembekal')}: $err')),
          data: (suppliersList) {
            final metrics = ExecutiveOverviewMetrics.compute(
              rawInspections: items,
              rawSuppliers: suppliersList,
            );

            final now = DateTime.now();
            final todayStart = DateTime(now.year, now.month, now.day);
            final todayCount = items
                .where((i) => !i.timestamp.isBefore(todayStart))
                .length;

            return LayoutBuilder(
              builder: (_, c) {
                final cols = c.maxWidth > 1100
                    ? 5
                    : (c.maxWidth > 750 ? 3 : (c.maxWidth > 500 ? 2 : 1));
                final childAspectRatio = c.maxWidth > 1100
                    ? 1.45
                    : (c.maxWidth > 750 ? 1.6 : (c.maxWidth > 500 ? 2.0 : 2.1));

                return GridView.count(
                  crossAxisCount: cols,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: childAspectRatio,
                  children: [
                    _KpiCard(
                      t.dailyInspections,
                      NumberFormat('#,##0').format(todayCount),
                      t.liveSync,
                      true,
                      Icons.today_rounded,
                      const Color(0xFF0D9488),
                      const Color(0xFFCCFBF1),
                    ),
                    _KpiCard(
                      t.totalInspections,
                      NumberFormat('#,##0').format(metrics.totalInspections),
                      t.allTime,
                      true,
                      Icons.assignment_rounded,
                      AppColors.forest,
                      AppColors.mintLight,
                    ),
                    _KpiCard(
                      t.defectRate,
                      '${metrics.defectRate.toStringAsFixed(1)}%',
                      metrics.defectRate <= 5.0 ? t.optimalDefect : t.alertDefect,
                      metrics.defectRate <= 5.0,
                      Icons.warning_amber_rounded,
                      const Color(0xFFD97706),
                      const Color(0xFFFEF3C7),
                    ),
                    _KpiCard(
                      t.activeSuppliers,
                      '${metrics.activeSuppliers}',
                      '${metrics.activeSuppliers}/${metrics.totalSuppliers} ${t.activeStatus}',
                      metrics.activeSuppliers > 0,
                      Icons.local_shipping_rounded,
                      const Color(0xFF2563EB),
                      const Color(0xFFDBEAFE),
                    ),
                    _KpiCard(
                      t.revenueAtRisk,
                      metrics.formattedRevenueAtRisk,
                      metrics.revenueAtRisk == 0.0
                          ? 'RM0.00 ${t.riskWord}'
                          : '${metrics.totalInspectedValue > 0 ? (metrics.revenueAtRisk / metrics.totalInspectedValue * 100).toStringAsFixed(1) : '0'}% ${t.lossWord}',
                      metrics.revenueAtRisk == 0.0,
                      Icons.trending_down_rounded,
                      const Color(0xFFDC2626),
                      const Color(0xFFFEE2E2),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label, value, change;
  final bool positive;
  final IconData icon;
  final Color fg, bg;
  const _KpiCard(this.label, this.value, this.change, this.positive,
      this.icon, this.fg, this.bg);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
        padding: const EdgeInsets.all(14),
        decoration: AppDecorations.glossyCard(
          borderRadius: BorderRadius.circular(14),
          borderColor: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder,
          isDark: isDark,
          elevated: true,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isDark ? fg.withValues(alpha: 0.18) : bg,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: fg.withValues(alpha: 0.14),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: fg, size: 17),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: isDark
                        ? (positive ? AppColors.success.withValues(alpha: 0.2) : const Color(0xFFDC2626).withValues(alpha: 0.2))
                        : (positive ? AppColors.successLight : const Color(0xFFFEE2E2)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: positive
                          ? (isDark ? AppColors.mint.withValues(alpha: 0.3) : AppColors.success.withValues(alpha: 0.25))
                          : const Color(0xFFDC2626).withValues(alpha: 0.25),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    change,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? (positive ? AppColors.mint : const Color(0xFFF87171))
                          : (positive ? const Color(0xFF065F46) : const Color(0xFF991B1B)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppTextStyles.headlineMedium.copyWith(
                  color: isDark ? Colors.white : AppColors.adminText,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? Colors.white60 : AppColors.adminTextMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
  }
}

class _ChartsRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspectionsAsync = ref.watch(allInspectionsProvider);
    final suppliersAsync = ref.watch(suppliersProvider);
    final t = ref.watch(translationsProvider);

    return inspectionsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('${t.pick('Error loading charts', 'Ralat memuatkan carta')}: $err')),
      data: (items) {
        return suppliersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) =>
              Center(child: Text('${t.pick('Error loading suppliers', 'Ralat memuatkan pembekal')}: $err')),
          data: (suppliersList) {
            final metrics = ExecutiveOverviewMetrics.compute(
              rawInspections: items,
              rawSuppliers: suppliersList,
            );

            return LayoutBuilder(
              builder: (_, c) {
                final isWide = c.maxWidth > 800;
                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: _QualityDonut(metrics: metrics)),
                      const SizedBox(width: 14),
                      Expanded(flex: 3, child: _SupplierBar(metrics: metrics)),
                    ],
                  );
                }
                return Column(
                  children: [
                    _QualityDonut(metrics: metrics),
                    const SizedBox(height: 14),
                    _SupplierBar(metrics: metrics),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _QualityDonut extends ConsumerWidget {
  final ExecutiveOverviewMetrics metrics;
  const _QualityDonut({required this.metrics});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final legacyGood = metrics.goodCount;
    final ripe = metrics.ripeCount;
    final unripe = metrics.unripeCount;
    final rotten = metrics.rottenCount;
    final total = metrics.totalInspections;
    final totalGood = legacyGood + ripe + unripe;

    final totalGoodPct = total > 0 ? (totalGood / total * 100).toStringAsFixed(1) : '0.0';
    final ripePct = total > 0 ? (ripe / total * 100).toStringAsFixed(1) : '0.0';
    final unripePct = total > 0 ? (unripe / total * 100).toStringAsFixed(1) : '0.0';
    final rottenPct = total > 0 ? (rotten / total * 100).toStringAsFixed(1) : '0.0';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder,
        isDark: isDark,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.qualityDistribution,
              style: AppTextStyles.titleLarge.copyWith(color: isDark ? Colors.white : AppColors.adminText)),
          Text('${t.total}: $total ${t.units}',
              style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white60 : AppColors.adminTextMuted)),
          const SizedBox(height: 16),
          total == 0
              ? SizedBox(
                  height: 130,
                  child: Center(
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: isDark ? const Color(0xFF1E382B) : const Color(0xFFE5E7EB),
                            width: 14),
                      ),
                      child: Center(
                        child: Text(
                          t.noData,
                          style: AppTextStyles.labelSmall.copyWith(
                              color: isDark ? Colors.white38 : AppColors.adminTextFaint),
                        ),
                      ),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                t.pick('Quality Breakdown', 'Pecahan Kualiti'),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: 120,
                                height: 120,
                                child: PieChart(PieChartData(
                                  startDegreeOffset: -90,
                                  sections: [
                                    PieChartSectionData(
                                        value: legacyGood.toDouble(),
                                        color: AppColors.chartBlue,
                                        title: '',
                                        radius: 28),
                                    PieChartSectionData(
                                        value: ripe.toDouble(),
                                        color: AppColors.chartGreen,
                                        title: '',
                                        radius: 28),
                                    PieChartSectionData(
                                        value: unripe.toDouble(),
                                        color: AppColors.chartOrange,
                                        title: '',
                                        radius: 28),
                                    PieChartSectionData(
                                        value: rotten.toDouble(),
                                        color: AppColors.chartRed,
                                        title: '',
                                        radius: 28),
                                  ].where((s) => s.value > 0).toList(),
                                  centerSpaceRadius: 24,
                                  sectionsSpace: 2,
                                )),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                t.pick('Total Good vs Rotten', 'Jumlah Elok vs Rosak'),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: 120,
                                height: 120,
                                child: PieChart(PieChartData(
                                  startDegreeOffset: -90,
                                  sections: [
                                    PieChartSectionData(
                                        value: totalGood.toDouble(),
                                        color: AppColors.chartBlue,
                                        title: '',
                                        radius: 28),
                                    PieChartSectionData(
                                        value: rotten.toDouble(),
                                        color: AppColors.chartRed,
                                        title: '',
                                        radius: 28),
                                  ].where((s) => s.value > 0).toList(),
                                  centerSpaceRadius: 24,
                                  sectionsSpace: 2,
                                )),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          const SizedBox(height: 16),
          _Legend(t.pick('Total Good', 'Jumlah Elok'), AppColors.chartBlue, totalGood, '$totalGoodPct%', isSummary: true),
          Divider(height: 12, color: isDark ? Colors.white12 : AppColors.beigeBorder),
          _Legend(t.ripe, AppColors.chartGreen, ripe, '$ripePct%'),
          _Legend(t.unripe, AppColors.chartOrange, unripe, '$unripePct%'),
          _Legend(t.rotten, AppColors.chartRed, rotten, '$rottenPct%'),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;
  final int count;
  final String percentage;
  final bool isSummary;
  const _Legend(this.label, this.color, this.count, this.percentage, {this.isSummary = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
        padding: EdgeInsets.only(bottom: isSummary ? 4 : 6),
        child: Row(
          children: [
            Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 8),
            Expanded(
                child: Text(label,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isSummary
                          ? (isDark ? Colors.white : AppColors.adminText)
                          : (isDark ? Colors.white70 : AppColors.adminTextMuted),
                      fontWeight: isSummary ? FontWeight.w700 : null,
                    ))),
            Text('$count ($percentage)',
                style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white : AppColors.adminText,
                    fontWeight: isSummary ? FontWeight.w700 : FontWeight.w600)),
          ],
        ),
      );
  }
}

class _ColorDot extends StatelessWidget {
  final Color color;
  final String label;
  const _ColorDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 10,
              color: isDark ? Colors.white70 : AppColors.adminTextMuted,
            ),
          ),
        ],
      );
  }
}

class _SupplierBar extends ConsumerWidget {
  final ExecutiveOverviewMetrics metrics;
  const _SupplierBar({required this.metrics});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final suppliersData = metrics.supplierPerformances;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder,
        isDark: isDark,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.supplierPerformance,
                        style: AppTextStyles.titleLarge
                            .copyWith(color: isDark ? Colors.white : AppColors.adminText, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(t.goodVsDefectiveRate,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: isDark ? Colors.white60 : AppColors.adminTextMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ColorDot(color: AppColors.chartBlue, label: t.good),
                  const SizedBox(width: 8),
                  _ColorDot(color: AppColors.chartRed, label: t.defect),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (suppliersData.isEmpty)
            SizedBox(
              height: 200,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 40,
                      color: isDark ? Colors.white24 : AppColors.adminTextFaint.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t.noSupplierRecords,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: isDark ? Colors.white60 : AppColors.adminTextMuted),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 200,
              child: BarChart(BarChartData(
                barGroups: suppliersData
                    .asMap()
                    .entries
                    .map((e) => BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                                toY: e.value.goodRate,
                                color: AppColors.chartBlue,
                                width: 10,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4))),
                            BarChartRodData(
                                toY: e.value.defectRate,
                                color: AppColors.chartRed,
                                width: 10,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4))),
                          ],
                          barsSpace: 4,
                        ))
                    .toList(),
                gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 20,
                    getDrawingHorizontalLine: (_) => FlLine(
                        color: isDark ? Colors.white12 : AppColors.adminBorder, strokeWidth: 1)),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          getTitlesWidget: (v, _) => Text('${v.toInt()}%',
                              style: TextStyle(
                                  fontSize: 9,
                                  color: isDark ? Colors.white38 : AppColors.adminTextFaint)))),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    getTitlesWidget: (v, _) {
                      final idx = v.toInt();
                      if (idx < 0 || idx >= suppliersData.length) {
                        return const SizedBox.shrink();
                      }
                      final name = suppliersData[idx].supplierName;
                      final displayName = name.length > 9 ? '${name.substring(0, 8)}…' : name;
                      return Text(
                        displayName,
                        style: TextStyle(
                            fontSize: 9, color: isDark ? Colors.white70 : AppColors.adminTextMuted),
                        overflow: TextOverflow.ellipsis,
                      );
                    },
                  )),
                ),
                maxY: 100,
              )),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Fruit Quality Breakdown by Type (Real-Time Chart)
// ──────────────────────────────────────────────

class _FruitQualityBreakdownChart extends ConsumerWidget {
  const _FruitQualityBreakdownChart();

  static bool _isTargetFruit(String fruit) {
    final f = fruit.trim().toLowerCase();
    return f == 'pisang' || f == 'oren';
  }

  String _fruitEmoji(String fruit) {
    final lower = fruit.toLowerCase();
    if (lower.contains('pisang') || lower.contains('banana')) return '🍌';
    if (lower.contains('oren') || lower.contains('orange')) return '🍊';
    return '🍏';
  }

  void _confirmDeleteLegacyRecords(
    BuildContext context,
    WidgetRef ref,
    List<InspectionModel> legacyItems,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.read(translationsProvider);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF16251E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: Color(0xFFDC2626), size: 24),
            const SizedBox(width: 10),
            Text(
              t.pick('Delete Legacy Data?', 'Padam Data Legacy?'),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isDark ? Colors.white : AppColors.adminText,
              ),
            ),
          ],
        ),
        content: Text(
          t.pick(
            'Are you sure you want to delete ${legacyItems.length} legacy records (Mango, Papaya, Banana, Orange) from Firestore?\n\nThis action is permanent and the database will only keep valid Pisang and Oren records.',
            'Adakah anda pasti ingin memadamkan ${legacyItems.length} rekod lama (Mango, Papaya, Banana, Orange) daripada pangkalan data Firestore?\n\nTindakan ini kekal dan pangkalan data hanya akan mengekalkan data Pisang dan Oren yang sah.',
          ),
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white70 : AppColors.adminTextMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              t.cancel,
              style: TextStyle(color: isDark ? Colors.white60 : AppColors.adminTextMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final repo = ref.read(inspectionRepoProvider);
                await repo.deleteInspections(legacyItems);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t.pick(
                        'Successfully deleted ${legacyItems.length} legacy records. Database now only contains Pisang & Oren data!',
                        'Berjaya memadam ${legacyItems.length} rekod lama. Pangkalan data kini hanya mengandungi data Pisang & Oren!',
                      )),
                      backgroundColor: AppColors.forest,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t.pick('Error deleting records: $e', 'Ralat memadam rekod: $e')),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: Text(t.pick('Delete (${legacyItems.length} Records)', 'Padam (${legacyItems.length} Rekod)')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inspectionsAsync = ref.watch(allInspectionsProvider);
    final t = ref.watch(translationsProvider);

    return inspectionsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('${t.pick('Error loading fruit breakdown', 'Ralat memuatkan pecahan buah')}: $err')),
      data: (items) {
        // Kekalkan data Pisang dan Oren sahaja mengikut spesifikasi AgroGrade.
        // Asingkan data legacy (Mango, Papaya, Banana, Orange, dll.)
        final targetItems = items.where((item) => _isTargetFruit(item.fruit)).toList();
        final legacyItems = items.where((item) => !_isTargetFruit(item.fruit)).toList();

        // Aggregate statistics per fruit type (hanya untuk Pisang dan Oren)
        final Map<String, _FruitStat> statsMap = {};
        for (final item in targetItems) {
          final raw = item.fruit.trim().isEmpty ? 'Unknown' : item.fruit.trim();
          final fruitName = raw[0].toUpperCase() + raw.substring(1);
          final stat = statsMap.putIfAbsent(fruitName, () => _FruitStat(fruitName));
          stat.total++;
          switch (item.status) {
            case InspectionStatus.good:
              stat.good++;
              break;
            case InspectionStatus.ripe:
              stat.ripe++;
              break;
            case InspectionStatus.unripe:
              stat.unripe++;
              break;
            case InspectionStatus.rotten:
              stat.rotten++;
              break;
          }
        }

        final fruitList = statsMap.values.toList()
          ..sort((a, b) => b.total.compareTo(a.total));

        // Find max single bar value for dynamic Y-axis scaling
        int maxVal = 0;
        for (final f in fruitList) {
          maxVal = math.max(maxVal, math.max(math.max(f.good, f.ripe), math.max(f.unripe, f.rotten)));
        }
        final double maxY = maxVal > 0 ? (maxVal * 1.25).ceilToDouble() : 5;
        final double yInterval = maxY > 20 ? 5 : (maxY > 8 ? 2 : 1);

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: AppDecorations.glossyCard(
            borderRadius: BorderRadius.circular(16),
            borderColor: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder,
            isDark: isDark,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Responsive Header
              LayoutBuilder(
                builder: (ctx, hConstraints) {
                  final isNarrowHeader = hConstraints.maxWidth < 620;
                  final titleCol = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            t.fruitQualityBreakdown,
                            style: AppTextStyles.titleLarge.copyWith(
                              color: isDark ? Colors.white : AppColors.adminText,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF143823) : AppColors.successLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              t.liveSync,
                              style: AppTextStyles.labelSmall.copyWith(
                                fontSize: 10,
                                color: isDark ? AppColors.mint : const Color(0xFF065F46),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.fruitQualityBreakdownSubtitle,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? Colors.white60 : AppColors.adminTextMuted,
                        ),
                      ),
                    ],
                  );

                  final dots = Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _ColorDot(color: AppColors.chartBlue, label: t.good),
                      _ColorDot(color: AppColors.chartGreen, label: t.ripe),
                      _ColorDot(color: AppColors.chartOrange, label: t.unripe),
                      _ColorDot(color: AppColors.chartRed, label: t.rotten),
                    ],
                  );

                  if (isNarrowHeader) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        titleCol,
                        const SizedBox(height: 10),
                        dots,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: titleCol),
                      const SizedBox(width: 8),
                      dots,
                    ],
                  );
                },
              ),

              // Legacy Data Detected Banner & Purge Button
              if (legacyItems.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2E1A1A) : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cleaning_services_rounded, color: Color(0xFFEF4444), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t.pick(
                            'Detected ${legacyItems.length} legacy records (Mango, Papaya, Banana, Orange) in database.',
                            'Dikesan ${legacyItems.length} rekod lama (Mango, Papaya, Banana, Orange) dalam database.',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.delete_sweep_rounded, size: 15),
                        label: Text(t.deleteTheseRecords),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => _confirmDeleteLegacyRecords(context, ref, legacyItems),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),

              if (fruitList.isEmpty)
                SizedBox(
                  height: 180,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bar_chart_rounded,
                          size: 40,
                          color: isDark ? Colors.white24 : AppColors.adminTextFaint.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.noFruitRecords,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark ? Colors.white60 : AppColors.adminTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (ctx, constraints) {
                    final isWide = constraints.maxWidth > 850;
                    final chartWidget = SizedBox(
                      height: 220,
                      child: BarChart(
                        BarChartData(
                          maxY: maxY,
                          barGroups: fruitList.asMap().entries.map((e) {
                            final idx = e.key;
                            final stat = e.value;
                            return BarChartGroupData(
                              x: idx,
                              barsSpace: 4,
                              barRods: [
                                BarChartRodData(
                                  toY: stat.good.toDouble(),
                                  color: AppColors.chartBlue,
                                  width: 9,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                ),
                                BarChartRodData(
                                  toY: stat.ripe.toDouble(),
                                  color: AppColors.chartGreen,
                                  width: 9,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                ),
                                BarChartRodData(
                                  toY: stat.unripe.toDouble(),
                                  color: AppColors.chartOrange,
                                  width: 9,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                ),
                                BarChartRodData(
                                  toY: stat.rotten.toDouble(),
                                  color: AppColors.chartRed,
                                  width: 9,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                ),
                              ],
                            );
                          }).toList(),
                          gridData: FlGridData(
                            drawVerticalLine: false,
                            horizontalInterval: yInterval,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: isDark ? Colors.white12 : AppColors.adminBorder,
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                interval: yInterval,
                                getTitlesWidget: (v, _) => Text(
                                  '${v.toInt()}',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                                  ),
                                ),
                              ),
                            ),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 32,
                                getTitlesWidget: (v, _) {
                                  final idx = v.toInt();
                                  if (idx < 0 || idx >= fruitList.length) return const SizedBox.shrink();
                                  final stat = fruitList[idx];
                                  final emoji = _fruitEmoji(stat.name);
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      '$emoji ${stat.name}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                final fruit = fruitList[groupIndex];
                                final String statusName;
                                switch (rodIndex) {
                                  case 0:
                                    statusName = t.good;
                                    break;
                                  case 1:
                                    statusName = t.ripe;
                                    break;
                                  case 2:
                                    statusName = t.unripe;
                                    break;
                                  default:
                                    statusName = t.rotten;
                                    break;
                                }
                                return BarTooltipItem(
                                  '${fruit.name}\n$statusName: ${rod.toY.toInt()}',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    );

                    final cardsWidget = Column(
                      children: fruitList.map((stat) {
                        final emoji = _fruitEmoji(stat.name);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF14241B) : AppColors.adminSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.adminBorder,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(emoji, style: const TextStyle(fontSize: 16)),
                                  const SizedBox(width: 8),
                                  Text(
                                    stat.name,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : AppColors.adminText,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.mintLight,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${stat.total} ${t.units}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? AppColors.mint : AppColors.forest,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // Segmented proportional bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: SizedBox(
                                  height: 6,
                                  child: Row(
                                    children: [
                                      if (stat.good > 0)
                                        Expanded(
                                          flex: stat.good,
                                          child: Container(color: AppColors.chartBlue),
                                        ),
                                      if (stat.ripe > 0)
                                        Expanded(
                                          flex: stat.ripe,
                                          child: Container(color: AppColors.chartGreen),
                                        ),
                                      if (stat.unripe > 0)
                                        Expanded(
                                          flex: stat.unripe,
                                          child: Container(color: AppColors.chartOrange),
                                        ),
                                      if (stat.rotten > 0)
                                        Expanded(
                                          flex: stat.rotten,
                                          child: Container(color: AppColors.chartRed),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Chips
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _fruitMiniChip(t.good, stat.good, AppColors.chartBlue, isDark),
                                  _fruitMiniChip(t.ripe, stat.ripe, AppColors.chartGreen, isDark),
                                  _fruitMiniChip(t.unripe, stat.unripe, AppColors.chartOrange, isDark),
                                  _fruitMiniChip(t.rotten, stat.rotten, AppColors.chartRed, isDark),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: chartWidget),
                          const SizedBox(width: 20),
                          Expanded(flex: 2, child: cardsWidget),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        chartWidget,
                        const SizedBox(height: 18),
                        cardsWidget,
                      ],
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _fruitMiniChip(String label, int count, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 0.8),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _FruitStat {
  final String name;
  int total = 0;
  int good = 0;
  int ripe = 0;
  int unripe = 0;
  int rotten = 0;

  _FruitStat(this.name);
}

class _RecentInspectionsTable extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inspectionsAsync = ref.watch(allInspectionsProvider);
    final t = ref.watch(translationsProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: isDark ? Colors.white.withValues(alpha: 0.1) : AppColors.beigeBorder,
        isDark: isDark,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.recentInspectionActivity,
                  style: AppTextStyles.titleLarge.copyWith(color: isDark ? Colors.white : AppColors.adminText),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => _showAllInspectionsDialog(context, ref),
                child: Text(
                  t.viewAll,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? AppColors.mint : AppColors.forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          inspectionsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('${t.pick('Error loading inspections', 'Ralat memuatkan pemeriksaan')}: $err')),
            data: (items) {
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      t.noInspectionRecords,
                      style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
                    ),
                  ),
                );
              }
              final list = items.take(5).toList();
              return Column(
                children:
                    list.map((row) => _TableRow(inspection: row)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TableRow extends ConsumerWidget {
  final InspectionModel inspection;
  const _TableRow({required this.inspection});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final ok = inspection.isGood;
    final shortId = inspection.id.substring(
        0,
        inspection.id.length > 8 ? 8 : inspection.id.length).toUpperCase();

    final isCompact = MediaQuery.of(context).size.width < 600;

    return InkWell(
      onTap: () => _showAuditDetailDialog(context, inspection, t),
      borderRadius: BorderRadius.circular(8),
      child: isCompact
          ? _buildCompactRow(context, shortId, ok, isDark, t)
          : _buildWideRow(context, shortId, ok, isDark, t),
    );
  }

  Widget _buildCompactRow(BuildContext context, String shortId, bool ok, bool isDark, AppTranslations t) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: isDark ? Colors.white12 : AppColors.beigeBorder))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        inspection.fruit,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark ? Colors.white : AppColors.adminText,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      shortId,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  inspection.supplierName,
                  style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Builder(
            builder: (context) {
              final badgeColors = _inspectionStatusBadgeColors(inspection.status);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColors.bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  t.translateGrade(inspection.statusLabel),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: badgeColors.fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWideRow(BuildContext context, String shortId, bool ok, bool isDark, AppTranslations t) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: isDark ? Colors.white12 : AppColors.beigeBorder))),
      child: Row(
        children: [
          Text(shortId,
              style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                  fontFamily: 'monospace')),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              inspection.fruit,
              style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              inspection.supplierName,
              style: AppTextStyles.bodySmall.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Builder(
            builder: (context) {
              final badgeColors = _inspectionStatusBadgeColors(inspection.status);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColors.bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  t.translateGrade(inspection.statusLabel),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: badgeColors.fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Helpers for dialogs and widgets ─────────────────────────────────────────

({Color bg, Color fg}) _inspectionStatusBadgeColors(InspectionStatus status) {
  switch (status) {
    case InspectionStatus.rotten:
      return (bg: const Color(0xFFB23A3A), fg: Colors.white);
    case InspectionStatus.ripe:
      return (bg: const Color(0xFFFACC15), fg: const Color(0xFF422006));
    case InspectionStatus.unripe:
      return (bg: const Color(0xFF15803D), fg: Colors.white);
    case InspectionStatus.good:
      return (bg: const Color(0xFF0284C7), fg: Colors.white);
  }
}

void _showAuditDetailDialog(BuildContext context, InspectionModel inspection, AppTranslations t) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final ok = inspection.isGood;
  final shortId = inspection.id.substring(
      0,
      inspection.id.length > 8 ? 8 : inspection.id.length).toUpperCase();

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDark ? BorderSide(color: AppColors.mint.withValues(alpha: 0.2)) : BorderSide.none,
      ),
      title: Row(
        children: [
          Icon(Icons.assignment_turned_in_outlined, color: isDark ? AppColors.mint : AppColors.forest),
          const SizedBox(width: 10),
          Text('${t.pick('Inspection Audit', 'Audit Pemeriksaan')}: $shortId',
              style: AppTextStyles.titleLarge.copyWith(color: isDark ? Colors.white : AppColors.adminText)),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (inspection.imageUrl != null && inspection.imageUrl!.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 240,
                    width: double.infinity,
                    child: _buildSafeImage(
                      inspection.imageUrl!,
                      ok: ok,
                      isDark: isDark,
                      fit: BoxFit.cover,
                      placeholderSize: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              _auditRow(t.pick('Inspector', 'Pemeriksa'), inspection.staffName.isEmpty ? t.pick('Unknown Staff', 'Staf Tidak Diketahui') : inspection.staffName, Icons.person_outline_rounded, isDark: isDark),
              _auditRow(t.pick('Fruit', 'Buah'), inspection.fruit, Icons.restaurant_menu_rounded, isDark: isDark),
              _auditRow(t.supplier, inspection.supplierName.isEmpty ? t.pick('Unknown Supplier', 'Pembekal Tidak Diketahui') : inspection.supplierName, Icons.local_shipping_outlined, isDark: isDark),
              _auditRow(t.pick('AI Confidence', 'Keyakinan AI'), '${(inspection.aiConfidence * 100).toStringAsFixed(1)}%', Icons.psychology_outlined, isDark: isDark),
              _auditRow(t.status, t.translateGrade(inspection.statusLabel), Icons.check_circle_outline_rounded,
                  isDark: isDark,
                  valueColor: ok
                      ? (isDark ? AppColors.mint : const Color(0xFF059669))
                      : const Color(0xFFDC2626)),
              _auditRow(t.date, DateFormat('MMMM d, yyyy · h:mm a').format(inspection.timestamp), Icons.calendar_today_outlined, isDark: isDark),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.close, style: TextStyle(color: isDark ? AppColors.mint : AppColors.forest, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

void _showAllInspectionsDialog(BuildContext context, WidgetRef ref) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final t = ref.read(translationsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: isDark ? const Color(0xFF14241B) : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDark ? BorderSide(color: AppColors.mint.withValues(alpha: 0.2)) : BorderSide.none,
      ),
      title: Row(
        children: [
          Icon(Icons.assignment_rounded, color: isDark ? AppColors.mint : AppColors.forest),
          const SizedBox(width: 10),
          Text(t.pick('All Inspection Records', 'Semua Rekod Pemeriksaan'),
              style: AppTextStyles.titleLarge.copyWith(color: isDark ? Colors.white : AppColors.adminText)),
        ],
      ),
      content: SizedBox(
        width: 600,
        height: 500,
        child: Consumer(
          builder: (context, ref, child) {
            final inspectionsAsync = ref.watch(allInspectionsProvider);
            final tLive = ref.watch(translationsProvider);
            return inspectionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('${tLive.pick('Error', 'Ralat')}: $err', style: TextStyle(color: isDark ? Colors.white70 : null))),
              data: (items) {
                if (items.isEmpty) {
                  return Center(child: Text(tLive.pick('No inspections recorded yet.', 'Tiada pemeriksaan direkodkan lagi.'), style: TextStyle(color: isDark ? Colors.white70 : null)));
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: isDark ? Colors.white12 : AppColors.adminBorder),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final badgeColors = _inspectionStatusBadgeColors(item.status);
                    return ListTile(
                      title: Text(item.fruit, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.adminText)),
                      subtitle: Text('${item.supplierName} · ${tLive.pick('by', 'oleh')} ${item.staffName}', style: TextStyle(color: isDark ? Colors.white70 : AppColors.adminTextMuted)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: badgeColors.bg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              tLive.translateGrade(item.statusLabel),
                              style: TextStyle(
                                color: badgeColors.fg,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.chevron_right_rounded, size: 16, color: isDark ? Colors.white60 : null),
                        ],
                      ),
                      onTap: () {
                        // Close history list dialog first
                        Navigator.pop(context);
                        // Open detail dialog
                        _showAuditDetailDialog(context, item, tLive);
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.close, style: TextStyle(color: isDark ? AppColors.mint : AppColors.forest, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

Widget _auditRow(String label, String value, IconData icon, {Color? valueColor, bool isDark = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, size: 18, color: isDark ? Colors.white60 : AppColors.adminTextMuted),
        const SizedBox(width: 10),
        Text(label, style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white70 : AppColors.adminTextMuted)),
        const Spacer(),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTextStyles.bodyMedium.copyWith(
              color: valueColor ?? (isDark ? Colors.white : AppColors.adminText),
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

Widget _buildSafeImage(String path, {required bool ok, BoxFit fit = BoxFit.cover, double? placeholderSize, bool isDark = false}) {
  if (path.startsWith('data:image')) {
    try {
      final base64Str = path.split(',').last;
      final bytes = base64Decode(base64Str);
      return Image.memory(
        bytes,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _imagePlaceholderStub(ok, size: placeholderSize, isDark: isDark),
      );
    } catch (e) {
      return _imagePlaceholderStub(ok, size: placeholderSize, isDark: isDark);
    }
  }
  if (path.startsWith('http') || path.startsWith('blob:')) {
    return Image.network(
      path,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => _imagePlaceholderStub(ok, size: placeholderSize, isDark: isDark),
    );
  }
  if (kIsWeb) {
    return _imagePlaceholderStub(ok, size: placeholderSize, isDark: isDark);
  }
  return _imagePlaceholderStub(ok, size: placeholderSize, isDark: isDark);
}

Widget _imagePlaceholderStub(bool ok, {double? size, bool isDark = false}) {
  return Container(
    color: isDark ? const Color(0xFF1A2E24) : const Color(0xFFF3F4F6),
    child: Center(
      child: Icon(
        ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
        color: ok
            ? (isDark ? AppColors.mint.withValues(alpha: 0.4) : AppColors.forest.withValues(alpha: 0.3))
            : const Color(0xFFB23A3A).withValues(alpha: 0.3),
        size: size ?? 24,
      ),
    ),
  );
}
