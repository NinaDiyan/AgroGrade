import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/inspection_providers.dart';
import '../../../../core/services/file_saver/file_saver.dart';

class ExportHistoryDialog extends ConsumerWidget {
  const ExportHistoryDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(exportHistoryProvider);

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: AppColors.white,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.mintLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.history_rounded,
              color: AppColors.forest,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Export History',
              style: AppTextStyles.titleLarge.copyWith(
                color: AppColors.adminText,
                fontWeight: FontWeight.bold,
              ),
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
              'View previous exports. PDF exports can be previewed directly in the browser, and all files can be re-downloaded.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextMuted),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: historyAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.forest),
                ),
                error: (err, stack) => Center(
                  child: Text(
                    'Error loading export history: $err',
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                data: (historyList) {
                  if (historyList.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.folder_open_rounded,
                            size: 64,
                            color: AppColors.adminTextFaint,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No exports found',
                            style: AppTextStyles.titleMedium.copyWith(color: AppColors.adminTextMuted),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Generated reports will appear here.',
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.adminTextFaint),
                          ),
                        ],
                      ),
                    );
                  }

                  final isMobile = MediaQuery.of(context).size.width < 600;

                  return ListView.separated(
                    itemCount: historyList.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, color: AppColors.adminBorder),
                    itemBuilder: (context, index) {
                      final item = historyList[index];
                      final id = item['id'] as String? ?? '';
                      final fileName = item['fileName'] as String? ?? '';
                      final format = item['format'] as String? ?? 'csv';
                      final recordsCount = item['recordsCount'] as int? ?? 0;
                      final timestamp = item['timestamp'] as Timestamp?;
                      final fileData = item['fileData'] as String? ?? '';

                      DateTime? dateTime;
                      if (timestamp != null) {
                        dateTime = timestamp.toDate();
                      }

                      final dateStr = dateTime != null
                          ? DateFormat('MMM dd, yyyy HH:mm').format(dateTime)
                          : 'Unknown Date';

                      // Format specific icon and background
                      IconData iconData;
                      Color iconColor;
                      Color iconBgColor;

                      switch (format.toLowerCase()) {
                        case 'pdf':
                          iconData = Icons.picture_as_pdf_outlined;
                          iconColor = const Color(0xFFDC2626);
                          iconBgColor = const Color(0xFFFEE2E2);
                          break;
                        case 'xlsx':
                          iconData = Icons.table_view_outlined;
                          iconColor = const Color(0xFF15803D);
                          iconBgColor = const Color(0xFFDCFCE7);
                          break;
                        default:
                          iconData = Icons.text_snippet_outlined;
                          iconColor = const Color(0xFF0369A1);
                          iconBgColor = const Color(0xFFE0F2FE);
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
                                            color: AppColors.adminText,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$dateStr  •  $recordsCount records',
                                          style: AppTextStyles.bodySmall.copyWith(
                                            color: AppColors.adminTextMuted,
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
                                      icon: const Icon(Icons.visibility_rounded, size: 16),
                                      label: const Text('Preview'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.forest,
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                      ),
                                      onPressed: () {
                                        _previewReport(context, fileData);
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  TextButton.icon(
                                    icon: const Icon(Icons.download_rounded, size: 16),
                                    label: const Text('Download'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.adminText,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () {
                                      _downloadReport(context, format, fileName, fileData);
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                    label: const Text('Delete'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () {
                                      _confirmDelete(context, id);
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
                                      color: AppColors.adminText,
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
                                          color: AppColors.adminTextMuted,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 4,
                                        height: 4,
                                        decoration: const BoxDecoration(
                                          color: AppColors.adminTextFaint,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$recordsCount records',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.adminTextMuted,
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
                                    tooltip: 'Preview PDF',
                                    icon: const Icon(Icons.visibility_rounded, color: AppColors.forest, size: 20),
                                    onPressed: () {
                                      _previewReport(context, fileData);
                                    },
                                  ),
                                ],
                                IconButton(
                                  tooltip: 'Download file',
                                  icon: const Icon(Icons.download_rounded, color: AppColors.adminText, size: 20),
                                  onPressed: () {
                                    _downloadReport(context, format, fileName, fileData);
                                  },
                                ),
                                IconButton(
                                  tooltip: 'Delete history entry',
                                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                                  onPressed: () {
                                    _confirmDelete(context, id);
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
            'Close',
            style: TextStyle(
              color: AppColors.adminTextMuted,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  void _previewReport(BuildContext context, String fileData) {
    if (fileData.isEmpty) {
      _showErrorSnackBar(context, 'No file content available to preview.');
      return;
    }
    try {
      final bytes = base64Decode(fileData);
      FileSaver.previewPdf(bytes);
    } catch (e) {
      _showErrorSnackBar(context, 'Error generating PDF preview: $e');
    }
  }

  void _downloadReport(BuildContext context, String format, String fileName, String fileData) async {
    if (fileData.isEmpty) {
      _showErrorSnackBar(context, 'No file content available to download.');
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
              success ? 'File "$fileName" downloaded successfully!' : 'Failed to download file.',
            ),
            backgroundColor: success ? AppColors.forest : AppColors.error,
          ),
        );
      }
    } catch (e) {
      _showErrorSnackBar(context, 'Error downloading file: $e');
    }
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete History Entry?'),
        content: const Text('This will remove the entry from your history, but it won\'t affect the database records.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: AppColors.adminTextMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(context); // Close confirm dialog
              try {
                await FirebaseFirestore.instance.collection('exports').doc(id).delete();
              } catch (e) {
                if (context.mounted) {
                  _showErrorSnackBar(context, 'Error deleting history entry: $e');
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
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
