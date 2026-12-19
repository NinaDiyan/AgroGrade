import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/translations.dart';
import '../../../../core/providers/inspection_providers.dart';
import '../../../../core/services/export_history_service.dart';
import '../../../../core/services/file_saver/file_saver.dart';

class ExportHistoryDialog extends ConsumerWidget {
  const ExportHistoryDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final historyAsync = ref.watch(exportHistoryProvider);
    final t = ref.watch(translationsProvider);

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: isDark ? const Color(0xFF14241B) : AppColors.white,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2E24) : AppColors.mintLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.history_rounded,
              color: isDark ? AppColors.mint : AppColors.forest,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    t.exportHistory,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: isDark ? Colors.white : AppColors.adminText,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF143823) : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFF16A34A),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        t.pick('Live', 'Langsung'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.mint : const Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: Container(
        width: double.maxFinite,
        constraints: const BoxConstraints(maxWidth: 580),
        height: 450,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.pick(
                'View previous exports. PDF exports can be previewed directly in the browser, and all files can be re-downloaded.',
                'Lihat eksport terdahulu. Eksport PDF boleh dipratonton terus di pelayar, dan semua fail boleh dimuat turun semula.',
              ),
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? Colors.white70 : AppColors.adminTextMuted,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: historyAsync.when(
                loading: () => Center(
                  child: CircularProgressIndicator(color: isDark ? AppColors.mint : AppColors.forest),
                ),
                error: (err, stack) => Center(
                  child: Text(
                    t.pick('Error loading export history: $err', 'Ralat memuatkan sejarah eksport: $err'),
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                data: (historyList) {
                  if (historyList.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.folder_open_rounded,
                            size: 64,
                            color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            t.pick('No exports found', 'Tiada eksport dijumpai'),
                            style: AppTextStyles.titleMedium.copyWith(
                              color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.pick('Generated reports will appear here.', 'Laporan yang dijana akan muncul di sini.'),
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final isMobile = MediaQuery.of(context).size.width < 600;

                  return ListView.separated(
                    itemCount: historyList.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      color: isDark ? AppColors.mint.withValues(alpha: 0.12) : AppColors.adminBorder,
                    ),
                    itemBuilder: (context, index) {
                      final item = historyList[index];
                      final id = item['id'] as String? ?? '';
                      final fileName = item['fileName'] as String? ?? '';
                      final format = item['format'] as String? ?? 'csv';
                      final recordsCount = (item['recordsCount'] as num?)?.toInt() ?? 0;
                      final exportedBy = (item['exportedBy'] as String? ?? '').trim();
                      final source = (item['source'] as String? ?? '').trim().toLowerCase();
                      final fileData = item['fileData'] as String? ?? '';
                      final dateTime = ExportHistoryService.parseTimestamp(item);
                      final sourceLabel = source == 'staff'
                          ? t.pick('Staff', 'Staf')
                          : (source == 'admin' ? 'Admin' : '');
                      final metaParts = <String>[
                        if (sourceLabel.isNotEmpty) sourceLabel,
                        if (exportedBy.isNotEmpty) exportedBy,
                      ];
                      final metaSuffix = metaParts.isNotEmpty ? ' · ${metaParts.join(' · ')}' : '';

                      final dateStr = dateTime != null
                          ? DateFormat('MMM dd, yyyy HH:mm').format(dateTime)
                          : t.pick('Unknown Date', 'Tarikh Tidak Diketahui');

                      // Format specific icon and background
                      IconData iconData;
                      Color iconColor;
                      Color iconBgColor;

                      switch (format.toLowerCase()) {
                        case 'pdf':
                          iconData = Icons.picture_as_pdf_outlined;
                          iconColor = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626);
                          iconBgColor = isDark ? const Color(0xFF451A1A) : const Color(0xFFFEE2E2);
                          break;
                        case 'xlsx':
                          iconData = Icons.table_view_outlined;
                          iconColor = isDark ? AppColors.mint : const Color(0xFF15803D);
                          iconBgColor = isDark ? const Color(0xFF143823) : const Color(0xFFDCFCE7);
                          break;
                        default:
                          iconData = Icons.text_snippet_outlined;
                          iconColor = isDark ? const Color(0xFF93C5FD) : const Color(0xFF0369A1);
                          iconBgColor = isDark ? const Color(0xFF1E3A8A) : const Color(0xFFE0F2FE);
                          break;
                      }

                      if (isMobile) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: iconBgColor,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      iconData,
                                      color: iconColor,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          fileName,
                                          style: AppTextStyles.bodyMedium.copyWith(
                                            color: isDark ? Colors.white : AppColors.adminText,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$dateStr  •  $recordsCount ${t.pick('records', 'rekod')}$metaSuffix',
                                          style: AppTextStyles.bodySmall.copyWith(
                                            color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (format.toLowerCase() == 'pdf') ...[
                                    TextButton.icon(
                                      icon: Icon(Icons.visibility_rounded, size: 16, color: isDark ? AppColors.mint : AppColors.forest),
                                      label: Text(t.pick('Preview', 'Pratonton'), style: TextStyle(color: isDark ? AppColors.mint : AppColors.forest)),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                      ),
                                      onPressed: () {
                                        _previewReport(context, fileData, t);
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  TextButton.icon(
                                    icon: Icon(Icons.download_rounded, size: 16, color: isDark ? Colors.white70 : AppColors.adminText),
                                    label: Text(t.pick('Download', 'Muat Turun'), style: TextStyle(color: isDark ? Colors.white70 : AppColors.adminText)),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () {
                                      _downloadReport(context, format, fileName, fileData, t);
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFEF4444)),
                                    label: Text(t.delete, style: const TextStyle(color: Color(0xFFEF4444))),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () {
                                      _confirmDelete(context, id, isDark, t);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: iconBgColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                iconData,
                                color: iconColor,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    fileName,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: isDark ? Colors.white : AppColors.adminText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text(
                                        dateStr,
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 4,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.white38 : AppColors.adminTextFaint,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          '$recordsCount ${t.pick('records', 'rekod')}$metaSuffix',
                                          style: AppTextStyles.bodySmall.copyWith(
                                            color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Action Buttons
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (format.toLowerCase() == 'pdf') ...[
                                  IconButton(
                                    tooltip: t.pick('Preview PDF', 'Pratonton PDF'),
                                    icon: Icon(Icons.visibility_rounded, color: isDark ? AppColors.mint : AppColors.forest, size: 20),
                                    onPressed: () {
                                      _previewReport(context, fileData, t);
                                    },
                                  ),
                                ],
                                IconButton(
                                  tooltip: t.pick('Download file', 'Muat turun fail'),
                                  icon: Icon(Icons.download_rounded, color: isDark ? Colors.white70 : AppColors.adminText, size: 20),
                                  onPressed: () {
                                    _downloadReport(context, format, fileName, fileData, t);
                                  },
                                ),
                                IconButton(
                                  tooltip: t.pick('Delete history entry', 'Padam rekod sejarah'),
                                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
                                  onPressed: () {
                                    _confirmDelete(context, id, isDark, t);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            t.close,
            style: TextStyle(
              color: isDark ? Colors.white70 : AppColors.adminTextMuted,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  void _previewReport(BuildContext context, String fileData, AppTranslations t) {
    if (fileData.isEmpty) {
      _showErrorSnackBar(context, t.pick('No file content available to preview.', 'Tiada kandungan fail untuk dipratonton.'));
      return;
    }
    try {
      final bytes = base64Decode(fileData);
      FileSaver.previewPdf(bytes);
    } catch (e) {
      _showErrorSnackBar(context, t.pick('Error generating PDF preview: $e', 'Ralat menjana pratonton PDF: $e'));
    }
  }

  void _downloadReport(BuildContext context, String format, String fileName, String fileData, AppTranslations t) async {
    if (fileData.isEmpty) {
      _showErrorSnackBar(context, t.pick('No file content available to download.', 'Tiada kandungan fail untuk dimuat turun.'));
      return;
    }
    try {
      final bytes = base64Decode(fileData);
      String mimeType;
      switch (format.toLowerCase()) {
        case 'pdf':
          mimeType = 'application/pdf';
          break;
        case 'xlsx':
          mimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
          break;
        default:
          mimeType = 'text/csv';
          break;
      }

      bool success = false;
      if (format.toLowerCase() == 'csv') {
        final csvString = utf8.decode(bytes);
        success = await FileSaver.saveCsv(csvString, fileName);
      } else {
        success = await FileSaver.saveBytes(bytes, fileName, mimeType);
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? t.pick('File "$fileName" downloaded successfully!', 'Fail "$fileName" berjaya dimuat turun!')
                  : t.pick('Failed to download file.', 'Gagal memuat turun fail.'),
            ),
            backgroundColor: success ? AppColors.forest : AppColors.error,
          ),
        );
      }
    } catch (e) {
      _showErrorSnackBar(context, t.pick('Error downloading file: $e', 'Ralat memuat turun fail: $e'));
    }
  }

  void _confirmDelete(BuildContext context, String id, bool isDark, AppTranslations t) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF14241B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          t.pick('Delete History Entry?', 'Padam Rekod Sejarah?'),
          style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
        ),
        content: Text(
          t.pick(
            'This will remove the entry from your history, but it won\'t affect the database records.',
            'Ini akan memadam rekod daripada sejarah anda, tanpa menjejaskan rekod pangkalan data.',
          ),
          style: TextStyle(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              t.cancel,
              style: TextStyle(color: isDark ? Colors.white70 : AppColors.adminTextMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () async {
              Navigator.pop(context); // Close confirm dialog
              try {
                await ExportHistoryService.deleteExport(id);
              } catch (e) {
                if (context.mounted) {
                  _showErrorSnackBar(context, t.pick('Error deleting history entry: $e', 'Ralat memadam rekod sejarah: $e'));
                }
              }
            },
            child: Text(t.delete, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.error,
      ),
    );
  }
}
