import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/translations.dart';
import '../../../../shared/models/inspection_model.dart';
import '../../../../core/providers/inspection_providers.dart';
import '../../../../core/providers/supplier_providers.dart';
import '../../../../core/providers/user_providers.dart';
import '../../../../core/services/export_history_service.dart';
import '../../../../core/services/file_saver/file_saver.dart';
import '../../../auth/auth_provider.dart';

class ExportReportDialog extends ConsumerStatefulWidget {
  const ExportReportDialog({super.key});

  @override
  ConsumerState<ExportReportDialog> createState() => _ExportReportDialogState();
}

class _ExportReportDialogState extends ConsumerState<ExportReportDialog> {
  DateTimeRange? _selectedDateRange;
  String? _selectedFruit;
  String? _selectedSupplierId;
  String? _selectedStaffId;
  ExportFormat _selectedFormat = ExportFormat.csv;

  @override
  Widget build(BuildContext context) {
    final inspectionsAsync = ref.watch(allInspectionsProvider);
    final suppliersAsync = ref.watch(suppliersProvider);
    final staffAsync = ref.watch(staffListProvider);
    final t = ref.watch(translationsProvider);

    final inspections = inspectionsAsync.value ?? [];
    final suppliers = suppliersAsync.value ?? [];
    final staffList = staffAsync.value ?? [];

    // Extract unique fruits dynamically from the inspection records
    final uniqueFruits = inspections
        .map((i) => i.fruit)
        .where((f) => f.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    // Perform real-time filtering to display matching record count
    final filteredInspections = inspections.where((inspection) {
      // Date Range Filter
      if (_selectedDateRange != null) {
        final start = DateTime(
          _selectedDateRange!.start.year,
          _selectedDateRange!.start.month,
          _selectedDateRange!.start.day,
        );
        final end = DateTime(
          _selectedDateRange!.end.year,
          _selectedDateRange!.end.month,
          _selectedDateRange!.end.day,
          23,
          59,
          59,
        );
        if (inspection.timestamp.isBefore(start) || inspection.timestamp.isAfter(end)) {
          return false;
        }
      }

      // Fruit Filter
      if (_selectedFruit != null &&
          _selectedFruit != 'All Fruits' &&
          inspection.fruit != _selectedFruit) {
        return false;
      }

      // Supplier Filter
      if (_selectedSupplierId != null &&
          _selectedSupplierId != 'All Suppliers' &&
          inspection.supplierId != _selectedSupplierId) {
        return false;
      }

      // Staff/Inspector Filter
      if (_selectedStaffId != null &&
          _selectedStaffId != 'All Inspectors' &&
          inspection.staffId != _selectedStaffId) {
        return false;
      }

      return true;
    }).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              Icons.analytics_outlined,
              color: isDark ? AppColors.mint : AppColors.forest,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t.pick('Custom Export Report', 'Eksport Laporan Tersuai'),
              style: AppTextStyles.titleLarge.copyWith(
                color: isDark ? Colors.white : AppColors.adminText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.pick(
                  'Configure the parameters below to generate and export your report.',
                  'Tetapkan parameter di bawah untuk menjana dan mengeksport laporan anda.',
                ),
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                ),
              ),
              const SizedBox(height: 18),

              // Date Range Picker Field
              Text(
                t.pick('Date Range', 'Julat Tarikh'),
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () async {
                  debugPrint('[ExportReportDialog] Action: Opening DateRangePicker.');
                  final pickedRange = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2025),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDateRange: _selectedDateRange,
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: ColorScheme.light(
                            primary: isDark ? AppColors.mint : AppColors.forest,
                            onPrimary: isDark ? AppColors.forestDark : Colors.white,
                            surface: isDark ? const Color(0xFF14241B) : Colors.white,
                            onSurface: isDark ? Colors.white : AppColors.adminText,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (pickedRange != null) {
                    debugPrint('[ExportReportDialog] Filter Changed: Date range set to ${pickedRange.start} - ${pickedRange.end}');
                    setState(() {
                      _selectedDateRange = pickedRange;
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF17291F) : AppColors.adminBg,
                    border: Border.all(
                      color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: isDark ? AppColors.mint : AppColors.forest,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedDateRange == null
                              ? t.pick('All Time (No Date Filter)', 'Sepanjang Masa (Tiada Tapisan Tarikh)')
                              : '${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.start)} - ${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.end)}',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isDark ? Colors.white : AppColors.adminText,
                          ),
                        ),
                      ),
                      if (_selectedDateRange != null)
                        GestureDetector(
                          onTap: () {
                            debugPrint('[ExportReportDialog] Filter Changed: Date range cleared.');
                            setState(() {
                              _selectedDateRange = null;
                            });
                          },
                          child: Icon(
                            Icons.cancel_rounded,
                            size: 18,
                            color: isDark ? Colors.white60 : AppColors.adminTextFaint,
                          ),
                        )
                      else
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          color: isDark ? Colors.white60 : AppColors.adminTextMuted,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Fruit Dropdown
              Text(
                t.pick('Fruit Type', 'Jenis Buah'),
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedFruit ?? 'All Fruits',
                isExpanded: true,
                dropdownColor: isDark ? const Color(0xFF14241B) : AppColors.white,
                style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText),
                decoration: InputDecoration(
                  fillColor: isDark ? const Color(0xFF17291F) : AppColors.adminBg,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.mint : AppColors.forest,
                      width: 1.5,
                    ),
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'All Fruits',
                    child: Text(t.pick('All Fruits', 'Semua Buah'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                  ),
                  ...uniqueFruits.map((f) => DropdownMenuItem(
                        value: f,
                        child: Text(f, style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                      )),
                ],
                onChanged: (val) {
                  debugPrint('[ExportReportDialog] Filter Changed: Fruit set to "$val".');
                  setState(() {
                    _selectedFruit = val == 'All Fruits' ? null : val;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Supplier Dropdown
              Text(
                t.supplier,
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedSupplierId ?? 'All Suppliers',
                isExpanded: true,
                dropdownColor: isDark ? const Color(0xFF14241B) : AppColors.white,
                style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText),
                decoration: InputDecoration(
                  fillColor: isDark ? const Color(0xFF17291F) : AppColors.adminBg,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.mint : AppColors.forest,
                      width: 1.5,
                    ),
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'All Suppliers',
                    child: Text(t.pick('All Suppliers', 'Semua Pembekal'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                  ),
                  ...suppliers.map((s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name, style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                      )),
                ],
                onChanged: (val) {
                  debugPrint('[ExportReportDialog] Filter Changed: Supplier ID set to "$val".');
                  setState(() {
                    _selectedSupplierId = val == 'All Suppliers' ? null : val;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Staff (Inspector) Dropdown
              Text(
                t.pick('Inspector (Staff)', 'Pemeriksa (Staf)'),
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedStaffId ?? 'All Inspectors',
                isExpanded: true,
                dropdownColor: isDark ? const Color(0xFF14241B) : AppColors.white,
                style: AppTextStyles.bodyMedium.copyWith(color: isDark ? Colors.white : AppColors.adminText),
                decoration: InputDecoration(
                  fillColor: isDark ? const Color(0xFF17291F) : AppColors.adminBg,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.mint : AppColors.forest,
                      width: 1.5,
                    ),
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'All Inspectors',
                    child: Text(t.pick('All Inspectors', 'Semua Pemeriksa'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                  ),
                  ...staffList.map((st) => DropdownMenuItem(
                        value: st.uid,
                        child: Text(st.name, style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)),
                      )),
                ],
                onChanged: (val) {
                  debugPrint('[ExportReportDialog] Filter Changed: Staff/Inspector ID set to "$val".');
                  setState(() {
                    _selectedStaffId = val == 'All Inspectors' ? null : val;
                  });
                },
              ),
              const SizedBox(height: 20),

              // Export Format Selector
              Text(
                t.pick('Export Format', 'Format Eksport'),
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              SegmentedButton<ExportFormat>(
                segments: const <ButtonSegment<ExportFormat>>[
                  ButtonSegment<ExportFormat>(
                    value: ExportFormat.csv,
                    label: Text('CSV'),
                    icon: Icon(Icons.text_snippet_outlined, size: 16),
                  ),
                  ButtonSegment<ExportFormat>(
                    value: ExportFormat.xlsx,
                    label: Text('XLSX'),
                    icon: Icon(Icons.table_view_outlined, size: 16),
                  ),
                  ButtonSegment<ExportFormat>(
                    value: ExportFormat.pdf,
                    label: Text('PDF'),
                    icon: Icon(Icons.picture_as_pdf_outlined, size: 16),
                  ),
                ],
                selected: <ExportFormat>{_selectedFormat},
                onSelectionChanged: (Set<ExportFormat> newSelection) {
                  debugPrint('[ExportReportDialog] Format Changed: Selected format set to ${newSelection.first}.');
                  setState(() {
                    _selectedFormat = newSelection.first;
                  });
                },
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith<Color?>(
                    (states) {
                      if (states.contains(WidgetState.selected)) {
                        return isDark ? AppColors.mint.withOpacity(0.2) : AppColors.forest.withValues(alpha: 0.15);
                      }
                      return isDark ? const Color(0xFF17291F) : AppColors.adminBg;
                    },
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith<Color?>(
                    (states) {
                      if (states.contains(WidgetState.selected)) {
                        return isDark ? AppColors.mint : AppColors.forest;
                      }
                      return isDark ? Colors.white70 : AppColors.adminText;
                    },
                  ),
                  side: WidgetStateProperty.all(
                    BorderSide(color: isDark ? AppColors.mint.withOpacity(0.2) : AppColors.adminBorder),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Real-time Match Count Preview Box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A2E24) : AppColors.mintLight,
                  border: Border.all(
                    color: isDark ? AppColors.mint.withOpacity(0.25) : AppColors.forest.withValues(alpha: 0.1),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: isDark ? AppColors.mint : AppColors.forest,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.pick(
                          'Preview: ${filteredInspections.length} ${filteredInspections.length == 1 ? 'inspection' : 'inspections'} match your criteria.',
                          'Pratonton: ${filteredInspections.length} pemeriksaan sepadan dengan kriteria anda.',
                        ),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? AppColors.mint : AppColors.forest,
                          fontWeight: FontWeight.w600,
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
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            t.cancel,
            style: TextStyle(
              color: isDark ? Colors.white70 : AppColors.adminTextMuted,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ElevatedButton.icon(
          onPressed: filteredInspections.isEmpty ? null : () => _exportData(filteredInspections),
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? AppColors.mint : AppColors.forest,
            foregroundColor: isDark ? AppColors.forestDark : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            minimumSize: Size.zero,
          ),
          icon: const Icon(Icons.download_rounded, size: 16),
          label: Text('${t.export} ${_selectedFormat.name.toUpperCase()} (${filteredInspections.length})'),
        ),
      ],
    );
  }

  Future<void> _exportData(List<InspectionModel> items) async {
    debugPrint('[ExportReportDialog] Action: Export $_selectedFormat initiated for ${items.length} records.');
    final t = ref.read(translationsProvider);
    
    final DateFormat formatter = DateFormat('yyyyMMdd_HHmmss');
    final String timestampStr = formatter.format(DateTime.now());
    
    bool success = false;
    String fileName = '';
    List<int>? exportedBytes;

    switch (_selectedFormat) {
      case ExportFormat.csv:
        fileName = 'agrograde_report_$timestampStr.csv';
        final csvBuffer = StringBuffer();
        csvBuffer.writeln(
            '"Inspection ID","Timestamp","Fruit","Status","AI Confidence (%)","Supplier","Supplier ID","Inspector","Staff ID"');
        for (final item in items) {
          final id = item.id;
          final dateStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(item.timestamp);
          final fruit = item.fruit;
          final status = t.translateGrade(item.statusLabel);
          final confVal = item.aiConfidence > 1.0
              ? item.aiConfidence
              : item.aiConfidence * 100.0;
          final confidence = confVal.toStringAsFixed(1);
          final supplier = item.supplierName.replaceAll('"', '""');
          final supplierId = item.supplierId;
          final staff = item.staffName.replaceAll('"', '""');
          final staffId = item.staffId;

          csvBuffer.writeln(
              '"$id","$dateStr","$fruit","$status",$confidence,"$supplier","$supplierId","$staff","$staffId"');
        }
        final csvString = csvBuffer.toString();
        exportedBytes = utf8.encode(csvString);
        success = await FileSaver.saveCsv(csvString, fileName);
        break;

      case ExportFormat.xlsx:
        fileName = 'agrograde_report_$timestampStr.xlsx';
        final bytes = _generateXlsxBytes(items, t);
        exportedBytes = bytes;
        success = await FileSaver.saveBytes(bytes, fileName, 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        break;

      case ExportFormat.pdf:
        fileName = 'agrograde_report_$timestampStr.pdf';
        final bytes = await _generatePdfBytes(items, t);
        exportedBytes = bytes;
        success = await FileSaver.saveBytes(bytes, fileName, 'application/pdf');
        break;
    }

    if (success && exportedBytes != null) {
      try {
        final exporterName = ref.read(currentUserProvider)?.name ?? 'Admin';
        await ExportHistoryService.recordExport(
          fileName: fileName,
          format: _selectedFormat.name,
          recordsCount: items.length,
          bytes: exportedBytes,
          exportedBy: exporterName,
          source: 'admin',
        );
      } catch (e) {
        debugPrint('[ExportReportDialog] Error saving export history: $e');
      }
    }

    if (!mounted) return;

    Navigator.pop(context); // Dismiss dialog

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (kIsWeb
                  ? t.pick('Report "$fileName" downloaded successfully!', 'Laporan "$fileName" berjaya dimuat turun!')
                  : t.pick('Report export sheet opened!', 'Helaian eksport laporan dibuka!'))
              : t.pick('Failed to export report.', 'Gagal mengeksport laporan.'),
        ),
        backgroundColor: success ? AppColors.forest : AppColors.error,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  List<int> _generateXlsxBytes(List<InspectionModel> items, AppTranslations t) {
    final xlsio.Workbook workbook = xlsio.Workbook();
    final xlsio.Worksheet sheet = workbook.worksheets[0];
    sheet.name = 'Inspections';

    final headers = [
      'Inspection ID',
      'Timestamp',
      'Fruit',
      'Status',
      'AI Confidence (%)',
      'Supplier',
      'Supplier ID',
      'Inspector',
      'Staff ID'
    ];

    for (int col = 0; col < headers.length; col++) {
      final range = sheet.getRangeByIndex(1, col + 1);
      range.setText(headers[col]);
      range.cellStyle.bold = true;
    }

    for (int row = 0; row < items.length; row++) {
      final item = items[row];
      final dateStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(item.timestamp);
      final confidence = item.aiConfidence > 1.0
          ? item.aiConfidence
          : item.aiConfidence * 100.0;

      sheet.getRangeByIndex(row + 2, 1).setText(item.id);
      sheet.getRangeByIndex(row + 2, 2).setText(dateStr);
      sheet.getRangeByIndex(row + 2, 3).setText(item.fruit);
      sheet.getRangeByIndex(row + 2, 4).setText(t.translateGrade(item.statusLabel));
      sheet.getRangeByIndex(row + 2, 5).setNumber(confidence);
      sheet.getRangeByIndex(row + 2, 6).setText(item.supplierName);
      sheet.getRangeByIndex(row + 2, 7).setText(item.supplierId);
      sheet.getRangeByIndex(row + 2, 8).setText(item.staffName);
      sheet.getRangeByIndex(row + 2, 9).setText(item.staffId);
    }

    final List<int> bytes = workbook.saveAsStream();
    workbook.dispose();
    return bytes;
  }

  Future<Uint8List> _generatePdfBytes(List<InspectionModel> items, AppTranslations t) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'AgroGrade Quality Inspection Report',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#006837'),
                  ),
                ),
                pw.Text(
                  DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                ),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Divider(thickness: 1, color: PdfColors.grey400),
            pw.SizedBox(height: 12),
            // Sub-info
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Total Inspection Records: ${items.length}', style: const pw.TextStyle(fontSize: 9)),
                if (_selectedDateRange != null)
                  pw.Text(
                    'Date Range: ${DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start)} to ${DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end)}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
              ],
            ),
            pw.SizedBox(height: 14),
            pw.TableHelper.fromTextArray(
              headers: [
                'ID',
                'Date/Time',
                'Fruit',
                'Status',
                'AI %',
                'Supplier',
                'Inspector'
              ],
              data: items.map((item) {
                return [
                  item.id,
                  DateFormat('yyyy-MM-dd HH:mm').format(item.timestamp),
                  item.fruit,
                  t.translateGrade(item.statusLabel),
                  '${(item.aiConfidence > 1.0 ? item.aiConfidence : item.aiConfidence * 100.0).toStringAsFixed(1)}%',
                  item.supplierName,
                  item.staffName,
                ];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
              cellStyle: const pw.TextStyle(fontSize: 7),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
              cellHeight: 20,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.center,
                4: pw.Alignment.centerRight,
                5: pw.Alignment.centerLeft,
                6: pw.Alignment.centerLeft,
              },
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }
}

enum ExportFormat { csv, xlsx, pdf }
