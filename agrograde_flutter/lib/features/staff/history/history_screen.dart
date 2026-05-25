import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/firestore_service.dart';
import '../../../features/auth/auth_provider.dart';
import '../../../shared/models/inspection_model.dart';

import '../../../shared/models/user_model.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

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
        title: const Text('Inspection History', style: TextStyle(fontFamily: 'Serif', fontWeight: FontWeight.bold, color: AppColors.forest)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // Don't show back arrow if it's a primary tab
      ),
      body: StreamBuilder<List<InspectionModel>>(
        stream: FirestoreService.staffInspectionStream(user.uid),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? [];
          if (items.isEmpty) return _EmptyState();
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _HistoryTile(inspection: items[i]),
          );
        },
      ),
      bottomNavigationBar: const _BottomNav(current: 'history'),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final InspectionModel inspection;
  const _HistoryTile({required this.inspection});

  @override
  Widget build(BuildContext context) {
    final ok = inspection.isGood;
    return GestureDetector(
      onTap: () => _showInspectionDetails(context, inspection),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: ok ? AppColors.mint : const Color(0xFFFBE4E4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: (inspection.imageUrl != null && inspection.imageUrl!.isNotEmpty)
                  ? (inspection.imageUrl!.startsWith('http')
                      ? Image.network(
                          inspection.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                            color: ok ? AppColors.forest : const Color(0xFFB23A3A),
                            size: 22,
                          ),
                        )
                      : Image.file(
                          File(inspection.imageUrl!),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                            color: ok ? AppColors.forest : const Color(0xFFB23A3A),
                            size: 22,
                          ),
                        ))
                  : Icon(
                      ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                      color: ok ? AppColors.forest : const Color(0xFFB23A3A),
                      size: 22,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(inspection.fruit, style: AppTextStyles.titleMedium.copyWith(color: AppColors.slate)),
                const SizedBox(height: 2),
                Text(inspection.supplierName.isEmpty ? 'Unknown supplier' : inspection.supplierName,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.55))),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ok ? AppColors.forest : const Color(0xFFB23A3A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(inspection.gradeLabel, style: AppTextStyles.labelSmall.copyWith(color: Colors.white)),
              ),
              const SizedBox(height: 4),
              Text(DateFormat('MMM d, h:mm a').format(inspection.timestamp),
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.45), fontSize: 10)),
            ],
          ),
        ],
      ),
    ),);
  }

  void _showInspectionDetails(BuildContext context, InspectionModel inspection) {
    final ok = inspection.isGood;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(context).padding.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 24),
            Text('Inspection Details', style: AppTextStyles.titleLarge.copyWith(color: AppColors.slate, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            if (inspection.imageUrl != null && inspection.imageUrl!.isNotEmpty) ...[
              Center(
                child: GestureDetector(
                  onTap: () => _showImagePreview(context, inspection.imageUrl!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 240,
                      width: 240,
                      child: inspection.imageUrl!.startsWith('http')
                          ? Image.network(
                              inspection.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => _imagePlaceholder(ok),
                            )
                          : Image.file(
                              File(inspection.imageUrl!),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => _imagePlaceholder(ok),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: ok ? AppColors.mint : const Color(0xFFFBE4E4),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                    color: ok ? AppColors.forest : const Color(0xFFB23A3A),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        inspection.fruit,
                        style: AppTextStyles.titleMedium.copyWith(color: AppColors.slate, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        inspection.supplierName.isEmpty ? 'Unknown Supplier' : inspection.supplierName,
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(color: AppColors.border),
            const SizedBox(height: 12),
            _detailRow('Inspector', inspection.staffName.isEmpty ? 'Unknown Staff' : inspection.staffName),
            _detailRow('Grade Assigned', inspection.gradeLabel),
            _detailRow('AI Confidence', '${(inspection.aiConfidence * 100).toStringAsFixed(1)}%'),
            _detailRow('Status', ok ? 'Good Quality' : 'Defective / Rejected'),
            _detailRow('Timestamp', DateFormat('MMMM d, yyyy · h:mm a').format(inspection.timestamp)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.forest,
                foregroundColor: AppColors.mint,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Close', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder(bool ok) {
    return Container(
      color: const Color(0xFFF3F4F6),
      child: Icon(
        ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
        color: ok ? AppColors.forest.withValues(alpha: 0.3) : const Color(0xFFB23A3A).withValues(alpha: 0.3),
        size: 48,
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate.withValues(alpha: 0.55))),
          Text(value, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _showImagePreview(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: imageUrl.startsWith('http')
                    ? Image.network(imageUrl, fit: BoxFit.contain)
                    : Image.file(File(imageUrl), fit: BoxFit.contain),
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 20,
            child: Material(
              color: Colors.transparent,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded, size: 64, color: AppColors.slate.withOpacity(0.2)),
            const SizedBox(height: 16),
            Text('No inspections yet', style: AppTextStyles.titleMedium.copyWith(color: AppColors.slate.withOpacity(0.4))),
            const SizedBox(height: 8),
            Text('Start scanning to see results here', style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.35))),
          ],
        ),
      );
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
