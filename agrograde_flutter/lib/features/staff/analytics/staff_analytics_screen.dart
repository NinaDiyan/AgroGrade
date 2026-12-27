import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/localization/translations.dart';
import '../../../core/services/export_history_service.dart';
import '../../../core/services/file_saver/file_saver.dart';
import '../../../shared/models/inspection_model.dart';
import '../../../core/providers/inspection_providers.dart';
import '../../../features/auth/auth_provider.dart';
import '../widgets/staff_bottom_nav.dart';
import 'services/staff_report_pdf_service.dart';

class StaffAnalyticsScreen extends ConsumerStatefulWidget {
  const StaffAnalyticsScreen({super.key});

  @override
  ConsumerState<StaffAnalyticsScreen> createState() => _StaffAnalyticsScreenState();
}

class _StaffAnalyticsScreenState extends ConsumerState<StaffAnalyticsScreen> {
  bool _isProcessing = false;

  Future<void> _handleSaveAsPdf(
    List<InspectionModel> items,
    String staffName,
    String staffEmail,
  ) async {
    if (_isProcessing) return;
    final t = ref.read(translationsProvider);
    setState(() => _isProcessing = true);
    try {
      final bytes = await StaffReportPdfService.generateReportPdf(
        items: items,
        staffName: staffName,
        staffEmail: staffEmail,
        isMalay: t.isMalay,
      );
      final timestamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = t.isMalay
          ? 'Laporan_AgroGrade_$timestamp.pdf'
          : 'AgroGrade_Report_$timestamp.pdf';
      final ok = await FileSaver.saveBytes(bytes, fileName, 'application/pdf');
      if (ok) {
        try {
          await ExportHistoryService.recordExport(
            fileName: fileName,
            format: 'pdf',
            recordsCount: items.length,
            bytes: bytes,
            exportedBy: staffName,
            source: 'staff',
          );
        } catch (e) {
          debugPrint('[StaffAnalyticsScreen] Error saving export history: $e');
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok
                ? t.pick('PDF report downloaded successfully!', 'Laporan PDF berjaya dimuat turun!')
                : t.pick('Failed to download PDF file.', 'Gagal memuat turun fail PDF.')),
            backgroundColor: ok ? AppColors.forest : AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${t.pick('Error generating PDF', 'Ralat menjana PDF')}: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handlePrint(
    List<InspectionModel> items,
    String staffName,
    String staffEmail,
  ) async {
    if (_isProcessing) return;
    final t = ref.read(translationsProvider);
    setState(() => _isProcessing = true);
    try {
      final bytes = await StaffReportPdfService.generateReportPdf(
        items: items,
        staffName: staffName,
        staffEmail: staffEmail,
        isMalay: t.isMalay,
      );
      final ok = await FileSaver.previewPdf(bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok
                ? t.pick('Opening document for printing...', 'Membuka dokumen untuk cetakan...')
                : t.pick('Failed to open print preview.', 'Gagal membuka paparan cetak.')),
            backgroundColor: ok ? AppColors.forest : AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${t.pick('Error opening print preview', 'Ralat membuka cetakan')}: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inspectionsAsync = ref.watch(staffInspectionsProvider);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final t = ref.watch(translationsProvider);
    final user = ref.watch(currentUserProvider) ?? const AsyncValue.data(null).value;
    final staffName = user?.name ?? 'Staff Inspector';
    final staffEmail = user?.email ?? '';

    final items = inspectionsAsync.value ?? [];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1612) : AppColors.beige,
      appBar: AppBar(
        title: Text(
          t.reports,
          style: TextStyle(
            fontFamily: 'Serif',
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppColors.forest,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          if (_isProcessing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else ...[
            IconButton(
              tooltip: t.printReport,
              icon: Icon(
                Icons.print_rounded,
                color: isDark ? AppColors.mint : AppColors.forest,
              ),
              onPressed: items.isEmpty
                  ? null
                  : () => _handlePrint(items, staffName, staffEmail),
            ),
            IconButton(
              tooltip: t.saveAsPdf,
              icon: Icon(
                Icons.picture_as_pdf_rounded,
                color: isDark ? AppColors.mint : AppColors.forest,
              ),
              onPressed: items.isEmpty
                  ? null
                  : () => _handleSaveAsPdf(items, staffName, staffEmail),
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: inspectionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('${t.pick('Error loading reports', 'Ralat memuatkan laporan')}: $err')),
        data: (inspections) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _KpiRow(items: inspections),
              const SizedBox(height: 20),
              _QualityPieCard(items: inspections),
              const SizedBox(height: 16),
              _WeeklyBarCard(items: inspections),
            ],
          );
        },
      ),
      bottomNavigationBar: const StaffBottomNav(current: 'reports'),
    );
  }
}

class _KpiRow extends ConsumerWidget {
  final List<InspectionModel> items;
  const _KpiRow({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider);
    final good = items.where((i) => i.isGood).length;
    final rate = items.isEmpty ? 0.0 : (good / items.length * 100);

    return Row(
      children: [
        Expanded(child: _KpiCard(t.total, '${items.length}', Icons.list_alt_rounded, AppColors.mint, AppColors.forest)),
        const SizedBox(width: 12),
        Expanded(child: _KpiCard(t.good, '$good', Icons.check_circle_outline_rounded, AppColors.successLight, AppColors.success)),
        const SizedBox(width: 12),
        Expanded(child: _KpiCard(t.pick('Good Rate', 'Kadar Baik'), '${rate.toStringAsFixed(1)}%', Icons.trending_up_rounded, const Color(0xFFDBEAFE), const Color(0xFF1E40AF))),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color bg, fg;
  const _KpiCard(this.label, this.value, this.icon, this.bg, this.fg);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: AppColors.beigeBorder,
        elevated: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(color: fg.withValues(alpha: 0.12), blurRadius: 4, offset: const Offset(0, 1)),
              ],
            ),
            child: Icon(icon, color: fg, size: 18),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTextStyles.headlineMedium.copyWith(
                color: isDark ? Colors.white : AppColors.slate,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.55),
              fontSize: 11,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _QualityPieCard extends ConsumerWidget {
  final List<InspectionModel> items;
  const _QualityPieCard({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    final legacyGood = items.where((i) => i.status == InspectionStatus.good).length;
    final ripe = items.where((i) => i.status == InspectionStatus.ripe).length;
    final unripe = items.where((i) => i.status == InspectionStatus.unripe).length;
    final rotten = items.where((i) => i.status == InspectionStatus.rotten).length;
    final totalGood = legacyGood + ripe + unripe;
    final total = items.length;

    final breakdownSections = [
      PieChartSectionData(value: legacyGood.toDouble(), color: AppColors.chartBlue, title: '', radius: 28),
      PieChartSectionData(value: ripe.toDouble(), color: AppColors.chartGreen, title: '', radius: 28),
      PieChartSectionData(value: unripe.toDouble(), color: AppColors.chartOrange, title: '', radius: 28),
      PieChartSectionData(value: rotten.toDouble(), color: AppColors.chartRed, title: '', radius: 28),
    ].where((s) => s.value > 0).toList();

    final summarySections = [
      PieChartSectionData(value: totalGood.toDouble(), color: AppColors.chartBlue, title: '', radius: 28),
      PieChartSectionData(value: rotten.toDouble(), color: AppColors.chartRed, title: '', radius: 28),
    ].where((s) => s.value > 0).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: AppColors.beigeBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.qualityDistribution,
            style: AppTextStyles.titleLarge.copyWith(
              color: isDark ? Colors.white : AppColors.adminText,
            ),
          ),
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
                          width: 14,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          t.noData,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                          ),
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
                                child: PieChart(
                                  PieChartData(
                                    startDegreeOffset: -90,
                                    sections: breakdownSections,
                                    centerSpaceRadius: 24,
                                    sectionsSpace: 2,
                                  ),
                                ),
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
                                child: PieChart(
                                  PieChartData(
                                    startDegreeOffset: -90,
                                    sections: summarySections,
                                    centerSpaceRadius: 24,
                                    sectionsSpace: 2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Legend(t.pick('Total Good', 'Jumlah Elok'), AppColors.chartBlue, totalGood, isDark, isSummary: true),
              Divider(height: 12, color: isDark ? Colors.white12 : AppColors.beigeBorder),
              _Legend(t.ripe, AppColors.chartGreen, ripe, isDark),
              _Legend(t.unripe, AppColors.chartOrange, unripe, isDark),
              _Legend(t.rotten, AppColors.chartRed, rotten, isDark),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;
  final int count;
  final bool isDark;
  final bool isSummary;
  const _Legend(this.label, this.color, this.count, this.isDark, {this.isSummary = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: isSummary ? 4 : 8),
        child: Row(
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isSummary
                      ? (isDark ? Colors.white : AppColors.adminText)
                      : (isDark ? Colors.white70 : AppColors.adminTextMuted),
                  fontWeight: isSummary ? FontWeight.w700 : null,
                ),
              ),
            ),
            Text(
              '$count',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? Colors.white : AppColors.adminText,
                fontWeight: isSummary ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}

class _WeeklyBarCard extends ConsumerWidget {
  final List<InspectionModel> items;
  const _WeeklyBarCard({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);

    // Group by day of week
    final Map<int, int> byDay = {};
    for (final i in items) {
      final day = i.timestamp.weekday; // 1=Mon..7=Sun
      byDay[day] = (byDay[day] ?? 0) + 1;
    }

    final groups = List.generate(7, (i) {
      final day = i + 1;
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: (byDay[day] ?? 0).toDouble(),
            color: isDark ? AppColors.mint : AppColors.forest,
            width: 14,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          )
        ],
      );
    });

    final days = t.isMalay
        ? ['I', 'S', 'R', 'K', 'J', 'S', 'A']
        : ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: AppColors.beigeBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.pick('Weekly Activity', 'Aktiviti Mingguan'),
            style: AppTextStyles.titleLarge.copyWith(
              color: isDark ? Colors.white : AppColors.adminText,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                barGroups: groups,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: 5,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: isDark ? Colors.white10 : AppColors.border,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) => Text(
                        '${v.toInt()}',
                        style: TextStyle(
                          fontSize: 10,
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
                      reservedSize: 22,
                      getTitlesWidget: (v, _) => Text(
                        days[v.toInt()],
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
