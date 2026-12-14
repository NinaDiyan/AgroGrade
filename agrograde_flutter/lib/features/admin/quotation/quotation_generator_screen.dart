import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/translations.dart';
import '../../../core/providers/supplier_providers.dart';
import '../../../core/providers/quotation_providers.dart';
import '../../../core/services/file_saver/file_saver.dart';
import '../../../shared/models/quotation_model.dart';
import '../../../shared/models/supplier_model.dart';
import 'services/quotation_pdf_service.dart';

class QuotationGeneratorScreen extends ConsumerStatefulWidget {
  const QuotationGeneratorScreen({super.key});

  @override
  ConsumerState<QuotationGeneratorScreen> createState() =>
      _QuotationGeneratorScreenState();
}

class _QuotationGeneratorScreenState
    extends ConsumerState<QuotationGeneratorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _currencyFormat = NumberFormat('#,##0.00', 'en_MY');
  final _dateFormat = DateFormat('dd MMM yyyy');

  // Quotation State
  late String _quotationNumber;
  late DateTime _issueDate;
  int _validDays = 14;
  String _selectedSupplierId = '';
  String _supplierName = 'OrchardPro Farms';
  String _supplierEmail = 'contact@orchardpro.com';
  String _supplierLocation = 'Selangor, MY';
  String _deliveryLocation = 'Warehouse A - CDC Serdang';
  String _paymentTerms = 'Net 30 Days (Pindahan Bank)';
  double _taxRate = 0.0;
  double _deliveryFee = 0.0;
  String _notes =
      'Hasil pertanian segar tertakluk kepada pengesahan piawaian kualiti AI AgroGrade semasa penerimaan di CDC.';
  bool _isGeneratingPdf = false;
  bool _isSavingRecord = false;

  // Produce Line Items
  final List<QuotationItem> _items = [
    const QuotationItem(
      fruit: 'Pisang Cavendish',
      grade: 'Gred A (Export Premium)',
      quantity: 1000,
      unit: 'kg',
      unitPrice: 3.80,
    ),
  ];

  // Preset Fruit Prices & Specifications
  static const List<Map<String, dynamic>> _presetFruits = [
    {'name': 'Pisang Cavendish', 'grade': 'Gred A (Export Premium)', 'unit': 'kg', 'price': 3.80},
    {'name': 'Oren Valencia', 'grade': 'Gred A (Pasar Segar)', 'unit': 'kg', 'price': 5.50},
    {'name': 'Epal Fuji', 'grade': 'Gred A (Super Sweet)', 'unit': 'kg', 'price': 6.20},
    {'name': 'Betik Sekaki', 'grade': 'Gred A (Eksport)', 'unit': 'kg', 'price': 2.80},
    {'name': 'Mangga Harum Manis', 'grade': 'Gred A (Khas Perlis)', 'unit': 'kg', 'price': 18.00},
    {'name': 'Tembikai Susu', 'grade': 'Gred A (Manis)', 'unit': 'kg', 'price': 3.20},
    {'name': 'Nanas MD2', 'grade': 'Gred A (Golden Sweet)', 'unit': 'kg', 'price': 4.50},
  ];

  static const List<String> _gradeOptions = [
    'Gred A (Export Premium)',
    'Gred B (Pasar Segar)',
    'Gred C (Pemprosesan)',
    'Standard Campuran',
  ];

  static const List<String> _deliveryLocations = [
    'Warehouse A - CDC Serdang',
    'Warehouse B - Hub Pengedaran',
    'Cold Store 1 - Bilik Sejuk CDC',
    'Cold Store 2 - Zon Pembekuan',
  ];

  static const List<String> _paymentTermsOptions = [
    'Net 30 Days (Pindahan Bank)',
    'Net 14 Days',
    'Tunai Semasa Penghantaran (COD)',
    '50% Deposit, 50% Selepas Pemeriksaan Kualiti',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _generateNewQuotationNumber();
    _issueDate = DateTime.now();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _generateNewQuotationNumber() {
    final now = DateTime.now();
    final yearMonth = DateFormat('yyyyMM').format(now);
    final randomDigits = 1000 + Random().nextInt(9000);
    setState(() {
      _quotationNumber = 'QT-$yearMonth-$randomDigits';
    });
  }

  QuotationModel _buildCurrentQuotation() {
    return QuotationModel(
      id: _quotationNumber,
      quotationNumber: _quotationNumber,
      date: _issueDate,
      validUntil: _issueDate.add(Duration(days: _validDays)),
      supplierId: _selectedSupplierId,
      supplierName: _supplierName,
      supplierEmail: _supplierEmail,
      supplierLocation: _supplierLocation,
      items: List.from(_items),
      taxRate: _taxRate,
      deliveryFee: _deliveryFee,
      paymentTerms: _paymentTerms,
      deliveryLocation: _deliveryLocation,
      notes: _notes,
      preparedBy: 'Admin AgroGrade',
      status: 'Issued',
    );
  }

  Future<void> _handleSaveAsPdf() async {
    final t = ref.read(translationsProvider);
    if (_items.isEmpty) {
      _showSnackbar(t.pick('Please add at least one produce item.', 'Sila tambah sekurang-kurangnya satu hasil pertanian.'), isError: true);
      return;
    }

    setState(() => _isGeneratingPdf = true);
    try {
      final quotation = _buildCurrentQuotation();
      final pdfBytes = await QuotationPdfService.generatePdfBytes(quotation);
      final fileName = 'Quotation_${quotation.quotationNumber}.pdf';

      final success = await FileSaver.saveBytes(pdfBytes, fileName, 'application/pdf');
      if (mounted) {
        if (success) {
          _showSnackbar(t.pick('Quotation $fileName downloaded as PDF!', 'Sebut harga $fileName berjaya dimuat turun sebagai PDF!'));
        } else {
          _showSnackbar(t.pick('Failed to save PDF file.', 'Gagal menyimpan fail PDF.'), isError: true);
        }
      }
    } catch (e) {
      if (mounted) _showSnackbar('${t.pick('Error generating PDF', 'Ralat menjana PDF')}: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _handlePrintQuotation() async {
    final t = ref.read(translationsProvider);
    if (_items.isEmpty) {
      _showSnackbar(t.pick('Please add at least one produce item.', 'Sila tambah sekurang-kurangnya satu hasil pertanian.'), isError: true);
      return;
    }

    setState(() => _isGeneratingPdf = true);
    try {
      final quotation = _buildCurrentQuotation();
      final pdfBytes = await QuotationPdfService.generatePdfBytes(quotation);
      await FileSaver.previewPdf(pdfBytes);
      if (mounted) {
        _showSnackbar(t.pick('Opening quotation document for printing...', 'Membuka dokumen sebut harga untuk cetakan...'));
      }
    } catch (e) {
      if (mounted) _showSnackbar('${t.pick('Error printing PDF', 'Ralat mencetak PDF')}: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _handleSaveRecord() async {
    final t = ref.read(translationsProvider);
    setState(() => _isSavingRecord = true);
    try {
      final quotation = _buildCurrentQuotation();
      final repo = ref.read(quotationRepoProvider);
      await repo.saveQuotation(quotation);
      if (mounted) {
        _showSnackbar(t.pick(
          'Quotation ${quotation.quotationNumber} saved to records!',
          'Sebut harga ${quotation.quotationNumber} berjaya disimpan ke rekod!',
        ));
      }
    } catch (e) {
      if (mounted) _showSnackbar('${t.pick('Error saving record', 'Ralat menyimpan rekod')}: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingRecord = false);
    }
  }

  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppColors.error : AppColors.forest,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = ref.watch(suppliersProvider);
    final t = ref.watch(translationsProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 700;
    final isWide = screenWidth >= 1024;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 12 : 20,
          vertical: isMobile ? 14 : 20,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Bar: Header & Actions
                _buildTopBar(context, t),
                const SizedBox(height: 18),

                if (isWide) ...[
                  // Wide Screen: Balanced Split Layout
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _buildBuilderForm(suppliersAsync, t),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 6,
                        child: _buildLiveQuotationPreview(t),
                      ),
                    ],
                  ),
                ] else ...[
                  // Mobile / Tablet Screen: Tabbed Switcher
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF14241B)
                          : AppColors.beigeSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.12)
                            : AppColors.adminBorder,
                      ),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.mint
                          : AppColors.forest,
                      indicatorWeight: 3,
                      labelColor: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.mint
                          : AppColors.forest,
                      unselectedLabelColor: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white60
                          : AppColors.adminTextMuted,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      tabs: [
                        Tab(icon: const Icon(Icons.edit_document, size: 18), text: t.pick('Quotation Form', 'Borang Sebut Harga')),
                        Tab(icon: const Icon(Icons.preview_rounded, size: 18), text: t.pick('Document Preview', 'Pratonton Dokumen')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _tabController,
                    builder: (context, _) {
                      if (_tabController.index == 0) {
                        return _buildBuilderForm(suppliersAsync, t);
                      } else {
                        return _buildLiveQuotationPreview(t);
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Top Header & Actions ───────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context, AppTranslations t) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 700;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.beigeBorder,
        elevated: true,
        isDark: isDark,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 680;

          final titleWidget = Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.mint.withValues(alpha: 0.18) : AppColors.mintLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.request_quote_rounded,
                  color: isDark ? AppColors.mint : AppColors.forest,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            t.quotationGenerator,
                            style: AppTextStyles.headlineMedium.copyWith(
                              color: isDark ? Colors.white : AppColors.adminText,
                              fontSize: isMobile ? 18 : 20,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.mint.withValues(alpha: 0.25) : AppColors.forest,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'PRODUCE B2B',
                            style: TextStyle(
                              color: isDark ? AppColors.mint : Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.pick(
                        'Automatically generate fresh produce purchase quotations & export to PDF',
                        'Jana sebut harga pembelian hasil segar secara automatik & eksport ke PDF',
                      ),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                        fontSize: isMobile ? 11 : 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          );

          final buttonsWidget = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // View Past Quotations
              OutlinedButton.icon(
                onPressed: _showPastQuotationsModal,
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? Colors.white70 : AppColors.slate,
                  side: BorderSide(
                    color: isDark ? Colors.white24 : AppColors.adminBorder,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 13, vertical: 10),
                ),
                icon: const Icon(Icons.history_rounded, size: 16),
                label: Text(
                  isMobile ? t.pick('Records', 'Rekod') : t.pick('Past Records', 'Rekod Terdahulu'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),

              // Save Record
              OutlinedButton.icon(
                onPressed: _isSavingRecord ? null : _handleSaveRecord,
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? AppColors.mint : AppColors.forest,
                  side: BorderSide(color: isDark ? AppColors.mint : AppColors.forest),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 13, vertical: 10),
                ),
                icon: _isSavingRecord
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_rounded, size: 16),
                label: Text(t.pick('Save Record', 'Simpan Rekod'), style: const TextStyle(fontSize: 12)),
              ),

              // Print Button
              ElevatedButton.icon(
                onPressed: _isGeneratingPdf ? null : _handlePrintQuotation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? const Color(0xFF1E3528) : AppColors.slate,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 15, vertical: 10),
                ),
                icon: const Icon(Icons.print_rounded, size: 16),
                label: Text(t.pick('Print', 'Cetak'), style: const TextStyle(fontSize: 12)),
              ),

              // Save as PDF Button
              ElevatedButton.icon(
                onPressed: _isGeneratingPdf ? null : _handleSaveAsPdf,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                  foregroundColor: isDark ? const Color(0xFF0D1B13) : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 16, vertical: 10),
                ),
                icon: _isGeneratingPdf
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          color: isDark ? const Color(0xFF0D1B13) : Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_rounded, size: 16),
                label: Text(t.pick('Save PDF', 'Simpan PDF'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleWidget,
                const SizedBox(height: 14),
                buttonsWidget,
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 5, child: titleWidget),
              const SizedBox(width: 16),
              Flexible(flex: 6, child: Align(alignment: Alignment.centerRight, child: buttonsWidget)),
            ],
          );
        },
      ),
    );
  }

  // ── Left Pane: Interactive Builder Form ────────────────────────────────────
  Widget _buildBuilderForm(AsyncValue<List<SupplierModel>> suppliersAsync, AppTranslations t) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Section 1: Supplier Info
        _buildCardContainer(
          title: t.pick('1. Supplier Information', '1. Maklumat Pembekal (Supplier)'),
          icon: Icons.storefront_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              suppliersAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(
                  '${t.pick('Error loading suppliers', 'Ralat memuat pembekal')}: $e',
                  style: TextStyle(color: isDark ? Colors.white70 : AppColors.adminText),
                ),
                data: (suppliers) {
                  return DropdownButtonFormField<String>(
                    isExpanded: true,
                    dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                    initialValue: suppliers.any((s) => s.id == _selectedSupplierId)
                        ? _selectedSupplierId
                        : (suppliers.isNotEmpty ? suppliers.first.id : null),
                    decoration: _inputDecoration(
                      label: t.pick('Select Registered Supplier', 'Pilih Pembekal Berdaftar'),
                      hint: t.pick('Select supplier or farm', 'Pilih pembekal atau ladang'),
                      icon: Icons.local_shipping_outlined,
                    ),
                    items: [
                      ...suppliers.map((s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                              '${s.name} (${s.location})',
                              style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                            ),
                          )),
                      DropdownMenuItem(
                        value: 'custom',
                        child: Text(
                          t.pick('+ Custom Supplier (Manual Input)', '+ Pembekal Khas (Manual Input)'),
                          style: TextStyle(color: isDark ? AppColors.mint : AppColors.forest),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _selectedSupplierId = val;
                        if (val != 'custom') {
                          final match = suppliers.firstWhere((s) => s.id == val);
                          _supplierName = match.name;
                          _supplierEmail = match.contactEmail;
                          _supplierLocation = match.location;
                        }
                      });
                    },
                  );
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: _supplierName,
                style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                decoration: _inputDecoration(label: t.pick('Company / Supplier Name', 'Nama Syarikat / Pembekal'), icon: Icons.business),
                onChanged: (val) => setState(() => _supplierName = val),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, c) {
                  final stackFields = c.maxWidth < 420;
                  final emailField = TextFormField(
                    initialValue: _supplierEmail,
                    style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                    decoration: _inputDecoration(label: t.pick('Supplier Email', 'Emel Pembekal'), icon: Icons.email_outlined),
                    onChanged: (val) => setState(() => _supplierEmail = val),
                  );
                  final locationField = TextFormField(
                    initialValue: _supplierLocation,
                    style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                    decoration: _inputDecoration(label: t.pick('Location / State', 'Lokasi / Negeri'), icon: Icons.location_on_outlined),
                    onChanged: (val) => setState(() => _supplierLocation = val),
                  );

                  if (stackFields) {
                    return Column(
                      children: [
                        emailField,
                        const SizedBox(height: 10),
                        locationField,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: emailField),
                      const SizedBox(width: 10),
                      Expanded(child: locationField),
                    ],
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Section 2: Produce & Quantity
        _buildCardContainer(
          title: t.pick('2. Produce & Quantity', '2. Hasil Pertanian & Kuantiti'),
          icon: Icons.eco_rounded,
          trailing: TextButton.icon(
            onPressed: _addNewFruitItem,
            icon: Icon(
              Icons.add_circle_outline_rounded,
              size: 16,
              color: isDark ? AppColors.mint : AppColors.forest,
            ),
            label: Text(
              t.pick('Add Fruit', 'Tambah Buah'),
              style: TextStyle(
                color: isDark ? AppColors.mint : AppColors.forest,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          child: Column(
            children: [
              ..._items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return _buildFruitItemRow(index, item, t);
              }),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Section 3: Quotation Details & Terms
        _buildCardContainer(
          title: t.pick('3. Quotation Details & Terms', '3. Butiran & Terma Sebut Harga'),
          icon: Icons.gavel_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: ValueKey(_quotationNumber),
                      initialValue: _quotationNumber,
                      style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                      decoration: _inputDecoration(
                        label: t.pick('Quotation No.', 'No. Sebutharga'),
                        icon: Icons.tag_rounded,
                      ),
                      onChanged: (val) => setState(() => _quotationNumber = val),
                    ),
                  ),
                  IconButton(
                    tooltip: t.pick('Generate New No.', 'Jana No. Baharu'),
                    icon: Icon(
                      Icons.refresh_rounded,
                      color: isDark ? AppColors.mint : AppColors.forest,
                    ),
                    onPressed: _generateNewQuotationNumber,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, c) {
                  final stackFields = c.maxWidth < 420;
                  final validDaysField = DropdownButtonFormField<int>(
                    isExpanded: true,
                    value: _validDays,
                    dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                    decoration: _inputDecoration(label: t.pick('Validity Period', 'Tempoh Sah'), icon: Icons.event_available_rounded),
                    items: [
                      DropdownMenuItem(value: 7, child: Text(t.pick('7 Days', '7 Hari'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                      DropdownMenuItem(value: 14, child: Text(t.pick('14 Days', '14 Hari'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                      DropdownMenuItem(value: 30, child: Text(t.pick('30 Days', '30 Hari'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                      DropdownMenuItem(value: 60, child: Text(t.pick('60 Days', '60 Hari'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                    ],
                    onChanged: (val) => setState(() => _validDays = val ?? 14),
                  );
                  final taxRateField = DropdownButtonFormField<double>(
                    isExpanded: true,
                    value: _taxRate,
                    dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                    decoration: _inputDecoration(label: t.pick('SST Tax Rate', 'Kadar Cukai SST'), icon: Icons.percent_rounded),
                    items: [
                      DropdownMenuItem(value: 0.0, child: Text(t.pick('0% (Fresh Produce)', '0% (Hasil Segar)'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                      DropdownMenuItem(value: 0.06, child: Text('6% (SST)', style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                      DropdownMenuItem(value: 0.08, child: Text('8% (SST)', style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                    ],
                    onChanged: (val) => setState(() => _taxRate = val ?? 0.0),
                  );

                  if (stackFields) {
                    return Column(
                      children: [
                        validDaysField,
                        const SizedBox(height: 10),
                        taxRateField,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: validDaysField),
                      const SizedBox(width: 10),
                      Expanded(child: taxRateField),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _deliveryLocation,
                dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                decoration: _inputDecoration(label: t.pick('Delivery Location', 'Lokasi Penghantaran'), icon: Icons.warehouse_rounded),
                items: _deliveryLocations.map((l) => DropdownMenuItem(value: l, child: Text(l, style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)))).toList(),
                onChanged: (val) => setState(() => _deliveryLocation = val ?? _deliveryLocations.first),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _paymentTerms,
                dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                decoration: _inputDecoration(label: t.pick('Payment Terms', 'Terma Pembayaran'), icon: Icons.account_balance_wallet_outlined),
                items: _paymentTermsOptions.map((p) => DropdownMenuItem(value: p, child: Text(p, style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)))).toList(),
                onChanged: (val) => setState(() => _paymentTerms = val ?? _paymentTermsOptions.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: _deliveryFee == 0 ? '' : _deliveryFee.toStringAsFixed(2),
                style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(
                  label: t.pick('Logistics / Delivery Fee (RM)', 'Caj Logistik / Penghantaran (RM)'),
                  hint: '0.00',
                  icon: Icons.local_shipping_rounded,
                ),
                onChanged: (val) => setState(() => _deliveryFee = double.tryParse(val) ?? 0.0),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: _notes,
                style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                maxLines: 2,
                decoration: _inputDecoration(label: t.pick('Notes & Special Instructions', 'Catatan & Arahan Khas'), icon: Icons.note_alt_outlined),
                onChanged: (val) => setState(() => _notes = val),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFruitItemRow(int index, QuotationItem item, AppTranslations t) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${t.pick('Fruit', 'Buah')} #${index + 1}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDark ? AppColors.mint : AppColors.forest,
                ),
              ),
              if (_items.length > 1)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                  onPressed: () => setState(() => _items.removeAt(index)),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Fruit Dropdown / Preset Selector
          DropdownButtonFormField<String>(
            isExpanded: true,
            dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
            style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
            value: _presetFruits.any((f) => f['name'] == item.fruit) ? item.fruit : null,
            decoration: _inputDecoration(label: t.pick('Select Fruit Type', 'Pilih Jenis Buah'), icon: Icons.eco_outlined),
            items: [
              ..._presetFruits.map((f) => DropdownMenuItem<String>(
                    value: f['name'] as String,
                    child: Text(
                      '${f['name']} (RM ${(f['price'] as double).toStringAsFixed(2)}/kg)',
                      style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                    ),
                  )),
              DropdownMenuItem<String>(
                value: 'custom',
                child: Text(
                  t.pick('+ Other Fruit (Manual)', '+ Buah Lain (Manual)'),
                  style: TextStyle(color: isDark ? AppColors.mint : AppColors.forest),
                ),
              ),
            ],
            onChanged: (val) {
              if (val == null) return;
              if (val != 'custom') {
                final preset = _presetFruits.firstWhere((f) => f['name'] == val);
                setState(() {
                  _items[index] = item.copyWith(
                    fruit: preset['name'] as String,
                    grade: preset['grade'] as String,
                    unit: preset['unit'] as String,
                    unitPrice: preset['price'] as double,
                  );
                });
              }
            },
          ),
          const SizedBox(height: 8),

          // Custom fruit name if needed
          TextFormField(
            initialValue: item.fruit,
            style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
            decoration: _inputDecoration(label: t.pick('Fruit Name', 'Nama Hasil Buah'), icon: Icons.label_outline),
            onChanged: (val) => setState(() => _items[index] = item.copyWith(fruit: val)),
          ),
          const SizedBox(height: 8),

          // Grade Selection
          DropdownButtonFormField<String>(
            isExpanded: true,
            dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
            style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
            value: _gradeOptions.contains(item.grade) ? item.grade : _gradeOptions.first,
            decoration: _inputDecoration(label: t.pick('Grade & Specifications', 'Gred & Spesifikasi'), icon: Icons.verified_outlined),
            items: _gradeOptions.map((g) => DropdownMenuItem(value: g, child: Text(g, style: TextStyle(color: isDark ? Colors.white : AppColors.adminText)))).toList(),
            onChanged: (val) => setState(() => _items[index] = item.copyWith(grade: val ?? _gradeOptions.first)),
          ),
          const SizedBox(height: 8),

          // Quantity, Unit, Unit Price
          LayoutBuilder(
            builder: (context, c) {
              final qtyField = TextFormField(
                initialValue: item.quantity.toStringAsFixed(0),
                style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(label: t.quantity, icon: Icons.format_list_numbered),
                onChanged: (val) {
                  final qty = double.tryParse(val) ?? 0.0;
                  setState(() => _items[index] = item.copyWith(quantity: qty));
                },
              );

              final unitField = DropdownButtonFormField<String>(
                isExpanded: true,
                value: item.unit,
                dropdownColor: isDark ? const Color(0xFF14241B) : Colors.white,
                style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                decoration: _inputDecoration(label: t.pick('Unit', 'Unit')),
                items: [
                  DropdownMenuItem(value: 'kg', child: Text('kg', style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                  DropdownMenuItem(value: 'kotak', child: Text(t.pick('box', 'kotak'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                  DropdownMenuItem(value: 'karton', child: Text(t.pick('carton', 'karton'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                  DropdownMenuItem(value: 'tan', child: Text(t.pick('ton', 'tan'), style: TextStyle(color: isDark ? Colors.white : AppColors.adminText))),
                ],
                onChanged: (val) => setState(() => _items[index] = item.copyWith(unit: val ?? 'kg')),
              );

              final priceField = TextFormField(
                initialValue: item.unitPrice.toStringAsFixed(2),
                style: TextStyle(color: isDark ? Colors.white : AppColors.adminText),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: _inputDecoration(
                  label: t.pick('Price Per Kilo (RM)', 'Harga Per Kilo (RM)'),
                  prefixIconWidget: Container(
                    width: 38,
                    alignment: Alignment.center,
                    child: Text(
                      'RM',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                        color: isDark ? AppColors.mint : AppColors.forest,
                      ),
                    ),
                  ),
                ),
                onChanged: (val) {
                  final price = double.tryParse(val) ?? 0.0;
                  setState(() => _items[index] = item.copyWith(unitPrice: price));
                },
              );

              if (c.maxWidth < 420) {
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(flex: 5, child: qtyField),
                        const SizedBox(width: 8),
                        Expanded(flex: 4, child: unitField),
                      ],
                    ),
                    const SizedBox(height: 8),
                    priceField,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(flex: 4, child: qtyField),
                  const SizedBox(width: 8),
                  Expanded(flex: 3, child: unitField),
                  const SizedBox(width: 8),
                  Expanded(flex: 5, child: priceField),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${t.total}: RM ${_currencyFormat.format(item.total)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isDark ? AppColors.mint : AppColors.forest,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addNewFruitItem() {
    setState(() {
      _items.add(
        const QuotationItem(
          fruit: 'Oren Valencia',
          grade: 'Gred A (Pasar Segar)',
          quantity: 500,
          unit: 'kg',
          unitPrice: 5.50,
        ),
      );
    });
  }

  // ── Right Pane: Live Realistic Quotation Preview ───────────────────────────
  Widget _buildLiveQuotationPreview(AppTranslations t) {
    final quotation = _buildCurrentQuotation();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 560;

        // Quotation paper preview always renders as a clean official paper document in light mode style
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.0),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ],
          ),
          padding: EdgeInsets.all(isCompact ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Badge & Quotation Title
              if (isCompact) ...[
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.forest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'AG',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AgroGrade Solutions',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.forest,
                            ),
                          ),
                          Text(
                            'Sdn. Bhd. (202401089234) • AI Quality Verified',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.mintLight,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.forest.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        quotation.quotationNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${t.date}: ${_dateFormat.format(quotation.date)}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.adminTextMuted,
                          ),
                        ),
                        Text(
                          '${t.pick('Valid', 'Sah')}: ${_dateFormat.format(quotation.validUntil)}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.forest,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.forest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: Text(
                                'AG',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AgroGrade Solutions',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: AppColors.forest,
                                  ),
                                ),
                                Text(
                                  'Sdn. Bhd. (202401089234) • AI Quality Verified',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.adminTextMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Flexible(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            t.pick('OFFICIAL QUOTATION', 'SEBUT HARGA RASMI'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.forest,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.mintLight,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.forest.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              quotation.quotationNumber,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: AppColors.forest,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${t.date}: ${_dateFormat.format(quotation.date)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.adminTextMuted,
                            ),
                          ),
                          Text(
                            '${t.pick('Valid Until', 'Sah Sehingga')}: ${_dateFormat.format(quotation.validUntil)}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.forest,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 16),
              const Divider(
                thickness: 1.2,
                color: AppColors.forest,
              ),
              const SizedBox(height: 12),

              // Two B2B Cards (Supplier & Buyer/Delivery Info)
              if (isCompact) ...[
                _buildSupplierCard(quotation, t),
                const SizedBox(height: 10),
                _buildDestinationCard(quotation, t),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildSupplierCard(quotation, t)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildDestinationCard(quotation, t)),
                  ],
                ),
              ],

              const SizedBox(height: 18),

              // Items Table with horizontal scroll to prevent overflow on narrow devices
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.adminBorder,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: max(constraints.maxWidth - (isCompact ? 34 : 50), 480.0),
                      ),
                      child: Table(
                        border: TableBorder(
                          horizontalInside: BorderSide(
                            color: AppColors.adminBorder.withOpacity(0.6),
                            width: 0.8,
                          ),
                        ),
                        columnWidths: const {
                          0: FlexColumnWidth(0.8), // NO. / BIL
                          1: FlexColumnWidth(3.8), // Fruit Type / Jenis Buah
                          2: FlexColumnWidth(1.8), // QUANTITY / KUANTITI
                          3: FlexColumnWidth(2.2), // Price Per Kilo / Harga Per Kilo
                          4: FlexColumnWidth(2.4), // TOTAL (RM) / JUMLAH (RM)
                        },
                        children: [
                          TableRow(
                            decoration: const BoxDecoration(
                              color: AppColors.forest,
                            ),
                            children: [
                              _previewTableHeader(t.pick('NO.', 'BIL'), align: TextAlign.center),
                              _previewTableHeader(t.pick('Fruit Type', 'Jenis Buah')),
                              _previewTableHeader(t.pick('QUANTITY', 'KUANTITI'), align: TextAlign.right),
                              _previewTableHeader(t.pick('Price Per Kilo', 'Harga Per Kilo'), align: TextAlign.right),
                              _previewTableHeader(t.pick('TOTAL (RM)', 'JUMLAH (RM)'), align: TextAlign.right),
                            ],
                          ),
                          ...quotation.items.asMap().entries.map((entry) {
                            final idx = entry.key + 1;
                            final it = entry.value;
                            final isEven = entry.key % 2 == 1;

                            return TableRow(
                              decoration: BoxDecoration(
                                color: isEven ? AppColors.surface : Colors.white,
                              ),
                              children: [
                                _previewTableCell('$idx', align: TextAlign.center, isMuted: true),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        it.fruit,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      Text(
                                        it.grade,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.adminTextMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _previewTableCell('${_currencyFormat.format(it.quantity)} ${it.unit}', align: TextAlign.right),
                                _previewTableCell('RM ${_currencyFormat.format(it.unitPrice)}', align: TextAlign.right),
                                _previewTableCell('RM ${_currencyFormat.format(it.total)}', align: TextAlign.right, isBold: true),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Bank Details & Calculation Summary
              if (isCompact) ...[
                _buildCalculationSummaryCard(quotation, t),
                const SizedBox(height: 12),
                _buildBankDetailsCard(quotation, t),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: _buildBankDetailsCard(quotation, t)),
                    const SizedBox(width: 14),
                    Expanded(flex: 5, child: _buildCalculationSummaryCard(quotation, t)),
                  ],
                ),
              ],

              const SizedBox(height: 16),

              // Standard Terms & Conditions Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.mintLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.forest.withOpacity(0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.pick('STANDARD PURCHASE TERMS & CONDITIONS:', 'TERMA & SYARAT PEMBELIAN STANDARD:'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        color: AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.pick(
                        '1. Quality is guaranteed through AgroGrade AI inspection standards upon receipt at CDC.\n'
                        '2. Produce damage tolerance exceeding 5% will be returned or deducted from final payment.\n'
                        '3. ${quotation.notes}',
                        '1. Kualiti dijamin melalui piawaian pemeriksaan AI AgroGrade semasa penerimaan di CDC.\n'
                        '2. Toleransi kerosakan hasil melebihi 5% akan dipulangkan atau ditolak daripada bayaran akhir.\n'
                        '3. ${quotation.notes}',
                      ),
                      style: const TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Signatory Lines & Digital Seal
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 16,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.pick('Prepared By:', 'Disediakan Oleh:'),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.adminTextMuted,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        width: 120,
                        height: 1,
                        color: AppColors.adminBorder,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.pick('AgroGrade Procurement Officer', 'Pegawai Perolehan AgroGrade'),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.forest,
                        width: 1.2,
                      ),
                    ),
                    child: const Column(
                      children: [
                        Text(
                          'AGROGRADE VERIFIED',
                          style: TextStyle(
                            color: AppColors.forest,
                            fontWeight: FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                        Text(
                          'DIGITAL PROCUREMENT SEAL',
                          style: TextStyle(
                            color: AppColors.adminTextMuted,
                            fontSize: 7,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.pick('Accepted By (Supplier):', 'Diterima Oleh (Pembekal):'),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.adminTextMuted,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        width: 120,
                        height: 1,
                        color: AppColors.adminBorder,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.pick('Official Stamp & Signature', 'Cop Rasmi & Tandatangan'),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSupplierCard(QuotationModel quotation, AppTranslations t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.pick('ISSUED TO (SUPPLIER):', 'DIKELUARKAN KEPADA (PEMBEKAL):'),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            quotation.supplierName.isEmpty ? t.pick('General Supplier', 'Pembekal Am') : quotation.supplierName,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: AppColors.adminText,
            ),
          ),
          if (quotation.supplierEmail.isNotEmpty)
            Text(
              quotation.supplierEmail,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.adminTextMuted,
              ),
            ),
          if (quotation.supplierLocation.isNotEmpty)
            Text(
              '${t.pick('Farm', 'Ladang')}: ${quotation.supplierLocation}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.adminTextMuted,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDestinationCard(QuotationModel quotation, AppTranslations t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.pick('DESTINATION & PAYMENT TERMS:', 'DESTINASI & TERMA PEMBAYARAN:'),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${t.pick('Destination', 'Destinasi')}: ${quotation.deliveryLocation}',
            style: const TextStyle(fontSize: 11, color: Colors.black87),
          ),
          Text(
            '${t.pick('Terms', 'Terma')}: ${quotation.paymentTerms}',
            style: const TextStyle(fontSize: 11, color: Colors.black87),
          ),
          Text(
            t.pick('Currency: Malaysian Ringgit (MYR)', 'Mata Wang: Ringgit Malaysia (MYR)'),
            style: const TextStyle(fontSize: 11, color: Colors.black87),
          ),
          Text(
            '${t.pick('Prepared by', 'Disediakan')}: ${quotation.preparedBy}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.adminTextMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankDetailsCard(QuotationModel quotation, AppTranslations t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.pick('BANK PAYMENT DETAILS:', 'MAKLUMAT PEMBAYARAN BANK:'),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 10,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Maybank Islamic Berhad',
            style: TextStyle(fontSize: 11, color: Colors.black87),
          ),
          const Text(
            'AgroGrade Solutions Sdn. Bhd.',
            style: TextStyle(fontSize: 11, color: Colors.black87),
          ),
          Text(
            '${t.pick('Account', 'Akaun')}: 5142 8930 4421',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 11,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            t.pick(
              'Please quote ${quotation.quotationNumber} upon payment confirmation.',
              'Sila nyatakan ${quotation.quotationNumber} semasa pengesahan pembayaran.',
            ),
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.adminTextMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculationSummaryCard(QuotationModel quotation, AppTranslations t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
      ),
      child: Column(
        children: [
          _previewCalcRow(t.pick('Subtotal:', 'Jumlah Kasar (Subtotal):'), 'RM ${_currencyFormat.format(quotation.subtotal)}'),
          const SizedBox(height: 4),
          _previewCalcRow(
            '${t.pick('SST Tax', 'Cukai SST')} (${(quotation.taxRate * 100).toInt()}%):',
            'RM ${_currencyFormat.format(quotation.taxAmount)}',
            isFaint: quotation.taxRate == 0,
          ),
          if (quotation.deliveryFee > 0) ...[
            const SizedBox(height: 4),
            _previewCalcRow(t.pick('Logistics / Delivery Fee:', 'Caj Logistik / Lori:'), 'RM ${_currencyFormat.format(quotation.deliveryFee)}'),
          ],
          const Divider(
            height: 12,
            color: AppColors.adminBorder,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    t.pick('GRAND TOTAL:', 'JUMLAH BESAR:'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
                Text(
                  'RM ${_currencyFormat.format(quotation.grandTotal)}',
                  style: const TextStyle(color: AppColors.mint, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Past Quotations Modal ──────────────────────────────────────────────────
  void _showPastQuotationsModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final quotesAsync = ref.watch(quotationsProvider);
          final t = ref.watch(translationsProvider);

          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF14241B) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: isDark
                  ? Border.all(color: Colors.white.withValues(alpha: 0.12))
                  : null,
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : AppColors.adminBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      t.pick('Past Quotation Records', 'Rekod Sebut Harga Terdahulu'),
                      style: AppTextStyles.titleLarge.copyWith(
                        color: isDark ? Colors.white : AppColors.adminText,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: isDark ? Colors.white70 : AppColors.adminText,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: quotesAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(
                      child: Text(
                        '${t.pick('Error', 'Ralat')}: $e',
                        style: TextStyle(color: isDark ? Colors.white70 : AppColors.adminText),
                      ),
                    ),
                    data: (quotes) {
                      if (quotes.isEmpty) {
                        return Center(
                          child: Text(
                            t.pick('No quotation records yet.', 'Tiada rekod sebut harga lagi.'),
                            style: TextStyle(
                              color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        itemCount: quotes.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final q = quotes[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1A2E24) : AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.mint.withValues(alpha: 0.18) : AppColors.mintLight,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.description_rounded,
                                    color: isDark ? AppColors.mint : AppColors.forest,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        q.quotationNumber,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: isDark ? Colors.white : Colors.black87,
                                        ),
                                      ),
                                      Text(
                                        '${q.supplierName} • ${_dateFormat.format(q.date)}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark ? Colors.white70 : AppColors.adminTextMuted,
                                        ),
                                      ),
                                      Text(
                                        '${q.items.length} ${t.pick('fruit types', 'jenis buah')} • RM ${_currencyFormat.format(q.grandTotal)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: isDark ? AppColors.mint : AppColors.forest,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: t.pick('Download PDF', 'Muat Turun PDF'),
                                      icon: Icon(
                                        Icons.download_rounded,
                                        color: isDark ? AppColors.mint : AppColors.forest,
                                      ),
                                      onPressed: () async {
                                        final bytes = await QuotationPdfService.generatePdfBytes(q);
                                        await FileSaver.saveBytes(bytes, 'Quotation_${q.quotationNumber}.pdf', 'application/pdf');
                                      },
                                    ),
                                    IconButton(
                                      tooltip: t.pick('Load into Form', 'Muat ke Borang'),
                                      icon: Icon(
                                        Icons.open_in_browser_rounded,
                                        color: isDark ? Colors.white70 : AppColors.slate,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _quotationNumber = q.quotationNumber;
                                          _supplierName = q.supplierName;
                                          _supplierEmail = q.supplierEmail;
                                          _supplierLocation = q.supplierLocation;
                                          _deliveryLocation = q.deliveryLocation;
                                          _paymentTerms = q.paymentTerms;
                                          _taxRate = q.taxRate;
                                          _deliveryFee = q.deliveryFee;
                                          _notes = q.notes;
                                          _items
                                            ..clear()
                                            ..addAll(q.items);
                                        });
                                        Navigator.pop(ctx);
                                        _showSnackbar(t.pick(
                                          'Quotation ${q.quotationNumber} loaded into form!',
                                          'Sebut harga ${q.quotationNumber} dimuatkan ke dalam borang!',
                                        ));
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
          );
        },
      ),
    );
  }

  // ── Helper Widgets ─────────────────────────────────────────────────────────
  Widget _buildCardContainer({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: AppDecorations.glossyCard(
        borderRadius: BorderRadius.circular(16),
        borderColor: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.beigeBorder,
        isDark: isDark,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(icon, color: isDark ? AppColors.mint : AppColors.forest, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: isMobile ? 14 : 15,
                          color: isDark ? Colors.white : AppColors.adminText,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          SizedBox(height: isMobile ? 10 : 14),
          child,
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    IconData? icon,
    Widget? prefixIconWidget,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(
        color: isDark ? Colors.white70 : AppColors.adminTextMuted,
        fontSize: 12,
      ),
      hintStyle: TextStyle(
        color: isDark ? Colors.white38 : AppColors.adminTextFaint,
        fontSize: 12,
      ),
      prefixIcon: prefixIconWidget ??
          (icon != null
              ? Icon(
                  icon,
                  size: 18,
                  color: isDark ? AppColors.mint : AppColors.forest.withOpacity(0.7),
                )
              : null),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.adminBorder,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: isDark ? AppColors.mint : AppColors.forest,
          width: 1.5,
        ),
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF17291F) : Colors.white,
    );
  }

  Widget _previewTableHeader(String text, {TextAlign align = TextAlign.left}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        textAlign: align,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
      ),
    );
  }

  Widget _previewTableCell(String text, {TextAlign align = TextAlign.left, bool isBold = false, bool isMuted = false}) {
    // Quotation paper preview always uses light mode document styling
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          color: isMuted ? AppColors.adminTextMuted : AppColors.adminText,
        ),
      ),
    );
  }

  Widget _previewCalcRow(String label, String value, {bool isFaint = false}) {
    // Quotation paper preview always uses light mode document styling
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isFaint ? AppColors.adminTextFaint : AppColors.adminTextMuted,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isFaint ? AppColors.adminTextFaint : AppColors.adminText,
          ),
        ),
      ],
    );
  }
}
