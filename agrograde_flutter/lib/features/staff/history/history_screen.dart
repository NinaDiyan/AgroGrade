import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/localization/translations.dart';
import '../../../shared/models/inspection_model.dart';
import '../../../core/providers/inspection_providers.dart';
import '../widgets/staff_bottom_nav.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = {};

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedIds.clear();
    });
  }

  void _toggleItemSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _selectAll(List<InspectionModel> items) {
    setState(() {
      if (_selectedIds.length == items.length) {
        _selectedIds.clear();
        _isSelectionMode = false;
      } else {
        _selectedIds.addAll(items.map((x) => x.id));
        _isSelectionMode = true;
      }
    });
  }

  Future<void> _deleteSelected(List<InspectionModel> allItems) async {
    final t = ref.read(translationsProvider);
    final selectedInspections = allItems.where((x) => _selectedIds.contains(x.id)).toList();
    if (selectedInspections.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          t.pick('Delete Inspections?', 'Padam Pemeriksaan?'),
          style: AppTextStyles.titleLarge.copyWith(color: AppColors.slate, fontWeight: FontWeight.bold),
        ),
        content: Text(
          t.pick(
            'Are you sure you want to delete ${selectedInspections.length} selected inspection(s)? This action cannot be undone.',
            'Adakah anda pasti mahu memadam ${selectedInspections.length} pemeriksaan yang dipilih? Tindakan ini tidak boleh dibatalkan.',
          ),
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.slate.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              t.cancel,
              style: AppTextStyles.titleMedium.copyWith(color: AppColors.slate.withValues(alpha: 0.6)),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
              minimumSize: const Size(80, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              t.delete,
              style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final repo = ref.read(inspectionRepoProvider);
      
      setState(() {
        _selectedIds.clear();
        _isSelectionMode = false;
      });

      try {
        await repo.deleteInspections(selectedInspections);
        ref.invalidate(staffInspectionsProvider);
        ref.invalidate(todayCountsProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(t.pick(
                'Successfully deleted ${selectedInspections.length} inspection(s)',
                'Berjaya memadam ${selectedInspections.length} pemeriksaan',
              )),
              backgroundColor: AppColors.forest,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(t.pick('Failed to delete: $e', 'Gagal memadam: $e')),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inspectionsAsync = ref.watch(staffInspectionsProvider);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final t = ref.watch(translationsProvider);
    final titleColor = isDark ? Colors.white : AppColors.forest;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1612) : AppColors.beige,
      appBar: AppBar(
        title: Text(
          _isSelectionMode
              ? '${_selectedIds.length} ${t.pick('Selected', 'Dipilih')}'
              : t.pick('Inspection History', 'Sejarah Pemeriksaan'),
          style: TextStyle(fontFamily: 'Serif', fontWeight: FontWeight.bold, color: titleColor),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // Don't show back arrow if it's a primary tab
        leading: _isSelectionMode
            ? IconButton(
                icon: Icon(Icons.close_rounded, color: titleColor),
                onPressed: _toggleSelectionMode,
              )
            : null,
        actions: inspectionsAsync.maybeWhen(
          data: (items) {
            if (items.isEmpty) return null;
            return [
              if (_isSelectionMode) ...[
                IconButton(
                  tooltip: _selectedIds.length == items.length
                      ? t.pick('Deselect All', 'Nyahpilih Semua')
                      : t.pick('Select All', 'Pilih Semua'),
                  icon: Icon(
                    _selectedIds.length == items.length
                        ? Icons.deselect_rounded
                        : Icons.select_all_rounded,
                    color: AppColors.forest,
                  ),
                  onPressed: () => _selectAll(items),
                ),
                IconButton(
                  tooltip: t.pick('Delete Selected', 'Padam Pilihan'),
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  onPressed: () => _deleteSelected(items),
                ),
              ] else ...[
                IconButton(
                  tooltip: t.pick('Select Inspections', 'Pilih Pemeriksaan'),
                  icon: const Icon(Icons.playlist_add_check_rounded, color: AppColors.forest, size: 28),
                  onPressed: _toggleSelectionMode,
                ),
              ],
              const SizedBox(width: 8),
            ];
          },
          orElse: () => null,
        ),
      ),
      body: inspectionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('${t.pick('Error', 'Ralat')}: $err')),
        data: (items) {
          if (items.isEmpty) return _EmptyState();
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final inspection = items[i];
              final isSelected = _selectedIds.contains(inspection.id);
              return _HistoryTile(
                inspection: inspection,
                isSelectionMode: _isSelectionMode,
                isSelected: isSelected,
                onTap: _isSelectionMode ? () => _toggleItemSelection(inspection.id) : null,
                onLongPress: () {
                  if (!_isSelectionMode) {
                    setState(() {
                      _isSelectionMode = true;
                      _selectedIds.add(inspection.id);
                    });
                  } else {
                    _toggleItemSelection(inspection.id);
                  }
                },
              );
            },
          );
        },
      ),
      bottomNavigationBar: const StaffBottomNav(current: 'history'),
    );
  }
}

class _HistoryTile extends ConsumerWidget {
  final InspectionModel inspection;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _HistoryTile({
    required this.inspection,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ok = inspection.isGood;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(translationsProvider);
    return GestureDetector(
      onTap: onTap ?? () => _showInspectionDetails(context, inspection, t),
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: isSelected
            ? BoxDecoration(
                color: isDark ? const Color(0xFF1E3A2B) : null,
                gradient: isDark ? null : AppGradients.mintPill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? AppColors.mint.withValues(alpha: 0.5) : AppColors.forest.withValues(alpha: 0.6),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? AppColors.mint : const Color(0x141B4332)).withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              )
            : AppDecorations.glossyCard(
                borderRadius: BorderRadius.circular(14),
                borderColor: AppColors.beigeBorder,
                elevated: true,
              ),
        child: Row(
          children: [
            if (isSelectionMode) ...[
              Icon(
                isSelected ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                color: isSelected ? (isDark ? AppColors.mint : AppColors.forest) : (isDark ? Colors.white38 : AppColors.slate.withValues(alpha: 0.3)),
                size: 24,
              ),
              const SizedBox(width: 12),
            ],
            Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: ok ? (isDark ? const Color(0xFF1C3829) : AppColors.mint) : const Color(0xFFFBE4E4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: (inspection.imageUrl != null && inspection.imageUrl!.isNotEmpty)
                  ? _buildSafeImage(inspection.imageUrl!, ok: ok, placeholderSize: 22)
                  : Icon(
                      ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                      color: ok ? (isDark ? AppColors.mint : AppColors.forest) : const Color(0xFFB23A3A),
                      size: 22,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inspection.fruit,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark ? Colors.white : AppColors.slate,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  inspection.supplierName.isEmpty
                      ? t.pick('Unknown supplier', 'Pembekal tidak diketahui')
                      : inspection.supplierName,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          Builder(
            builder: (context) {
              final badgeColors = _statusBadgeColors(inspection.status);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeColors.bg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(t.translateGrade(inspection.statusLabel), style: AppTextStyles.labelSmall.copyWith(color: badgeColors.fg)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('MMM d, h:mm a').format(inspection.timestamp),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? Colors.white38 : AppColors.slate.withValues(alpha: 0.45),
                      fontSize: 10,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),);
  }

  ({Color bg, Color fg}) _statusBadgeColors(InspectionStatus status) {
    switch (status) {
      case InspectionStatus.rotten:
        return (bg: const Color(0xFFB23A3A), fg: Colors.white); // Red (Rosak)
      case InspectionStatus.ripe:
        return (bg: const Color(0xFFFACC15), fg: const Color(0xFF422006)); // Yellow (Matang)
      case InspectionStatus.unripe:
        return (bg: const Color(0xFF15803D), fg: Colors.white); // Green (Belum Matang)
      case InspectionStatus.good:
        return (bg: const Color(0xFF0284C7), fg: Colors.white); // Blue (Elok — distinct from green)
    }
  }

  void _showInspectionDetails(BuildContext context, InspectionModel inspection, AppTranslations t) {
    final ok = inspection.isGood;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF14241C) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(context).padding.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              t.pick('Inspection Details', 'Butiran Pemeriksaan'),
              style: AppTextStyles.titleLarge.copyWith(
                color: isDark ? Colors.white : AppColors.slate,
                fontWeight: FontWeight.bold,
              ),
            ),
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
                      child: _buildSafeImage(
                        inspection.imageUrl!,
                        ok: ok,
                        fit: BoxFit.cover,
                        placeholderSize: 48,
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
                    color: ok ? (isDark ? const Color(0xFF1E3A2B) : AppColors.mint) : const Color(0xFFFBE4E4),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                    color: ok ? (isDark ? AppColors.mint : AppColors.forest) : const Color(0xFFB23A3A),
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
                        style: AppTextStyles.titleMedium.copyWith(
                          color: isDark ? Colors.white : AppColors.slate,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        inspection.supplierName.isEmpty
                            ? t.pick('Unknown Supplier', 'Pembekal Tidak Diketahui')
                            : inspection.supplierName,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Divider(color: isDark ? Colors.white12 : AppColors.border),
            const SizedBox(height: 12),
            _detailRow(t.pick('Inspector', 'Pemeriksa'), inspection.staffName.isEmpty ? t.pick('Unknown Staff', 'Staf Tidak Diketahui') : inspection.staffName, isDark),
            _detailRow(t.pick('AI Confidence', 'Keyakinan AI'), '${(inspection.aiConfidence * 100).toStringAsFixed(1)}%', isDark),
            _detailRow(t.status, ok ? t.pick('Good Quality', 'Kualiti Baik') : t.pick('Defective / Rejected', 'Rosak / Ditolak'), isDark),
            _detailRow(t.pick('Timestamp', 'Masa Rekod'), DateFormat('MMMM d, yyyy · h:mm a').format(inspection.timestamp), isDark),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.forest,
                foregroundColor: AppColors.mint,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t.close, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? Colors.white60 : AppColors.slate.withValues(alpha: 0.55),
            ),
          ),
          Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? Colors.white : AppColors.slate,
              fontWeight: FontWeight.w600,
            ),
          ),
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
                child: _buildSafeImage(imageUrl, ok: true, fit: BoxFit.contain),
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

class _EmptyState extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider);
    return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded, size: 64, color: AppColors.slate.withOpacity(0.2)),
            const SizedBox(height: 16),
            Text(t.pick('No inspections yet', 'Tiada pemeriksaan lagi'), style: AppTextStyles.titleMedium.copyWith(color: AppColors.slate.withOpacity(0.4))),
            const SizedBox(height: 8),
            Text(t.pick('Start scanning to see results here', 'Mula mengimbas untuk melihat keputusan di sini'), style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withOpacity(0.35))),
          ],
        ),
      );
  }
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
  return Image.file(
    File(path),
    fit: fit,
    errorBuilder: (context, error, stackTrace) => _imagePlaceholderStub(ok, size: placeholderSize),
  );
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
