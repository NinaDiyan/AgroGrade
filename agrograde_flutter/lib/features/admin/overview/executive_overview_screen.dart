import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/inspection_model.dart';
import '../../../core/providers/inspection_providers.dart';
import '../../../core/providers/supplier_providers.dart';

class ExecutiveOverviewScreen extends StatelessWidget {
  const ExecutiveOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PageHeader(),
            const SizedBox(height: 20),
            _KpiCards(),
            const SizedBox(height: 20),
            _ChartsRow(),
            const SizedBox(height: 20),
            _RecentInspectionsTable(),
          ],
        ),
      );
}

class _PageHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (ctx, constraints) {
          final isNarrow = constraints.maxWidth < 600;
          final titleWidget = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Executive Overview',
                  style: AppTextStyles.headlineMedium
                      .copyWith(color: AppColors.adminText)),
              const SizedBox(height: 2),
              Text(
                  'Live data · ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.adminTextMuted)),
            ],
          );

          final actionsWidget = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                            color: AppColors.success, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text('Live Data',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: const Color(0xFF065F46))),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  minimumSize: Size.zero,
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Export'),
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
            children: [
              titleWidget,
              const Spacer(),
              actionsWidget,
            ],
          );
        },
      );
}

class _KpiCards extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspectionsAsync = ref.watch(allInspectionsProvider);
    final suppliersAsync = ref.watch(suppliersProvider);

    return inspectionsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error loading KPIs: $err')),
      data: (items) {
        final total = items.length;
        final defective = items.where((i) => !i.isGood).length;
        final defRate = total == 0 ? 0.0 : (defective / total * 100);

        return suppliersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error loading suppliers: $err')),
          data: (suppliersList) {
            final suppliers = suppliersList.where((s) => s.isActive).length;
            return LayoutBuilder(
              builder: (_, c) {
                final cols = c.maxWidth > 900
                    ? 4
                    : (c.maxWidth > 550 ? 2 : 1);
                final childAspectRatio = c.maxWidth > 900
                    ? 1.6
                    : (c.maxWidth > 550 ? 2.0 : 2.1);

                return GridView.count(
                  crossAxisCount: cols,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: childAspectRatio,
                  children: [
                    _KpiCard('Total Inspections', '$total', '+8.2%', true,
                        Icons.assignment_rounded, AppColors.forest, AppColors.mintLight),
                    _KpiCard('Defect Rate', '${defRate.toStringAsFixed(1)}%',
                        '-1.1%', true, Icons.warning_amber_rounded,
                        const Color(0xFFD97706), const Color(0xFFFEF3C7)),
                    _KpiCard('Active Suppliers', '$suppliers', '+3', true,
                        Icons.local_shipping_rounded, const Color(0xFF2563EB),
                        const Color(0xFFDBEAFE)),
                    _KpiCard('Revenue at Risk', '\$24,560', '+\$3,200', false,
                        Icons.trending_down_rounded, const Color(0xFFDC2626),
                        const Color(0xFFFEE2E2)),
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
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.adminBorder)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      color: bg, borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, color: fg, size: 16),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: positive ? AppColors.successLight : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(change,
                      style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 10,
                          color: positive
                              ? const Color(0xFF065F46)
                              : const Color(0xFF991B1B))),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: AppTextStyles.headlineMedium
                      .copyWith(color: AppColors.adminText, fontSize: 22, height: 1.1)),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.adminTextMuted, fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      );
}

class _ChartsRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspectionsAsync = ref.watch(allInspectionsProvider);

    return inspectionsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error loading charts: $err')),
      data: (items) {
        return LayoutBuilder(
          builder: (_, c) {
            final isWide = c.maxWidth > 800;
            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: _QualityDonut(items: items)),
                  const SizedBox(width: 14),
                  Expanded(flex: 3, child: _SupplierBar()),
                ],
              );
            }
            return Column(
              children: [
                _QualityDonut(items: items),
                const SizedBox(height: 14),
                _SupplierBar(),
              ],
            );
          },
        );
      },
    );
  }
}

class _QualityDonut extends StatelessWidget {
  final List<InspectionModel> items;
  const _QualityDonut({required this.items});

  @override
  Widget build(BuildContext context) {
    final good =
        items.where((i) => i.status == InspectionStatus.good).length;
    final minor =
        items.where((i) => i.status == InspectionStatus.minorDefect).length;
    final def =
        items.where((i) => i.status == InspectionStatus.defective).length;
    final rej =
        items.where((i) => i.status == InspectionStatus.rejected).length;
    final total = items.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.adminBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quality Distribution',
              style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
          Text('Total: $total units',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted)),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: PieChart(PieChartData(
              sections: [
                PieChartSectionData(
                    value: good.toDouble(),
                    color: AppColors.chartBlue,
                    title: '',
                    radius: 55),
                PieChartSectionData(
                    value: minor.toDouble(),
                    color: AppColors.chartGreen,
                    title: '',
                    radius: 55),
                PieChartSectionData(
                    value: def.toDouble(),
                    color: AppColors.chartOrange,
                    title: '',
                    radius: 55),
                PieChartSectionData(
                    value: rej.toDouble(),
                    color: AppColors.chartRed,
                    title: '',
                    radius: 55),
              ].where((s) => s.value > 0).toList(),
              centerSpaceRadius: 40,
              sectionsSpace: 2,
            )),
          ),
          const SizedBox(height: 16),
          _Legend('Good', AppColors.chartBlue, good),
          _Legend('Minor Defect', AppColors.chartGreen, minor),
          _Legend('Defective', AppColors.chartOrange, def),
          _Legend('Rejected', AppColors.chartRed, rej),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;
  final int count;
  const _Legend(this.label, this.color, this.count);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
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
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.adminTextMuted))),
            Text('$count',
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.adminText, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _SupplierBar extends StatelessWidget {
  final _mockSuppliers = const [
    ['GreenValley', 94.0, 6.0],
    ['SunHarvest', 88.0, 12.0],
    ['TropiFresh', 91.0, 9.0],
    ['OrchardPro', 97.0, 3.0],
    ['NaturaPick', 82.0, 18.0],
  ];

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.adminBorder)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Supplier Performance',
                          style: AppTextStyles.titleLarge
                              .copyWith(color: AppColors.adminText, fontSize: 16)),
                      Text('Good vs. Defective rate (%)',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.adminTextMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                      border: Border.all(color: AppColors.adminBorder),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text('Last 30 Days',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.adminTextMuted)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: BarChart(BarChartData(
                barGroups: _mockSuppliers
                    .asMap()
                    .entries
                    .map((e) => BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                                toY: (e.value[1] as double),
                                color: AppColors.chartBlue,
                                width: 10,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4))),
                            BarChartRodData(
                                toY: (e.value[2] as double),
                                color: AppColors.chartOrange,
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
                        color: AppColors.adminBorder, strokeWidth: 1)),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          getTitlesWidget: (v, _) => Text('${v.toInt()}%',
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.adminTextFaint)))),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    getTitlesWidget: (v, _) => Text(
                      _mockSuppliers[v.toInt()][0] as String,
                      style: const TextStyle(
                          fontSize: 9, color: AppColors.adminTextMuted),
                    ),
                  )),
                ),
                maxY: 100,
              )),
            ),
          ],
        ),
      );
}

class _RecentInspectionsTable extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inspectionsAsync = ref.watch(allInspectionsProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.adminBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent Inspection Activity',
                  style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  inspectionsAsync.whenData((items) {
                    showDialog(
                      context: context,
                      builder: (context) => _AllInspectionsDialog(inspections: items),
                    );
                  });
                },
                child: Text(
                  'View All →',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          inspectionsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error loading inspections: $err')),
            data: (items) {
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

class _TableRow extends StatelessWidget {
  final InspectionModel inspection;
  const _TableRow({required this.inspection});

  void _showAuditDetail(BuildContext context, InspectionModel inspection) {
    showDialog(
      context: context,
      builder: (context) => _InspectionDetailDialog(inspection: inspection),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ok = inspection.isGood;
    final shortId = inspection.id.substring(
        0,
        inspection.id.length > 8 ? 8 : inspection.id.length).toUpperCase();

    final isCompact = MediaQuery.of(context).size.width < 600;

    Widget content;
    if (isCompact) {
      content = Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFF9FAFB)))),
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
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        shortId,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.adminTextFaint,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    inspection.supplierName,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.adminBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    inspection.gradeLabel,
                    style: AppTextStyles.labelSmall.copyWith(color: AppColors.adminText, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: ok ? const Color(0xFFDBEAFE) : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    inspection.statusLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: ok ? const Color(0xFF1E40AF) : const Color(0xFF991B1B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    } else {
      content = Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFF9FAFB)))),
        child: Row(
          children: [
            Text(shortId,
                style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.adminTextFaint,
                    fontFamily: 'monospace')),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Text(
                inspection.fruit,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(
                inspection.supplierName,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                  color: AppColors.adminBg,
                  borderRadius: BorderRadius.circular(6)),
              child: Center(
                  child: Text(inspection.gradeLabel,
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppColors.adminText))),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ok ? const Color(0xFFDBEAFE) : const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(inspection.statusLabel,
                  style: AppTextStyles.labelSmall.copyWith(
                      color: ok ? const Color(0xFF1E40AF) : const Color(0xFF991B1B))),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: () => _showAuditDetail(context, inspection),
      borderRadius: BorderRadius.circular(8),
      hoverColor: AppColors.adminBg,
      child: content,
    );
  }
}

class _AllInspectionsDialog extends StatelessWidget {
  final List<InspectionModel> inspections;
  const _AllInspectionsDialog({required this.inspections});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: 600,
        height: 600,
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              color: AppColors.adminBg,
              child: Row(
                children: [
                  const Icon(Icons.history_outlined, color: AppColors.forest, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'All Historical Inspections',
                          style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText),
                        ),
                        Text(
                          'Total of ${inspections.length} audit records found',
                          style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 22, color: AppColors.adminTextMuted),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: inspections.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off_outlined, size: 48, color: AppColors.adminTextFaint.withValues(alpha: 0.5)),
                          const SizedBox(height: 12),
                          Text('No inspection records found', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminTextMuted)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      itemCount: inspections.length,
                      itemBuilder: (context, index) {
                        final item = inspections[index];
                        return _TableRow(inspection: item);
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFFAFAFA),
                border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Close', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.forest, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InspectionDetailDialog extends StatelessWidget {
  final InspectionModel inspection;
  const _InspectionDetailDialog({required this.inspection});

  @override
  Widget build(BuildContext context) {
    final ok = inspection.isGood;
    final timestampStr = DateFormat('MMM d, yyyy · h:mm a').format(inspection.timestamp);
    final confidencePct = (inspection.aiConfidence * 100).toStringAsFixed(1);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: 440,
        color: Colors.white,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                color: AppColors.adminBg,
                child: Row(
                  children: [
                    const Icon(Icons.analytics_outlined, color: AppColors.forest, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Inspection Audit Detail',
                        style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminText),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20, color: AppColors.adminTextMuted),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              if (inspection.imageUrl != null && inspection.imageUrl!.isNotEmpty)
                Image.network(
                  inspection.imageUrl!,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _imagePlaceholder(),
                )
              else
                _imagePlaceholder(),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _detailRow('Document ID', inspection.id, isCode: true),
                    const Divider(height: 20),
                    _detailRow('Inspector', '${inspection.staffName} (${inspection.staffId.substring(0, inspection.staffId.length > 6 ? 6 : inspection.staffId.length).toUpperCase()})'),
                    const Divider(height: 20),
                    _detailRow('Supplier', inspection.supplierName),
                    const Divider(height: 20),
                    _detailRow('Produce Type', inspection.fruit),
                    const Divider(height: 20),
                    _detailRow(
                      'Quality Status',
                      inspection.statusLabel,
                      badgeColor: ok ? const Color(0xFFDBEAFE) : const Color(0xFFFEE2E2),
                      badgeTextColor: ok ? const Color(0xFF1E40AF) : const Color(0xFF991B1B),
                    ),
                    const Divider(height: 20),
                    _detailRow(
                      'Assigned Grade',
                      inspection.gradeLabel,
                      badgeColor: AppColors.adminBg,
                      badgeTextColor: AppColors.adminText,
                    ),
                    const Divider(height: 20),
                    _detailRow(
                      'AI Confidence',
                      '$confidencePct%',
                      widget: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$confidencePct%', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 60,
                            height: 6,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: inspection.aiConfidence,
                                backgroundColor: const Color(0xFFE5E7EB),
                                color: inspection.aiConfidence > 0.85 ? Colors.green : Colors.orange,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 20),
                    _detailRow('Timestamp', timestampStr),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Close Audit View'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
        height: 180,
        color: const Color(0xFFF3F4F6),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.image_not_supported_outlined, size: 36, color: AppColors.adminTextFaint.withValues(alpha: 0.5)),
              const SizedBox(height: 8),
              Text(
                'No Image Capture Available',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint),
              ),
            ],
          ),
        ),
      );

  Widget _detailRow(String label, String value, {
    Color? badgeColor,
    Color? badgeTextColor,
    bool isCode = false,
    Widget? widget,
  }) {
    Widget valueWidget;
    if (widget != null) {
      valueWidget = widget;
    } else if (badgeColor != null) {
      valueWidget = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: badgeColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          value,
          style: AppTextStyles.labelSmall.copyWith(color: badgeTextColor, fontWeight: FontWeight.bold),
        ),
      );
    } else {
      valueWidget = Text(
        value,
        style: isCode
            ? const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.adminTextMuted)
            : AppTextStyles.bodyMedium.copyWith(color: AppColors.adminText, fontWeight: FontWeight.w500),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminTextMuted)),
        const SizedBox(width: 12),
        Flexible(child: valueWidget),
      ],
    );
  }
}
