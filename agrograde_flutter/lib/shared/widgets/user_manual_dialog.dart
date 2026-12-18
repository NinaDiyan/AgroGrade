import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/localization/translations.dart';

enum UserManualRole { staff, admin }

class _ManualSection {
  final String titleEn;
  final String titleMs;
  final IconData icon;
  final List<String> stepsEn;
  final List<String> stepsMs;

  const _ManualSection({
    required this.titleEn,
    required this.titleMs,
    required this.icon,
    required this.stepsEn,
    required this.stepsMs,
  });
}

Future<void> showUserManualDialog(
  BuildContext context, {
  required UserManualRole role,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _UserManualDialog(role: role),
  );
}

class _UserManualDialog extends ConsumerWidget {
  final UserManualRole role;

  const _UserManualDialog({required this.role});

  static const List<_ManualSection> _staffSections = [
    _ManualSection(
      titleEn: '1. Sign In & Password Reset',
      titleMs: '1. Log Masuk & Tetapan Semula Kata Laluan',
      icon: Icons.login_rounded,
      stepsEn: [
        'Select the Staff tab on the Login screen and enter your registered Email or Username along with your Password.',
        'Tap the language pill (EN / BM) at the top-right to switch the entire app between English and Bahasa Melayu.',
        'Tap Forgot password? to receive a password reset link via your registered email.',
      ],
      stepsMs: [
        'Pilih tab Staf pada skrin Log Masuk dan masukkan Emel atau Nama Pengguna bersama Kata Laluan anda.',
        'Ketik butang bahasa (EN / BM) di penjuru kanan atas untuk menukar bahasa aplikasi antara Bahasa Inggeris dan Bahasa Melayu.',
        'Ketik Lupa kata laluan? untuk menerima pautan tetapan semula kata laluan melalui emel berdaftar.',
      ],
    ),
    _ManualSection(
      titleEn: '2. Home Dashboard',
      titleMs: '2. Papan Pemuka Utama',
      icon: Icons.home_rounded,
      stepsEn: [
        "View Today's Inspections updated in real time across Good, Ripe, Unripe, Rotten, and total daily scans.",
        'Use Quick Actions on the Home screen to launch the AI Camera Scanner, review Inspection History, or open Reports & Analytics.',
      ],
      stepsMs: [
        'Pantau Pemeriksaan Hari Ini secara masa nyata mengikut status Elok, Matang, Belum Matang, Rosak, dan jumlah imbasan harian.',
        'Gunakan Tindakan Pantas di skrin utama untuk membuka Pengimbas Kamera AI, menyemak Sejarah Pemeriksaan, atau membuka Laporan & Analitik.',
      ],
    ),
    _ManualSection(
      titleEn: '3. Scanning & Inspecting Fruit',
      titleMs: '3. Imbasan & Pemeriksaan Buah',
      icon: Icons.camera_alt_rounded,
      stepsEn: [
        'Before capturing or uploading an image, tap Select Supplier at the top of the Camera screen to pick the supplier whose incoming batch you are inspecting.',
        'Frame the fruit (Banana / Pisang or Orange / Oren) inside the viewfinder bracket, adjust zoom (1x, 2x, 4x, or pinch) if needed, and tap the shutter button or upload icon.',
        'Review the AI Vision prediction: Quality Status (Good, Ripe, Unripe, Rotten), AI confidence percentage, and selected supplier name.',
        'Tap Save to record the inspection. Each saved scan automatically deducts 1 PCS (FIFO) from that supplier\'s pending Part 1 Incoming Stock and adds +1 PCS to Part 2 Graded Stock in real time.',
      ],
      stepsMs: [
        'Sebelum menangkap atau memuat naik gambar, ketik Pilih Pembekal di bahagian atas skrin kamera untuk memilih pembekal bagi stok yang sedang diperiksa.',
        'Halakan buah (Pisang atau Oren) ke dalam bingkai pengimbas, laraskan zum (1x, 2x, 4x, atau cubit) jika perlu, dan ketik butang tangkap atau muat naik galeri.',
        'Semak keputusan Visi AI: Status Kualiti (Elok, Matang, Belum Matang, Rosak), peratusan keyakinan AI, serta nama pembekal yang dipilih.',
        'Ketik Simpan untuk merekodkan pemeriksaan. Setiap simpanan akan menolak 1 PCS secara automatik (FIFO) daripada baki Stok Masuk Bahagian 1 pembekal tersebut dan menambah +1 PCS ke Stok Diperiksa Bahagian 2 secara masa nyata.',
      ],
    ),
    _ManualSection(
      titleEn: '4. Inspection History',
      titleMs: '4. Sejarah Pemeriksaan',
      icon: Icons.history_rounded,
      stepsEn: [
        'Browse all recorded inspections sorted newest first and pull down to refresh at any time.',
        'Tap any record to view full details, fruit type, quality status, AI confidence, supplier, and pinch-to-zoom on the captured photo.',
      ],
      stepsMs: [
        'Semak semua rekod pemeriksaan yang disusun daripada terkini dan tarik ke bawah untuk memuat semula senarai.',
        'Ketik mana-mana rekod untuk melihat butiran penuh termasuk jenis buah, status kualiti, keyakinan AI, pembekal, dan zum gambar hasil tangkapan.',
      ],
    ),
    _ManualSection(
      titleEn: '5. Analytics & Reports',
      titleMs: '5. Analitik & Laporan',
      icon: Icons.bar_chart_rounded,
      stepsEn: [
        'Track inspection quality trends, fruit distribution, and daily output from your scanned batches.',
        'Export or print your inspection summary report as a formatted PDF document.',
      ],
      stepsMs: [
        'Pantau trend kualiti pemeriksaan, taburan jenis buah, dan hasil imbasan harian anda.',
        'Eksport atau cetak laporan ringkasan pemeriksaan anda dalam format dokumen PDF.',
      ],
    ),
    _ManualSection(
      titleEn: '6. Profile, Language & Theme',
      titleMs: '6. Profil, Bahasa & Tema',
      icon: Icons.person_outline_rounded,
      stepsEn: [
        'View your real-time Total Scans and average AI confidence score directly on the Profile page.',
        'Switch between Melayu and English or toggle Light Mode and Dark Mode cleanly without leaving the app.',
        'Tap User Manual anytime to reopen this guide, or tap Sign Out when ending your shift.',
      ],
      stepsMs: [
        'Lihat jumlah imbasan masa nyata dan purata skor keyakinan AI anda terus di halaman Profil.',
        'Tukar antara Bahasa Melayu dan Bahasa Inggeris atau pilih Mod Cerah / Mod Gelap bila-bila masa.',
        'Ketik Manual Pengguna untuk membuka semula panduan ini, atau ketik Log Keluar apabila tamat syif.',
      ],
    ),
  ];

  static const List<_ManualSection> _adminSections = [
    _ManualSection(
      titleEn: '1. Sign In & Admin Access',
      titleMs: '1. Log Masuk & Akses Admin',
      icon: Icons.admin_panel_settings_outlined,
      stepsEn: [
        'Switch to the Admin tab on the Login screen and sign in using your Admin email or username and password.',
        'Use Forgot password? to send a reset email, or switch app language (EN / BM) from the sidebar at any time.',
      ],
      stepsMs: [
        'Tukar ke tab Admin pada skrin Log Masuk dan log masuk menggunakan emel atau nama pengguna Admin bersama kata laluan anda.',
        'Gunakan Lupa kata laluan? untuk menghantar pautan tetapan semula, atau tukar bahasa (EN / BM) terus melalui bar sisi bila-bila masa.',
      ],
    ),
    _ManualSection(
      titleEn: '2. Executive Overview & Exports',
      titleMs: '2. Paparan Eksekutif & Eksport',
      icon: Icons.dashboard_rounded,
      stepsEn: [
        'Monitor live KPIs: Daily Inspections, Total Inspections, Defect Rate, Active Suppliers, and Revenue at Risk (calculated per unit using average weight × market price/kg for Rotten produce).',
        'Inspect Fruit Quality Breakdown by Type, Quality Distribution, and Supplier Performance charts, or click any row in the inspection log to audit photo evidence.',
        'Use Export to generate CSV, XLSX, or print-ready PDF audit reports and review past downloads in Export History.',
      ],
      stepsMs: [
        'Pantau KPI masa nyata: Pemeriksaan Harian, Jumlah Pemeriksaan, Kadar Kecacatan, Pembekal Aktif, dan Hasil Berisiko (dikira per unit bagi buah berstatus Rosak).',
        'Teliti carta Pecahan Kualiti Buah, Taburan Kualiti, dan Prestasi Pembekal, atau klik rekod aktiviti untuk menyemak bukti gambar.',
        'Gunakan butang Eksport untuk menjana laporan CSV, XLSX, atau PDF dan semak rekod muat turun terdahulu dalam Sejarah Eksport.',
      ],
    ),
    _ManualSection(
      titleEn: '3. Real-Time Inventory Management',
      titleMs: '3. Pengurusan Inventori Real-Time',
      icon: Icons.inventory_2_outlined,
      stepsEn: [
        'Part 1 (Incoming Stock): Click + Receive New Stock to log deliveries (Fruit, Supplier, DO No., Quantity, Location). Staff scans matching that supplier automatically deduct 1 PCS (FIFO) in real time, or click Inspect & Move to P2 for manual batch transfer.',
        'Part 2 (Graded Stock): View live counts split by Good, Ripe, Unripe, and Rotten plus Available / Low Stock / Out of Stock status.',
        'Use Live Sync to resynchronize Part 2 counts from Firestore inspections, and Transaction History to audit every stock addition, auto-deduct scan, transfer, update, or deletion.',
      ],
      stepsMs: [
        'Bahagian 1 (Stok Masuk): Klik + Terima Stok Baru untuk merekod penghantaran (Buah, Pembekal, No. DO, Kuantiti, Lokasi). Imbasan staf bagi pembekal tersebut akan menolak 1 PCS (FIFO) secara automatik dan masa nyata, atau klik Periksa & Masuk B2 untuk pindahan manual.',
        'Bahagian 2 (Stok Selesai Diperiksa): Pantau stok terperinci mengikut Elok, Matang, Belum Matang, dan Rosak serta status stok.',
        'Gunakan Segerak Live untuk menyegerakkan semula data Bahagian 2 dengan Firestore, dan Sejarah Transaksi untuk mengaudit setiap kemasukan, tolakan automatik, pindahan, atau kemas kini.',
      ],
    ),
    _ManualSection(
      titleEn: '4. Supplier Management',
      titleMs: '4. Pengurusan Pembekal',
      icon: Icons.local_shipping_outlined,
      stepsEn: [
        'Add, edit, activate, or deactivate farms and produce suppliers, and monitor each supplier\'s Good Rate % and total inspections.',
        'Only active suppliers (and suppliers with pending incoming stock) appear in the Staff Camera supplier selector.',
      ],
      stepsMs: [
        'Tambah, sunting, aktifkan, atau nyahaktifkan ladang dan pembekal buah serta pantau Kadar Elok % dan jumlah pemeriksaan setiap pembekal.',
        'Hanya pembekal aktif (dan pembekal dengan stok tertunggak) akan dipaparkan dalam pemilih pembekal pada skrin kamera staf.',
      ],
    ),
    _ManualSection(
      titleEn: '5. Quotation Generator',
      titleMs: '5. Penjana Sebut Harga',
      icon: Icons.request_quote_outlined,
      stepsEn: [
        'Select a registered supplier or enter details manually, add fruit items (Pisang, Oren, Epal, Betik, Mangga, Tembikai, Nanas, or custom produce), set quantity and price per kg, plus SST and logistics charges.',
        'Preview the official quotation live, save records to Firestore, download PDF, print, or reload Past Quotation Records.',
      ],
      stepsMs: [
        'Pilih pembekal berdaftar atau isi secara manual, tambah jenis buah (Pisang, Oren, Epal, Betik, Mangga, Tembikai, Nanas, atau lain-lain), tetapkan kuantiti, harga sekilo, SST, dan caj logistik.',
        'Semak pratonton sebut harga rasmi secara langsung, simpan ke Firestore, muat turun PDF, cetak, atau muatkan semula Rekod Sebut Harga Terdahulu.',
      ],
    ),
    _ManualSection(
      titleEn: '6. User Permissions',
      titleMs: '6. Kebenaran Pengguna',
      icon: Icons.group_outlined,
      stepsEn: [
        'Create Staff or Admin accounts (provisioned cleanly via secondary Firebase Auth without signing out your Admin session).',
        'Toggle account active status to immediately grant or revoke sign-in access for any user.',
      ],
      stepsMs: [
        'Daftar akaun Staf atau Admin baharu (dicipta melalui sesi Firebase Auth sekunder tanpa menamatkan sesi Admin anda).',
        'Ubah status aktif akaun pada bila-bila masa untuk membenarkan atau menyekat akses log masuk pengguna.',
      ],
    ),
    _ManualSection(
      titleEn: '7. System Settings & Diagnostics',
      titleMs: '7. Tetapan Sistem & Diagnostik',
      icon: Icons.settings_outlined,
      stepsEn: [
        'Configure global Low and Critical stock alert thresholds, email alerts, AI confidence threshold, offline mode, language, and dark/light theme.',
        'Click Save Settings to persist configuration changes to Firestore.',
        'Open Diagnostics anytime to run live ping tests against Firebase Auth, Firestore, and local offline cache.',
      ],
      stepsMs: [
        'Tetapkan had amaran stok Rendah dan Kritikal global, amaran emel, ambang keyakinan AI, mod luar talian, bahasa, dan tema paparan.',
        'Klik Simpan Tetapan untuk menyimpan konfigurasi ke dalam Firestore.',
        'Buka Diagnostik bila-bila masa untuk menguji sambungan masa nyata ke Firebase Auth, Firestore, dan cache luar talian.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;
    final sections = role == UserManualRole.staff ? _staffSections : _adminSections;

    final title = role == UserManualRole.staff
        ? t.pick('Staff User Manual', 'Manual Pengguna Staf')
        : t.pick('Admin User Manual', 'Manual Pengguna Admin');
    final subtitle = role == UserManualRole.staff
        ? t.pick(
            'Step-by-step operational guide for field quality inspectors',
            'Panduan operasi langkah demi langkah untuk pemeriksa kualiti lapangan',
          )
        : t.pick(
            'Complete administrative guide for dashboard, inventory & system controls',
            'Panduan pentadbiran lengkap untuk papan pemuka, inventori & kawalan sistem',
          );

    final bgColor = isDark ? const Color(0xFF14241B) : AppColors.beigeSurface;
    final cardBg = isDark ? const Color(0xFF1A2E23) : Colors.white;
    final borderColor = isDark ? Colors.white12 : AppColors.beigeBorder;
    final headingColor = isDark ? Colors.white : AppColors.forest;
    final mutedColor = isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.7);
    final accentColor = isDark ? AppColors.mint : AppColors.forest;

    return Dialog(
      backgroundColor: bgColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: screenSize.height * 0.84,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ───────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 14, 14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.mint.withValues(alpha: 0.16)
                          : AppColors.mintLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: accentColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: headingColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: mutedColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: t.pick('Close', 'Tutup'),
                    icon: Icon(
                      Icons.close_rounded,
                      color: mutedColor,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),

            // ── Scrollable Sections ──────────────────────────────────────────
            Flexible(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                shrinkWrap: true,
                itemCount: sections.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final sec = sections[idx];
                  final secTitle = t.isMalay ? sec.titleMs : sec.titleEn;
                  final secSteps = t.isMalay ? sec.stepsMs : sec.stepsEn;

                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor),
                    ),
                    child: Material(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(13),
                      clipBehavior: Clip.antiAlias,
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.transparent,
                        ),
                        child: ExpansionTile(
                          initiallyExpanded: idx == 0,
                          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          iconColor: accentColor,
                          collapsedIconColor: mutedColor,
                          leading: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(sec.icon, color: accentColor, size: 17),
                          ),
                          title: Text(
                            secTitle,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: headingColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          children: [
                            for (int sIdx = 0; sIdx < secSteps.length; sIdx++) ...[
                              if (sIdx > 0) const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: accentColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      secSteps[sIdx],
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: isDark
                                            ? Colors.white.withValues(alpha: 0.85)
                                            : AppColors.slate.withValues(alpha: 0.85),
                                        height: 1.45,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // ── Footer ───────────────────────────────────────────────────────
            Divider(height: 1, color: borderColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                      foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      t.pick('Close', 'Tutup'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
