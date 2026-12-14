import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../shared/models/quotation_model.dart';

class QuotationPdfService {
  static final _currencyFormat = NumberFormat('#,##0.00', 'en_MY');
  static final _dateFormat = DateFormat('dd MMM yyyy');

  /// Generates a standardized, professional B2B quotation PDF
  static Future<Uint8List> generatePdfBytes(QuotationModel quotation) async {
    final pdf = pw.Document(
      title: 'Quotation ${quotation.quotationNumber} - AgroGrade',
      author: 'AgroGrade AI Quality Solutions',
    );

    final primary = PdfColor.fromHex('#1B4332');
    final secondary = PdfColor.fromHex('#2D6A4F');
    final darkText = PdfColor.fromHex('#1E293B');
    final mutedText = PdfColor.fromHex('#64748B');
    final borderColor = PdfColor.fromHex('#CBD5E1');
    final cardBg = PdfColor.fromHex('#F8FAFC');
    final mintBg = PdfColor.fromHex('#E8F5E9');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 32, vertical: 28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ── Header Section ───────────────────────────────────────────
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  // Company Identity
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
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
                                'AgroGrade Solutions',
                                style: pw.TextStyle(
                                  fontSize: 16,
                                  fontWeight: pw.FontWeight.bold,
                                  color: primary,
                                ),
                              ),
                              pw.Text(
                                'Sdn. Bhd. (202401089234)',
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  color: mutedText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        'Pusat Inovasi Pertanian & Agroteknologi UPM\n43400 Serdang, Selangor Darul Ehsan, Malaysia\nEmel: procurement@agrograde.io | Tel: +60 3-8946 8800',
                        style: pw.TextStyle(
                          fontSize: 7.5,
                          color: mutedText,
                          lineSpacing: 2,
                        ),
                      ),
                    ],
                  ),

                  // Quotation Title & Ref Badge
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'OFFICIAL QUOTATION',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      pw.Text(
                        'SEBUTHARGA PEMBELIAN HASIL SEGAR',
                        style: pw.TextStyle(
                          fontSize: 7.5,
                          color: mutedText,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 8),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: pw.BoxDecoration(
                          color: mintBg,
                          borderRadius: pw.BorderRadius.circular(6),
                          border: pw.Border.all(color: secondary, width: 0.8),
                        ),
                        child: pw.Text(
                          'NO: ${quotation.quotationNumber}',
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        'Tarikh: ${_dateFormat.format(quotation.date)}',
                        style: pw.TextStyle(fontSize: 8, color: darkText),
                      ),
                      pw.Text(
                        'Sah Sehingga: ${_dateFormat.format(quotation.validUntil)}',
                        style: pw.TextStyle(
                          fontSize: 8,
                          color: secondary,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 12),
              pw.Divider(thickness: 1.2, color: primary),
              pw.SizedBox(height: 10),

              // ── Supplier & Buyer Information Cards ────────────────────────
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Supplier Card
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: cardBg,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: borderColor, width: 0.8),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'DIKELUARKAN KEPADA (PEMBEKAL):',
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                              color: secondary,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            quotation.supplierName.isEmpty
                                ? 'Pembekal Am / General Supplier'
                                : quotation.supplierName,
                            style: pw.TextStyle(
                              fontSize: 10.5,
                              fontWeight: pw.FontWeight.bold,
                              color: darkText,
                            ),
                          ),
                          if (quotation.supplierEmail.isNotEmpty) ...[
                            pw.SizedBox(height: 2),
                            pw.Text(
                              'Emel: ${quotation.supplierEmail}',
                              style: pw.TextStyle(fontSize: 8, color: mutedText),
                            ),
                          ],
                          if (quotation.supplierLocation.isNotEmpty) ...[
                            pw.SizedBox(height: 2),
                            pw.Text(
                              'Lokasi Ladang: ${quotation.supplierLocation}',
                              style: pw.TextStyle(fontSize: 8, color: mutedText),
                            ),
                          ],
                          pw.SizedBox(height: 4),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: pw.BoxDecoration(
                              color: mintBg,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              'Status: Pembekal Sah AgroGrade',
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: primary,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  pw.SizedBox(width: 14),

                  // Delivery & Payment Details Card
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: cardBg,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: borderColor, width: 0.8),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'TERMA PENGHANTARAN & BAYARAN:',
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                              color: secondary,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Row(
                            children: [
                              pw.Text('Destinasi: ',
                                  style: pw.TextStyle(
                                      fontSize: 8, fontWeight: pw.FontWeight.bold)),
                              pw.Expanded(
                                child: pw.Text(quotation.deliveryLocation,
                                    style: pw.TextStyle(
                                        fontSize: 8, color: darkText)),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 2),
                          pw.Row(
                            children: [
                              pw.Text('Terma Bayaran: ',
                                  style: pw.TextStyle(
                                      fontSize: 8, fontWeight: pw.FontWeight.bold)),
                              pw.Text(quotation.paymentTerms,
                                  style: pw.TextStyle(
                                      fontSize: 8, color: darkText)),
                            ],
                          ),
                          pw.SizedBox(height: 2),
                          pw.Row(
                            children: [
                              pw.Text('Mata Wang: ',
                                  style: pw.TextStyle(
                                      fontSize: 8, fontWeight: pw.FontWeight.bold)),
                              pw.Text('Ringgit Malaysia (MYR)',
                                  style: pw.TextStyle(
                                      fontSize: 8, color: darkText)),
                            ],
                          ),
                          pw.SizedBox(height: 2),
                          pw.Row(
                            children: [
                              pw.Text('Disediakan: ',
                                  style: pw.TextStyle(
                                      fontSize: 8, fontWeight: pw.FontWeight.bold)),
                              pw.Text(quotation.preparedBy,
                                  style: pw.TextStyle(
                                      fontSize: 8, color: darkText)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 14),

              // ── Line Items Table ──────────────────────────────────────────
              pw.Container(
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderColor, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.ClipRRect(
                  horizontalRadius: 8,
                  verticalRadius: 8,
                  child: pw.Table(
                    border: pw.TableBorder(
                      horizontalInside:
                          pw.BorderSide(color: borderColor, width: 0.5),
                    ),
                    columnWidths: const {
                      0: pw.FlexColumnWidth(0.8), // Item No
                      1: pw.FlexColumnWidth(4.0), // Fruit & Grade
                      2: pw.FlexColumnWidth(1.8), // Quantity
                      3: pw.FlexColumnWidth(2.2), // Unit Price
                      4: pw.FlexColumnWidth(2.5), // Total Amount
                    },
                    children: [
                      // Header Row
                      pw.TableRow(
                        decoration: pw.BoxDecoration(color: primary),
                        children: [
                          _tableHeader('BIL', align: pw.TextAlign.center),
                          _tableHeader('Jenis Buah'),
                          _tableHeader('KUANTITI', align: pw.TextAlign.right),
                          _tableHeader('Harga Per Kilo',
                              align: pw.TextAlign.right),
                          _tableHeader('JUMLAH (RM)',
                              align: pw.TextAlign.right),
                        ],
                      ),
                      // Data Rows
                      ...quotation.items.asMap().entries.map((entry) {
                        final index = entry.key + 1;
                        final item = entry.value;
                        final isEven = entry.key % 2 == 1;

                        return pw.TableRow(
                          decoration: pw.BoxDecoration(
                            color: isEven ? PdfColor.fromHex('#F1F5F9') : PdfColors.white,
                          ),
                          children: [
                            _tableCell('$index',
                                align: pw.TextAlign.center, isMuted: true),
                            pw.Padding(
                              padding: const pw.EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 7),
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    item.fruit,
                                    style: pw.TextStyle(
                                      fontSize: 9,
                                      fontWeight: pw.FontWeight.bold,
                                      color: darkText,
                                    ),
                                  ),
                                  pw.Text(
                                    'Piawaian: ${item.grade}',
                                    style: pw.TextStyle(
                                      fontSize: 7.5,
                                      color: mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _tableCell(
                              '${_currencyFormat.format(item.quantity)} ${item.unit}',
                              align: pw.TextAlign.right,
                            ),
                            _tableCell(
                              _currencyFormat.format(item.unitPrice),
                              align: pw.TextAlign.right,
                            ),
                            _tableCell(
                              _currencyFormat.format(item.total),
                              align: pw.TextAlign.right,
                              isBold: true,
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),

              pw.SizedBox(height: 12),

              // ── Summary & Grand Total Section ─────────────────────────────
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Left side: Bank & Payment Instructions
                  pw.Expanded(
                    flex: 6,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: cardBg,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: borderColor, width: 0.8),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'MAKLUMAT PEMBAYARAN BANK:',
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                              color: secondary,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text('Bank: Maybank Islamic Berhad',
                              style: pw.TextStyle(fontSize: 8, color: darkText)),
                          pw.Text('Nama Akaun: AgroGrade Solutions Sdn. Bhd.',
                              style: pw.TextStyle(fontSize: 8, color: darkText)),
                          pw.Text('Nombor Akaun: 5142 8930 4421',
                              style: pw.TextStyle(
                                  fontSize: 8,
                                  fontWeight: pw.FontWeight.bold,
                                  color: primary)),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            'Sila nyatakan No. Sebutharga (${quotation.quotationNumber}) semasa membuat pembayaran atau penghantaran invois.',
                            style: pw.TextStyle(fontSize: 7, color: mutedText),
                          ),
                        ],
                      ),
                    ),
                  ),

                  pw.SizedBox(width: 16),

                  // Right side: Totals Calculation Card
                  pw.Expanded(
                    flex: 5,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: cardBg,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: borderColor, width: 0.8),
                      ),
                      child: pw.Column(
                        children: [
                          _totalRow('Jumlah Kasar (Subtotal):',
                              'RM ${_currencyFormat.format(quotation.subtotal)}'),
                          pw.SizedBox(height: 4),
                          _totalRow(
                            'Cukai SST (${(quotation.taxRate * 100).toInt()}%):',
                            'RM ${_currencyFormat.format(quotation.taxAmount)}',
                            subtitle: quotation.taxRate == 0
                                ? '(Pengecualian Hasil Segar)'
                                : null,
                          ),
                          if (quotation.deliveryFee > 0) ...[
                            pw.SizedBox(height: 4),
                            _totalRow('Caj Logistik & Penghantaran:',
                                'RM ${_currencyFormat.format(quotation.deliveryFee)}'),
                          ],
                          pw.SizedBox(height: 6),
                          pw.Divider(thickness: 1, color: borderColor),
                          pw.SizedBox(height: 6),
                          // Grand Total Banner
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                            decoration: pw.BoxDecoration(
                              color: primary,
                              borderRadius: pw.BorderRadius.circular(6),
                            ),
                            child: pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(
                                  'JUMLAH BESAR:',
                                  style: pw.TextStyle(
                                    fontSize: 9,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.white,
                                  ),
                                ),
                                pw.Text(
                                  'RM ${_currencyFormat.format(quotation.grandTotal)}',
                                  style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: mintBg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 12),

              // ── Terms & Conditions ─────────────────────────────────────────
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: mintBg,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: borderColor, width: 0.6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'SYARAT & TERMA SEBUTHARGA (STANDARD AGRICULTURAL PROCUREMENT):',
                      style: pw.TextStyle(
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                        color: primary,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      '1. Pengesahan Kualiti: Semua hasil pertanian tertakluk kepada pengesahan piawaian AI AgroGrade semasa penerimaan di CDC.\n'
                      '2. Toleransi Defek: Hasil bertaraf rosak/defektif melebihi 5% toleransi akan dipulangkan atau ditolak nilai daripada bayaran akhir.\n'
                      '3. Kesahan Harga: Harga yang dipersetujui adalah muktamad dalam tempoh kesahan sebutharga ini.\n'
                      '4. ${quotation.notes.isNotEmpty ? quotation.notes : "Sebutharga ini dijana secara rasmi melalui sistem AgroGrade Solutions."}',
                      style: pw.TextStyle(
                        fontSize: 6.8,
                        color: darkText,
                        lineSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // ── Signatures & Authorization Section ────────────────────────
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  // Prepared by (AgroGrade)
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Disediakan Oleh (AgroGrade):',
                        style: pw.TextStyle(fontSize: 7.5, color: mutedText),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Container(
                        width: 150,
                        decoration: pw.BoxDecoration(
                          border: pw.Border(
                            bottom: pw.BorderSide(color: darkText, width: 0.8),
                          ),
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Pegawai Perolehan / Procurement Admin',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                      pw.Text(
                        'AgroGrade Quality Solutions Sdn. Bhd.',
                        style: pw.TextStyle(fontSize: 7, color: mutedText),
                      ),
                    ],
                  ),

                  // Official AI Certified Stamp
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: pw.BoxDecoration(
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: primary, width: 1.2),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'AGROGRADE VERIFIED',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        pw.Text(
                          'DIGITAL PROCUREMENT SEAL',
                          style: pw.TextStyle(fontSize: 6, color: mutedText),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          _dateFormat.format(DateTime.now()),
                          style: pw.TextStyle(
                            fontSize: 7,
                            fontWeight: pw.FontWeight.bold,
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Acceptance by Supplier
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Diterima & Disahkan Oleh (Pembekal):',
                        style: pw.TextStyle(fontSize: 7.5, color: mutedText),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Container(
                        width: 150,
                        decoration: pw.BoxDecoration(
                          border: pw.Border(
                            bottom: pw.BorderSide(color: darkText, width: 0.8),
                          ),
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Tandatangan & Cop Rasmi Syarikat',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                      pw.Text(
                        'Tarikh Pengesahan: ...................................',
                        style: pw.TextStyle(fontSize: 7, color: mutedText),
                      ),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 6),
              pw.Center(
                child: pw.Text(
                  'Dokumen ini dijana secara berkomputer melalui Sistem Pengurusan Kualiti AgroGrade. Dokumen sah tanpa tandatangan fizikal sekiranya disahkan secara digital.',
                  style: pw.TextStyle(fontSize: 6, color: mutedText),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _tableHeader(String text,
      {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  static pw.Widget _tableCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    bool isBold = false,
    bool isMuted = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 8.5,
          color: isMuted ? PdfColor.fromHex('#64748B') : PdfColor.fromHex('#1E293B'),
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _totalRow(String label, String value, {String? subtitle}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: pw.TextStyle(fontSize: 8, color: PdfColor.fromHex('#64748B'))),
            if (subtitle != null)
              pw.Text(subtitle,
                  style: pw.TextStyle(fontSize: 6.5, color: PdfColor.fromHex('#94A3B8'))),
          ],
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#1E293B'),
          ),
        ),
      ],
    );
  }
}
