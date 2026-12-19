import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../shared/models/inspection_model.dart';

class StaffReportPdfService {
  static final _shortDateFormat = DateFormat('dd/MM/yy HH:mm');

  static const List<String> _enMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const List<String> _msMonths = [
    'Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun',
    'Jul', 'Ogo', 'Sep', 'Okt', 'Nov', 'Dis',
  ];

  static String formatReportDate(DateTime dt, {required bool isMalay}) {
    final months = isMalay ? _msMonths : _enMonths;
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month ${dt.year}, $hour:$minute';
  }

  static String localizeStatus(InspectionStatus status, {required bool isMalay}) {
    switch (status) {
      case InspectionStatus.good:
        return isMalay ? 'Elok' : 'Good';
      case InspectionStatus.ripe:
        return isMalay ? 'Matang (Elok)' : 'Ripe (Good)';
      case InspectionStatus.unripe:
        return isMalay ? 'Belum Matang (Elok)' : 'Unripe (Good)';
      case InspectionStatus.rotten:
        return isMalay ? 'Rosak' : 'Rotten';
    }
  }

  static String localizeFruit(String fruit, {required bool isMalay}) {
    final trimmed = fruit.trim();
    if (trimmed.isEmpty) {
      return isMalay ? 'Tidak Diketahui' : 'Unknown';
    }
    switch (trimmed.toLowerCase()) {
      case 'pisang':
      case 'banana':
        return isMalay ? 'Pisang' : 'Banana';
      case 'oren':
      case 'orange':
        return isMalay ? 'Oren' : 'Orange';
      case 'epal':
      case 'apple':
        return isMalay ? 'Epal' : 'Apple';
      case 'betik':
      case 'papaya':
        return isMalay ? 'Betik' : 'Papaya';
      case 'mangga':
      case 'mango':
        return isMalay ? 'Mangga' : 'Mango';
      case 'tembikai':
      case 'watermelon':
        return isMalay ? 'Tembikai' : 'Watermelon';
      case 'nanas':
      case 'pineapple':
        return isMalay ? 'Nanas' : 'Pineapple';
      default:
        return trimmed;
    }
  }

  static ({
    int total,
    int totalGood,
    int ripe,
    int unripe,
    int rotten,
    double acceptanceRate,
    double avgConfidence,
  }) computeMetrics(List<InspectionModel> items) {
    final total = items.length;
    final legacyGood = items.where((i) => i.status == InspectionStatus.good).length;
    final ripe = items.where((i) => i.status == InspectionStatus.ripe).length;
    final unripe = items.where((i) => i.status == InspectionStatus.unripe).length;
    final rotten = items.where((i) => i.status == InspectionStatus.rotten).length;
    final totalGood = legacyGood + ripe + unripe;
    final acceptanceRate = total > 0 ? (totalGood / total * 100) : 0.0;
    final avgConfidence = total > 0
        ? (items.fold<double>(
              0.0,
              (acc, i) => acc + (i.aiConfidence > 1.0 ? i.aiConfidence / 100.0 : i.aiConfidence),
            ) /
            total *
            100)
        : 0.0;

    return (
      total: total,
      totalGood: totalGood,
      ripe: ripe,
      unripe: unripe,
      rotten: rotten,
      acceptanceRate: acceptanceRate,
      avgConfidence: avgConfidence,
    );
  }

  /// Generates a professional bilingual PDF report for Staff Inspection Analytics
  static Future<Uint8List> generateReportPdf({
    required List<InspectionModel> items,
    required String staffName,
    required String staffEmail,
    bool isMalay = false,
  }) async {
    String pick(String en, String ms) => isMalay ? ms : en;

    final pdf = pw.Document(
      title: pick(
        'AgroGrade Quality Inspection Report',
        'Laporan Pemeriksaan Kualiti AgroGrade',
      ),
      author: staffName.isEmpty
          ? pick('AgroGrade Staff', 'Staf AgroGrade')
          : staffName,
    );

    // Color palette
    final primary = PdfColor.fromHex('#1B4332');
    final secondary = PdfColor.fromHex('#2D6A4F');
    final mintBg = PdfColor.fromHex('#E8F5E9');
    final darkText = PdfColor.fromHex('#1E293B');
    final mutedText = PdfColor.fromHex('#64748B');
    final borderColor = PdfColor.fromHex('#E2E8F0');
    final totalGoodColor = PdfColor.fromHex('#0284C7');
    final goodRateColor = PdfColor.fromHex('#15803D');
    final ripeColor = PdfColor.fromHex('#10B981');
    final unripeColor = PdfColor.fromHex('#D97706');
    final rottenColor = PdfColor.fromHex('#DC2626');

    final m = computeMetrics(items);
    final total = m.total;
    final totalGoodCount = m.totalGood;
    final ripeCount = m.ripe;
    final unripeCount = m.unripe;
    final rottenCount = m.rotten;
    final acceptanceRate = m.acceptanceRate;
    final avgConfidence = m.avgConfidence;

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
                            pick(
                              'AgroGrade Produce Quality Inspection',
                              'Pemeriksaan Kualiti Hasil AgroGrade',
                            ),
                            style: pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              color: primary,
                            ),
                          ),
                          pw.Text(
                            pick(
                              'MobileNet-Based Fruit Quality Inspection & Inventory Analytics',
                              'Pemeriksaan Kualiti Buah & Analitik Inventori Berasaskan MobileNet',
                            ),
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
                        pick('STAFF AUDIT REPORT', 'LAPORAN AUDIT STAF'),
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: secondary,
                        ),
                      ),
                      pw.Text(
                        formatReportDate(DateTime.now(), isMalay: isMalay),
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
                    pick(
                      'AgroGrade Intelligence System - Confidential Quality Record',
                      'Sistem Pintar AgroGrade - Rekod Kualiti Sulit',
                    ),
                    style: pw.TextStyle(fontSize: 7.5, color: mutedText),
                  ),
                  pw.Text(
                    pick(
                      'Page ${context.pageNumber} of ${context.pagesCount}',
                      'Halaman ${context.pageNumber} daripada ${context.pagesCount}',
                    ),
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
                        pick('Inspector: ', 'Pemeriksa: '),
                        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: primary),
                      ),
                      pw.Text(
                        staffName.isEmpty
                            ? pick('Staff Inspector', 'Pemeriksa Staf')
                            : staffName,
                        style: pw.TextStyle(fontSize: 9, color: darkText),
                      ),
                      if (staffEmail.isNotEmpty) ...[
                        pw.Text('  |  ', style: pw.TextStyle(fontSize: 9, color: mutedText)),
                        pw.Text(
                          staffEmail,
                          style: pw.TextStyle(fontSize: 8.5, color: mutedText),
                        ),
                      ],
                    ],
                  ),
                  pw.Text(
                    pick(
                      'Total Inspections Logged: $total',
                      'Jumlah Pemeriksaan Direkod: $total',
                    ),
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: primary),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),

            // KPI Summary Boxes
            pw.Row(
              children: [
                _buildPdfKpi(pick('Total Scanned', 'Jumlah Diimbas'), '$total', primary),
                pw.SizedBox(width: 8),
                _buildPdfKpi(
                  pick('Acceptance Rate', 'Kadar Penerimaan'),
                  '${acceptanceRate.toStringAsFixed(1)}%',
                  goodRateColor,
                ),
                pw.SizedBox(width: 8),
                _buildPdfKpi(
                  pick('Avg AI Confidence', 'Purata Keyakinan AI'),
                  '${avgConfidence.toStringAsFixed(1)}%',
                  secondary,
                ),
              ],
            ),
            pw.SizedBox(height: 10),

            // Status Breakdown Row
            pw.Row(
              children: [
                _buildStatusPill(pick('Total Good', 'Jumlah Elok'), '$totalGoodCount', totalGoodColor),
                pw.SizedBox(width: 6),
                _buildStatusPill(pick('Ripe (Good)', 'Matang (Elok)'), '$ripeCount', ripeColor),
                pw.SizedBox(width: 6),
                _buildStatusPill(pick('Unripe (Good)', 'Belum Matang (Elok)'), '$unripeCount', unripeColor),
                pw.SizedBox(width: 6),
                _buildStatusPill(pick('Rotten', 'Rosak'), '$rottenCount', rottenColor),
              ],
            ),
            pw.SizedBox(height: 18),

            // Section Header
            pw.Text(
              pick('Inspection Log Records', 'Rekod Log Pemeriksaan'),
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
                  pick(
                    'No inspection records found for this period.',
                    'Tiada rekod pemeriksaan ditemui untuk tempoh ini.',
                  ),
                  style: pw.TextStyle(fontSize: 9, color: mutedText),
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: isMalay
                    ? ['#', 'ID', 'Tarikh / Masa', 'Hasil / Buah', 'Status', 'Keyakinan AI', 'Pembekal']
                    : ['#', 'ID', 'Date / Time', 'Produce / Fruit', 'Status', 'AI Conf.', 'Supplier'],
                data: items.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final item = entry.value;
                  final shortId = item.id.length > 8
                      ? item.id.substring(0, 8).toUpperCase()
                      : item.id.toUpperCase();
                  final confVal = item.aiConfidence > 1.0
                      ? item.aiConfidence
                      : item.aiConfidence * 100.0;

                  return [
                    '$idx',
                    shortId,
                    _shortDateFormat.format(item.timestamp),
                    localizeFruit(item.fruit, isMalay: isMalay),
                    localizeStatus(item.status, isMalay: isMalay),
                    '${confVal.toStringAsFixed(1)}%',
                    item.supplierName.isEmpty
                        ? pick('General', 'Umum')
                        : item.supplierName,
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
                    pw.Text(
                      pick('Report Notes:', 'Nota Laporan:'),
                      style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: darkText),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      pick(
                        'This document serves as an official AI-verified quality assessment record.\nGenerated via AgroGrade Mobile & Web Suite.',
                        'Dokumen ini merupakan rekod rasmi penilaian kualiti yang disahkan oleh AI.\nDijana melalui Aplikasi AgroGrade Mudah Alih & Web.',
                      ),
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
                      staffName.isEmpty
                          ? pick('Inspector Signature', 'Tandatangan Pemeriksa')
                          : staffName,
                      style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: darkText),
                    ),
                    pw.Text(
                      pick('Quality Assurance Inspector', 'Pemeriksa Jaminan Kualiti'),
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
            pw.Expanded(
              child: pw.Row(
                children: [
                  pw.Container(
                    width: 6,
                    height: 6,
                    decoration: pw.BoxDecoration(color: color, shape: pw.BoxShape.circle),
                  ),
                  pw.SizedBox(width: 4),
                  pw.Expanded(
                    child: pw.Text(
                      label,
                      style: const pw.TextStyle(fontSize: 7.2),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 4),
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
