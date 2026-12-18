import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../shared/models/inspection_model.dart';

class StaffReportPdfService {
  static final _dateFormat = DateFormat('dd MMM yyyy, HH:mm');
  static final _shortDateFormat = DateFormat('dd/MM/yy HH:mm');

  /// Generates a professional PDF report for Staff Inspection Analytics
  static Future<Uint8List> generateReportPdf({
    required List<InspectionModel> items,
    required String staffName,
    required String staffEmail,
  }) async {
    final pdf = pw.Document(
      title: 'AgroGrade Quality Inspection Report',
      author: staffName.isEmpty ? 'AgroGrade Staff' : staffName,
    );

    // Color palette
    final primary = PdfColor.fromHex('#1B4332');
    final secondary = PdfColor.fromHex('#2D6A4F');
    final mintBg = PdfColor.fromHex('#E8F5E9');
    final darkText = PdfColor.fromHex('#1E293B');
    final mutedText = PdfColor.fromHex('#64748B');
    final borderColor = PdfColor.fromHex('#E2E8F0');
    final goodColor = PdfColor.fromHex('#15803D');
    final ripeColor = PdfColor.fromHex('#10B981');
    final unripeColor = PdfColor.fromHex('#D97706');
    final rottenColor = PdfColor.fromHex('#DC2626');

    final total = items.length;
    final goodCount = items.where((i) => i.status == InspectionStatus.good).length;
    final ripeCount = items.where((i) => i.status == InspectionStatus.ripe).length;
    final unripeCount = items.where((i) => i.status == InspectionStatus.unripe).length;
    final rottenCount = items.where((i) => i.status == InspectionStatus.rotten).length;
    final acceptedCount = goodCount + ripeCount;
    final acceptanceRate = total > 0 ? (acceptedCount / total * 100) : 0.0;
    final avgConfidence = total > 0
        ? (items.fold<double>(0.0, (acc, i) => acc + (i.aiConfidence > 1.0 ? i.aiConfidence / 100.0 : i.aiConfidence)) / total * 100)
        : 0.0;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 32, vertical: 28),
        header: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Container(
                        width: 32,
                        height: 32,
                        decoration: pw.BoxDecoration(
                          color: primary,
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Center(
                          child: pw.Text(
                            'AG',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 10),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'AgroGrade Produce Quality Inspection',
                            style: pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              color: primary,
                            ),
                          ),
                          pw.Text(
                            'Automated AI Grading & Inspection Analytics',
                            style: pw.TextStyle(fontSize: 8.5, color: mutedText),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'STAFF AUDIT REPORT',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: secondary,
                        ),
                      ),
                      pw.Text(
                        _dateFormat.format(DateTime.now()),
                        style: pw.TextStyle(fontSize: 8.5, color: mutedText),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1, color: borderColor),
              pw.SizedBox(height: 10),
            ],
          );
        },
        footer: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Divider(thickness: 0.8, color: borderColor),
              pw.SizedBox(height: 6),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'AgroGrade Intelligence System · Confidential Quality Record',
                    style: pw.TextStyle(fontSize: 7.5, color: mutedText),
                  ),
                  pw.Text(
                    'Page ${context.pageNumber} of ${context.pagesCount}',
                    style: pw.TextStyle(fontSize: 7.5, color: mutedText),
                  ),
                ],
              ),
            ],
          );
        },
        build: (pw.Context context) {
          return [
            // Inspector & Report Info Strip
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: pw.BoxDecoration(
                color: mintBg,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColor.fromHex('#C8E6C9')),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Row(
                    children: [
                      pw.Text(
                        'Inspector: ',
                        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: primary),
                      ),
                      pw.Text(
                        staffName.isEmpty ? 'Staff Inspector' : staffName,
                        style: pw.TextStyle(fontSize: 9, color: darkText),
                      ),
                      if (staffEmail.isNotEmpty) ...[
                        pw.Text('  ·  ', style: pw.TextStyle(fontSize: 9, color: mutedText)),
                        pw.Text(
                          staffEmail,
                          style: pw.TextStyle(fontSize: 8.5, color: mutedText),
                        ),
                      ],
                    ],
                  ),
                  pw.Text(
                    'Total Inspections Logged: $total',
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: primary),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),

            // KPI Summary Boxes
            pw.Row(
              children: [
                _buildPdfKpi('Total Scanned', '$total', primary),
                pw.SizedBox(width: 8),
                _buildPdfKpi('Acceptance Rate', '${acceptanceRate.toStringAsFixed(1)}%', goodColor),
                pw.SizedBox(width: 8),
                _buildPdfKpi('Avg AI Confidence', '${avgConfidence.toStringAsFixed(1)}%', secondary),
              ],
            ),
            pw.SizedBox(height: 10),

            // Status Breakdown Row
            pw.Row(
              children: [
                _buildStatusPill('Good', '$goodCount', goodColor),
                pw.SizedBox(width: 6),
                _buildStatusPill('Ripe (Good)', '$ripeCount', ripeColor),
                pw.SizedBox(width: 6),
                _buildStatusPill('Unripe (Good)', '$unripeCount', unripeColor),
                pw.SizedBox(width: 6),
                _buildStatusPill('Rotten', '$rottenCount', rottenColor),
              ],
            ),
            pw.SizedBox(height: 18),

            // Section Header
            pw.Text(
              'Inspection Log Records',
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: primary,
              ),
            ),
            pw.SizedBox(height: 8),

            // Detailed Table
            if (items.isEmpty)
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                alignment: pw.Alignment.center,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderColor),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'No inspection records found for this period.',
                  style: pw.TextStyle(fontSize: 9, color: mutedText),
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: [
                  '#',
                  'ID',
                  'Date / Time',
                  'Produce / Fruit',
                  'Status',
                  'AI Conf.',
                  'Supplier',
                ],
                data: items.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final item = entry.value;
                  final shortId = item.id.length > 8 ? item.id.substring(0, 8).toUpperCase() : item.id.toUpperCase();
                  final confVal = item.aiConfidence > 1.0 ? item.aiConfidence : item.aiConfidence * 100.0;

                  return [
                    '$idx',
                    shortId,
                    _shortDateFormat.format(item.timestamp),
                    item.fruit.isEmpty ? 'Unknown' : item.fruit,
                    item.displayStatusLabel,
                    '${confVal.toStringAsFixed(1)}%',
                    item.supplierName.isEmpty ? 'General' : item.supplierName,
                  ];
                }).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8, color: PdfColors.white),
                headerDecoration: pw.BoxDecoration(color: primary),
                cellStyle: pw.TextStyle(fontSize: 7.5, color: darkText),
                cellHeight: 19,
                cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                oddRowDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#F8FAFC')),
                cellAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.centerLeft,
                  3: pw.Alignment.centerLeft,
                  4: pw.Alignment.center,
                  5: pw.Alignment.centerRight,
                  6: pw.Alignment.centerLeft,
                },
              ),
            pw.SizedBox(height: 24),

            // Verification & Signoff
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Report Notes:', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: darkText)),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'This document serves as an official AI-verified quality assessment record.\nGenerated via AgroGrade Mobile & Web Suite.',
                      style: pw.TextStyle(fontSize: 7.5, color: mutedText),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(
                      width: 140,
                      height: 1,
                      color: darkText,
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      staffName.isEmpty ? 'Inspector Signature' : staffName,
                      style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: darkText),
                    ),
                    pw.Text(
                      'Quality Assurance Inspector',
                      style: pw.TextStyle(fontSize: 7.5, color: mutedText),
                    ),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildPdfKpi(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromHex('#F8FAFC'),
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(fontSize: 8, color: PdfColor.fromHex('#64748B')),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              value,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildStatusPill(String label, String count, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromHex('#F1F5F9'),
          borderRadius: pw.BorderRadius.circular(5),
          border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Row(
              children: [
                pw.Container(
                  width: 6,
                  height: 6,
                  decoration: pw.BoxDecoration(color: color, shape: pw.BoxShape.circle),
                ),
                pw.SizedBox(width: 4),
                pw.Text(label, style: const pw.TextStyle(fontSize: 7.5)),
              ],
            ),
            pw.Text(
              count,
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
