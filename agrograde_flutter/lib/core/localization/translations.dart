import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'language_provider.dart';

/// Comprehensive localization dictionary for AgroGrade.
/// Preserves kata nama am/khas (AgroGrade, RM, fruit names like Pisang/Oren, supplier names, staff names).
class AppTranslations {
  final AppLanguage language;
  const AppTranslations(this.language);

  bool get isMalay => language == AppLanguage.malay;
  bool get isEnglish => language == AppLanguage.english;

  // ── Proper Nouns (Kata Nama Khas/Am) - Never translated ──
  String get brandName => 'AgroGrade';
  String get currency => 'RM';

  // ── Navigation (Admin & Staff) ──
  String get executiveOverview => isMalay ? 'Gambaran Eksekutif' : 'Executive Overview';
  String get supplierManagement => isMalay ? 'Pengurusan Pembekal' : 'Supplier Management';
  String get quotationGenerator => isMalay ? 'Penjana Sebut Harga' : 'Quotation Generator';
  String get inventoryMatrix => isMalay ? 'Matriks Inventori' : 'Inventory Matrix';
  String get userPermissions => isMalay ? 'Kebenaran Pengguna' : 'User Permissions';
  String get systemSettings => isMalay ? 'Tetapan Sistem' : 'System Settings';
  String get diagnostics => isMalay ? 'Diagnostik' : 'Diagnostics';
  String get lightMode => isMalay ? 'Mod Cerah' : 'Light Mode';
  String get darkMode => isMalay ? 'Mod Gelap' : 'Dark Mode';
  String get signOut => isMalay ? 'Log Keluar' : 'Sign Out';
  String get home => isMalay ? 'Laman Utama' : 'Home';
  String get scan => isMalay ? 'Imbas' : 'Scan';
  String get history => isMalay ? 'Sejarah' : 'History';
  String get reports => isMalay ? 'Laporan' : 'Reports';
  String get profile => isMalay ? 'Profil' : 'Profile';

  // ── Executive Overview Screen ──
  String get liveData => isMalay ? 'Data Langsung' : 'Live Data';
  String get liveSync => isMalay ? 'Penyegerakan Langsung' : 'Live Sync';
  String get quotation => isMalay ? 'Sebut Harga' : 'Quotation';
  String get export => isMalay ? 'Eksport' : 'Export';
  String get exportHistory => isMalay ? 'Sejarah Eksport' : 'Export History';
  String get dailyInspections => isMalay ? 'Pemeriksaan Harian' : 'Daily Inspections';
  String get totalInspections => isMalay ? 'Jumlah Pemeriksaan' : 'Total Inspections';
  String get activeSuppliers => isMalay ? 'Pembekal Aktif' : 'Active Suppliers';
  String get goodQualityRate => isMalay ? 'Kadar Kualiti Baik' : 'Good Quality Rate';
  String get defectiveRate => isMalay ? 'Kadar Kecacatan' : 'Defective Rate';
  String get defectRate => isMalay ? 'Kadar Kecacatan' : 'Defect Rate';
  String get revenueAtRisk => isMalay ? 'Hasil Berisiko' : 'Revenue at Risk';
  String get allTime => isMalay ? 'Sepanjang Masa' : 'All Time';
  String get registered => isMalay ? 'Berdaftar' : 'Registered';
  String get passed => isMalay ? 'lulus' : 'passed';
  String get rejected => isMalay ? 'ditolak' : 'rejected';
  String get qualityDistribution => isMalay ? 'Taburan Kualiti' : 'Quality Distribution';
  String get supplierPerformance => isMalay ? 'Prestasi Pembekal' : 'Supplier Performance';
  String get goodVsDefectiveRate => isMalay ? 'Kadar Baik lwn. Cacat (%)' : 'Good vs. Defective rate (%)';
  String get fruitQualityBreakdown => isMalay ? 'Pecahan Kualiti Mengikut Jenis Buah' : 'Fruit Quality Breakdown by Type';
  String get fruitQualityBreakdownSubtitle => isMalay
      ? 'Bilangan setiap jenis buah mengikut status kualiti (Elok, Matang (Elok), Belum Matang (Elok), Rosak)'
      : 'Count of each fruit type by quality status (Good, Ripe (Good), Unripe (Good), Rotten)';
  String get recentInspectionActivity => isMalay ? 'Aktiviti Pemeriksaan Terkini' : 'Recent Inspection Activity';
  String get viewAll => isMalay ? 'Lihat Semua →' : 'View All →';
  String get good => isMalay ? 'Elok' : 'Good';
  String get ripe => isMalay ? 'Matang (Elok)' : 'Ripe (Good)';
  String get unripe => isMalay ? 'Belum Matang (Elok)' : 'Unripe (Good)';
  String get rotten => isMalay ? 'Rosak' : 'Rotten';
  String get units => isMalay ? 'unit' : 'units';
  String get total => isMalay ? 'Jumlah' : 'Total';
  String get noData => isMalay ? 'Tiada Data' : 'No Data';
  String get noInspectionRecords => isMalay ? 'Tiada rekod pemeriksaan lagi.' : 'No inspection records available yet.';
  String get noFruitRecords => isMalay ? 'Tiada rekod pemeriksaan buah.' : 'No fruit inspection records available';
  String get noSupplierRecords => isMalay ? 'Tiada rekod prestasi pembekal dijumpai' : 'No supplier performance records found';
  String get defect => isMalay ? 'Cacat' : 'Defect';
  String get deleteTheseRecords => isMalay ? 'Padam Rekod Ini' : 'Delete These Records';
  String get optimalDefect => isMalay ? 'Optimal (<5%)' : 'Optimal (<5%)';
  String get alertDefect => isMalay ? '>5% Makluman' : '>5% Alert';
  String get activeStatus => isMalay ? 'Aktif' : 'Active';
  String get riskWord => isMalay ? 'Risiko' : 'Risk';
  String get lossWord => isMalay ? 'kerugian' : 'loss';

  // ── Settings Screen ──
  String get configureGlobal => isMalay ? 'Konfigurasikan tingkah laku aplikasi global' : 'Configure global application behaviour';
  String get saveSettings => isMalay ? 'Simpan Tetapan' : 'Save Settings';
  String get languageTitle => isMalay ? 'Bahasa / Language' : 'Language / Bahasa';
  String get selectLanguage => isMalay ? 'Pilih bahasa paparan aplikasi' : 'Select application display language';
  String get inventoryThresholds => isMalay ? 'Had Makluman Inventori' : 'Inventory Alert Thresholds';
  String get inventoryThresholdsDesc => isMalay
      ? 'Tetapkan had stok lalai untuk pengiraan status. Ini terpakai untuk semua varieti buah.'
      : 'Set the default stock thresholds for status calculations. These apply to all fruit varieties in the system.';
  String get lowAlertThreshold => isMalay ? 'Had Makluman Rendah' : 'Low Alert Threshold';
  String get criticalAlertThreshold => isMalay ? 'Had Makluman Kritikal' : 'Critical Alert Threshold';
  String get notifications => isMalay ? 'Pemberitahuan' : 'Notifications';
  String get emailAlerts => isMalay ? 'Makluman Emel' : 'Email Alerts';
  String get emailAlertsDesc => isMalay ? 'Hantar laporan kecacatan melalui emel' : 'Send defect reports via email';
  String get aiGrading => isMalay ? 'Penggredan AI' : 'AI Grading';
  String get autoGrading => isMalay ? 'Penggredan Automatik' : 'Auto-Grading';
  String get autoGradingDesc => isMalay ? 'Gred secara automatik selepas imbasan' : 'Automatically grade after scan';
  String get confidenceThreshold => isMalay ? 'Had Tahap Keyakinan' : 'Confidence Threshold';
  String get confidenceThresholdDesc => isMalay
      ? 'Tahap keyakinan minimum untuk menerima hasil penggredan'
      : 'Minimum confidence required to accept a grading result';
  String get dataAndSync => isMalay ? 'Data & Penyegerakan' : 'Data & Sync';
  String get offlineMode => isMalay ? 'Mod Luar Talian' : 'Offline Mode';
  String get offlineModeDesc => isMalay ? 'Simpan data cache untuk kegunaan luar talian' : 'Cache data for offline use';
  String get settingsSaved => isMalay ? 'Tetapan berjaya disimpan!' : 'Settings saved successfully';
  String get settingsError => isMalay ? 'Ralat menyimpan tetapan' : 'Error saving settings';

  // ── Staff & Common Screens ──
  String get welcomeBack => isMalay ? 'Selamat kembali' : 'Welcome back';
  String get todaysScans => isMalay ? 'Imbasan Hari Ini' : "Today's Scans";
  String get newInspection => isMalay ? 'Pemeriksaan Baharu' : 'New Inspection';
  String get accuracy => isMalay ? 'Ketepatan' : 'Accuracy';
  String get totalScans => isMalay ? 'Jumlah Imbasan' : 'Total Scans';
  String get themeMode => isMalay ? 'Mod Tema' : 'Theme Mode';
  String get darkModeActive => isMalay ? 'Mod Gelap (Aktif)' : 'Dark Mode (Active)';
  String get lightModeActive => isMalay ? 'Mod Cerah (Aktif)' : 'Light Mode (Active)';
  String get saveAsPdf => isMalay ? 'Simpan sebagai PDF' : 'Save as PDF';
  String get printReport => isMalay ? 'Cetak Laporan' : 'Print Report';
  String get cancel => isMalay ? 'Batal' : 'Cancel';
  String get delete => isMalay ? 'Padam' : 'Delete';
  String get close => isMalay ? 'Tutup' : 'Close';
  String get save => isMalay ? 'Simpan' : 'Save';
  String get edit => isMalay ? 'Sunting' : 'Edit';
  String get add => isMalay ? 'Tambah' : 'Add';
  String get search => isMalay ? 'Cari' : 'Search';
  String get all => isMalay ? 'Semua' : 'All';
  String get status => isMalay ? 'Status' : 'Status';
  String get actions => isMalay ? 'Tindakan' : 'Actions';
  String get loading => isMalay ? 'Memuatkan...' : 'Loading...';
  String get retry => isMalay ? 'Cuba Semula' : 'Retry';
  String get confirm => isMalay ? 'Sahkan' : 'Confirm';
  String get refresh => isMalay ? 'Segar Semula' : 'Refresh';
  String get date => isMalay ? 'Tarikh' : 'Date';
  String get location => isMalay ? 'Lokasi' : 'Location';
  String get supplier => isMalay ? 'Pembekal' : 'Supplier';
  String get quantity => isMalay ? 'Kuantiti' : 'Quantity';
  String get notes => isMalay ? 'Nota' : 'Notes';
  String get yes => isMalay ? 'Ya' : 'Yes';
  String get no => isMalay ? 'Tidak' : 'No';

  /// Inline bilingual selector helper
  String pick(String en, String ms) => isMalay ? ms : en;

  /// Translate canonical fruit quality grade ('Good', 'Ripe', 'Unripe', 'Rotten')
  String translateGrade(String grade) {
    switch (grade.trim().toLowerCase()) {
      case 'good':
      case 'elok':
      case 'baik':
        return good;
      case 'ripe':
      case 'matang':
      case 'matang (elok)':
      case 'ripe (good)':
      case 'ranum':
        return ripe;
      case 'unripe':
      case 'belum matang':
      case 'belum_matang':
      case 'belum matang (elok)':
      case 'unripe (good)':
      case 'muda':
        return unripe;
      case 'rotten':
      case 'rosak':
        return rotten;
      default:
        return grade;
    }
  }

  /// Translate canonical Part 2 stock status ('Available', 'Low Stock', 'Out of Stock', 'Critical')
  String translateStockStatus(String stockStatus) {
    switch (stockStatus.trim().toLowerCase()) {
      case 'available':
        return isMalay ? 'Tersedia' : 'Available';
      case 'low stock':
        return isMalay ? 'Stok Rendah' : 'Low Stock';
      case 'out of stock':
        return isMalay ? 'Kehabisan Stok' : 'Out of Stock';
      case 'critical':
        return isMalay ? 'Kritikal' : 'Critical';
      default:
        return stockStatus;
    }
  }

  /// Translate canonical Part 1 incoming inspection status
  String translateIncomingStatus(String incomingStatus) {
    switch (incomingStatus.trim().toLowerCase()) {
      case 'menunggu pemeriksaan':
      case 'pending inspection':
        return isMalay ? 'Menunggu Pemeriksaan' : 'Pending Inspection';
      case 'sedang diperiksa':
      case 'in progress':
        return isMalay ? 'Sedang Diperiksa' : 'In Progress';
      case 'selesai':
      case 'completed':
        return isMalay ? 'Selesai' : 'Completed';
      default:
        return incomingStatus;
    }
  }

  /// Translate canonical user role ('admin', 'staff')
  String translateRole(String role) {
    switch (role.trim().toLowerCase()) {
      case 'admin':
        return 'Admin';
      case 'staff':
        return isMalay ? 'Staf' : 'Staff';
      default:
        return role;
    }
  }

  /// General lookup translation helper
  String tr(String key) {
    if (isEnglish) return key;
    switch (key.trim()) {
      case 'Executive Overview':
        return executiveOverview;
      case 'Supplier Management':
        return supplierManagement;
      case 'Quotation Generator':
        return quotationGenerator;
      case 'Inventory Matrix':
        return inventoryMatrix;
      case 'User Permissions':
        return userPermissions;
      case 'System Settings':
        return systemSettings;
      case 'Diagnostics':
        return diagnostics;
      case 'Daily Inspections':
        return dailyInspections;
      case 'Total Inspections':
        return totalInspections;
      case 'Active Suppliers':
        return activeSuppliers;
      case 'Good Quality Rate':
        return goodQualityRate;
      case 'Defective Rate':
        return defectiveRate;
      case 'Revenue at Risk':
        return revenueAtRisk;
      case 'Quality Distribution':
        return qualityDistribution;
      case 'Supplier Performance':
        return supplierPerformance;
      case 'Good':
        return good;
      case 'Ripe':
        return ripe;
      case 'Unripe':
        return unripe;
      case 'Rotten':
        return rotten;
      case 'Save Settings':
        return saveSettings;
      case 'Sign Out':
        return signOut;
      case 'Light Mode':
        return lightMode;
      case 'Dark Mode':
        return darkMode;
      case 'Export':
        return export;
      case 'Export History':
        return exportHistory;
      case 'Quotation':
        return quotation;
      default:
        return key;
    }
  }
}

final translationsProvider = Provider<AppTranslations>((ref) {
  final lang = ref.watch(languageProvider);
  return AppTranslations(lang);
});
