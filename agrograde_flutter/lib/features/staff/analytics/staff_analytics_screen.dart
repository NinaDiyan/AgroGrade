import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/firestore_service.dart';
import '../../../features/auth/auth_provider.dart';
import '../../../shared/models/inspection_model.dart';

import '../../../shared/models/user_model.dart';

class StaffAnalyticsScreen extends ConsumerWidget {
  const StaffAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider) ?? UserModel(
      uid: 'mock_staff_uid',
      name: 'Mock Inspector',
      email: 'inspector@agrograde.io',
      role: UserRole.staff,
      createdAt: DateTime.now(),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3ED), // Cream background
      appBar: AppBar(
        title: const Text('Reports', style: TextStyle(fontFamily: 'Serif', fontWeight: FontWeight.bold, color: AppColors.forest)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<List<InspectionModel>>(
        stream: FirestoreService.staffInspectionStream(user.uid),
        builder: (ctx, snap) {
          final items = snap.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _KpiRow(items: items),
              const SizedBox(height: 20),
              _QualityPieCard(items: items),
              const SizedBox(height: 16),
              _WeeklyBarCard(items: items),
            ],
          );
        },
      ),
      bottomNavigationBar: const _BottomNav(current: 'reports'),
    );
  }
}

class _KpiRow extends StatelessWidget {
  final List<InspectionModel> items;
  const _KpiRow({required this.items});

  @override
  Widget build(BuildContext context) {
    final good = items.where((i) => i.isGood).length;
    final defective = items.where((i) => !i.isGood).length;
    final rate = items.isEmpty ? 0.0 : (good / items.length * 100);

    return Row(
      children: [
        Expanded(child: _KpiCard('Total', '${items.length}', Icons.list_alt_rounded, AppColors.mint, AppColors.forest)),
        const SizedBox(width: 12),
        Expanded(child: _KpiCard('Good', '$good', Icons.check_circle_outline_rounded, AppColors.successLight, AppColors.success)),
        const SizedBox(width: 12),
        Expanded(child: _KpiCard('Good Rate', '${rate.toStringAsFixed(1)}%', Icons.trending_up_rounded, const Color(0xFFDBEAFE), const Color(0xFF1E40AF))),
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
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: fg, size: 18),
            ),
            const SizedBox(height: 10),
            Text(value, style: AppTextStyles.headlineMedium.copyWith(color: AppColors.slate, fontSize: 22)),
            Text(label, style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.55))),
          ],
        ),
      );
}

class _QualityPieCard extends StatelessWidget {
  final List<InspectionModel> items;
  const _QualityPieCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final good = items.where((i) => i.status == InspectionStatus.good).length;
    final minor = items.where((i) => i.status == InspectionStatus.minorDefect).length;
    final def = items.where((i) => i.status == InspectionStatus.defective).length;
    final rejected = items.where((i) => i.status == InspectionStatus.rejected).length;

    final sections = [
      PieChartSectionData(value: good.toDouble(), color: AppColors.chartBlue, title: '', radius: 55),
      PieChartSectionData(value: minor.toDouble(), color: AppColors.chartGreen, title: '', radius: 55),
      PieChartSectionData(value: def.toDouble(), color: AppColors.chartOrange, title: '', radius: 55),
      PieChartSectionData(value: rejected.toDouble(), color: AppColors.chartRed, title: '', radius: 55),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quality Distribution', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                height: 160,
                width: 160,
                child: PieChart(PieChartData(sections: sections.where((s) => s.value > 0).toList(), centerSpaceRadius: 40, sectionsSpace: 2)),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Legend('Good', AppColors.chartBlue, good),
                    _Legend('Minor Defect', AppColors.chartGreen, minor),
                    _Legend('Defective', AppColors.chartOrange, def),
                    _Legend('Rejected', AppColors.chartRed, rejected),
                  ],
                ),
              ),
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
  const _Legend(this.label, this.color, this.count);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted))),
            Text('$count', style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminText, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _WeeklyBarCard extends StatelessWidget {
  final List<InspectionModel> items;
  const _WeeklyBarCard({required this.items});

  @override
  Widget build(BuildContext context) {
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
        barRods: [BarChartRodData(toY: (byDay[day] ?? 0).toDouble(), color: AppColors.forest, width: 14, borderRadius: const BorderRadius.vertical(top: Radius.circular(6)))],
      );
    });

    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Weekly Activity', style: AppTextStyles.titleLarge.copyWith(color: AppColors.adminText)),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: BarChart(BarChartData(
              barGroups: groups,
              gridData: FlGridData(drawVerticalLine: false, horizontalInterval: 5, getDrawingHorizontalLine: (_) => FlLine(color: AppColors.border, strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(fontSize: 10, color: AppColors.adminTextFaint)))),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, reservedSize: 22,
                  getTitlesWidget: (v, _) => Text(days[v.toInt()], style: const TextStyle(fontSize: 11, color: AppColors.adminTextMuted)),
                )),
              ),
            )),
          ),
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final String current;
  const _BottomNav({required this.current});

  @override
  Widget build(BuildContext context) {
    final items = [
      ['home', 'Home', AppRoutes.staffHome],
      ['history', 'History', AppRoutes.history],
      ['scan', 'Scan', AppRoutes.camera],
      ['reports', 'Reports', AppRoutes.analytics],
      ['profile', 'Profile', AppRoutes.profile],
    ];
    final icons = {
      'home': Icons.home_rounded,
      'history': Icons.history_rounded,
      'scan': Icons.qr_code_scanner_rounded,
      'reports': Icons.bar_chart_rounded,
      'profile': Icons.person_rounded,
    };

    return Container(
      height: 72 + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((item) {
          final isScan = item[0] == 'scan';
          final isActive = current == item[0];
          if (isScan) {
            return GestureDetector(
              onTap: () => context.go(item[2]),
              child: Container(
                transform: Matrix4.translationValues(0, -16, 0),
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.forest,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.forest.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                      spreadRadius: 2,
                    )
                  ],
                ),
                child: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.mint, size: 32),
              ),
            );
          }

          return GestureDetector(
            onTap: () => context.go(item[2]),
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.mint : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icons[item[0]], color: isActive ? AppColors.forest : AppColors.slate.withOpacity(0.45), size: 22),
                ),
                const SizedBox(height: 2),
                Text(item[1],
                    style: AppTextStyles.bodySmall.copyWith(
                        color: isActive ? AppColors.forest : AppColors.slate.withOpacity(0.45),
                        fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                        fontSize: 10)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
