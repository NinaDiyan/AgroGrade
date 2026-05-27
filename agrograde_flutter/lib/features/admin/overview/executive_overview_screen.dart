import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/inspection_model.dart';
import '../../../core/providers/inspection_providers.dart';
import '../../../core/providers/supplier_providers.dart';
import 'widgets/export_report_dialog.dart';
import 'widgets/export_history_dialog.dart';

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
                onPressed: () {
                  debugPrint('[ExecutiveOverviewScreen] Action: "Export" button clicked. Opening ExportReportDialog.');
                  showDialog(
                    context: context,
                    builder: (context) => const ExportReportDialog(),
                  );
                },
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
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () {
                  debugPrint('[ExecutiveOverviewScreen] Action: "Export History" clicked. Opening ExportHistoryDialog.');
                  showDialog(
                    context: context,
                    builder: (context) => const ExportHistoryDialog(),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.adminBorder),
                  foregroundColor: AppColors.adminText,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  minimumSize: Size.zero,
                ),
                icon: const Icon(Icons.history_rounded, size: 16, color: AppColors.adminTextMuted),
                label: const Text('Export History'),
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
                onPressed: () => _showAllInspectionsDialog(context, ref),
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

  @override
  Widget build(BuildContext context) {
    final ok = inspection.isGood;
    final shortId = inspection.id.substring(
        0,
        inspection.id.length > 8 ? 8 : inspection.id.length).toUpperCase();

    final isCompact = MediaQuery.of(context).size.width < 600;

    return InkWell(
      onTap: () => _showAuditDetailDialog(context, inspection),
      borderRadius: BorderRadius.circular(8),
      child: isCompact ? _buildCompactRow(context, shortId, ok) : _buildWideRow(context, shortId, ok),
    );
  }

  Widget _buildCompactRow(BuildContext context, String shortId, bool ok) {
    return Container(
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
  }

  Widget _buildWideRow(BuildContext context, String shortId, bool ok) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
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
}

// ── Helpers for dialogs and widgets ─────────────────────────────────────────

void _showAuditDetailDialog(BuildContext context, InspectionModel inspection) {
  final ok = inspection.isGood;
  final shortId = inspection.id.substring(
      0,
      inspection.id.length > 8 ? 8 : inspection.id.length).toUpperCase();

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.assignment_turned_in_outlined, color: AppColors.forest),
          const SizedBox(width: 10),
          Text('Inspection Audit: $shortId', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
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
                      fit: BoxFit.cover,
                      placeholderSize: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              _auditRow('Inspector', inspection.staffName.isEmpty ? 'Unknown Staff' : inspection.staffName, Icons.person_outline_rounded),
              _auditRow('Fruit', inspection.fruit, Icons.restaurant_menu_rounded),
              _auditRow('Grade', inspection.gradeLabel, Icons.grade_outlined),
              _auditRow('Supplier', inspection.supplierName.isEmpty ? 'Unknown Supplier' : inspection.supplierName, Icons.local_shipping_outlined),
              _auditRow('AI Confidence', '${(inspection.aiConfidence * 100).toStringAsFixed(1)}%', Icons.psychology_outlined),
              _auditRow('Status', ok ? 'Good Quality' : 'Defective / Rejected', Icons.check_circle_outline_rounded,
                  valueColor: ok ? const Color(0xFF059669) : const Color(0xFFDC2626)),
              _auditRow('Date', DateFormat('MMMM d, yyyy · h:mm a').format(inspection.timestamp), Icons.calendar_today_outlined),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close', style: TextStyle(color: AppColors.forest, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

void _showAllInspectionsDialog(BuildContext context, WidgetRef ref) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.assignment_rounded, color: AppColors.forest),
          const SizedBox(width: 10),
          Text('All Inspection Records', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
        ],
      ),
      content: SizedBox(
        width: 600,
        height: 500,
        child: Consumer(
          builder: (context, ref, child) {
            final inspectionsAsync = ref.watch(allInspectionsProvider);
            return inspectionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
              data: (items) {
                if (items.isEmpty) {
                  return const Center(child: Text('No inspections recorded yet.'));
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final ok = item.isGood;
                    return ListTile(
                      title: Text(item.fruit, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${item.supplierName} · by ${item.staffName}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: ok ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item.statusLabel,
                              style: TextStyle(
                                color: ok ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right_rounded, size: 16),
                        ],
                      ),
                      onTap: () {
                        // Close history list dialog first
                        Navigator.pop(context);
                        // Open detail dialog
                        _showAuditDetailDialog(context, item);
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
          child: const Text('Close', style: TextStyle(color: AppColors.forest, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

Widget _auditRow(String label, String value, IconData icon, {Color? valueColor}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.adminTextMuted),
        const SizedBox(width: 10),
        Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.adminTextMuted)),
        const Spacer(),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTextStyles.bodyMedium.copyWith(
              color: valueColor ?? AppColors.adminText,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

Widget _buildSafeImage(String path, {required bool ok, BoxFit fit = BoxFit.cover, double? placeholderSize}) {
  if (path.startsWith('data:image')) {
    try {
      final base64Str = path.split(',').last;
      final bytes = base64Decode(base64Str);
      return Image.memory(
        bytes,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _imagePlaceholderStub(ok, size: placeholderSize),
      );
    } catch (e) {
      return _imagePlaceholderStub(ok, size: placeholderSize);
    }
  }
  if (path.startsWith('http') || path.startsWith('blob:')) {
    return Image.network(
      path,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => _imagePlaceholderStub(ok, size: placeholderSize),
    );
  }
  if (kIsWeb) {
    return _imagePlaceholderStub(ok, size: placeholderSize);
  }
  return _imagePlaceholderStub(ok, size: placeholderSize);
}

Widget _imagePlaceholderStub(bool ok, {double? size}) {
  return Container(
    color: const Color(0xFFF3F4F6),
    child: Center(
      child: Icon(
        ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
        color: ok ? AppColors.forest.withValues(alpha: 0.3) : const Color(0xFFB23A3A).withValues(alpha: 0.3),
        size: size ?? 24,
      ),
    ),
  );
}
