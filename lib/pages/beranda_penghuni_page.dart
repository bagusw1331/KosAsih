import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/formatters.dart';
import '../data/models/komplain_model.dart';
import '../data/models/pembayaran_model.dart';
import '../data/models/pengumuman_model.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../logic/billing_bloc/billing_bloc.dart';
import '../logic/billing_bloc/billing_event.dart';
import '../logic/billing_bloc/billing_state.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_bloc.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_event.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_state.dart';
import '../widgets/kosasih_bottom_nav.dart';
import 'laporan_aduan_page.dart';
import 'papan_pengumuman_page.dart';
import 'rincian_tagihan_page.dart';

/// Halaman Beranda (mode Penghuni Kos).
class BerandaKosAsihPage extends StatefulWidget {
  const BerandaKosAsihPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/beranda-penghuni';

  @override
  State<BerandaKosAsihPage> createState() => _BerandaKosAsihPageState();
}

class _BerandaKosAsihPageState extends State<BerandaKosAsihPage> {
  @override
  void initState() {
    super.initState();
    final billingBloc = context.read<BillingBloc>();
    if (billingBloc.state is BillingInitial) {
      billingBloc.add(const BillingRequested());
    }
    final ticketBloc = context.read<TicketFcmBloc>();
    if (ticketBloc.state is TicketFcmInitial) {
      ticketBloc.add(const TicketRequested());
    }
  }

  Future<void> _refreshData() async {
    context.read<BillingBloc>().add(const BillingRequested());
    context.read<TicketFcmBloc>().add(const TicketRequested());
  }

  String _statusSewaLabel(String status) {
    switch (status) {
      case 'terlambat_bayar':
        return 'Terlambat Bayar';
      case 'sedang_mudik':
        return 'Sedang Mudik';
      case 'check_out':
        return 'Check Out';
      default:
        return 'Sewa Aktif';
    }
  }

  PembayaranModel? _resolveActiveBill(
    List<PembayaranModel> bills,
    int? idUser,
    String kodeKamar,
  ) {
    if (bills.isEmpty) return null;
    if (idUser != null) {
      final userBills = bills.where((b) => b.idUser == idUser).toList();
      if (userBills.isNotEmpty) {
        final unpaid = userBills
            .where((b) => b.statusPembayaran != 'lunas')
            .toList();
        return unpaid.isNotEmpty ? unpaid.first : userBills.first;
      }
    }
    final roomBills = bills
        .where((b) => b.kodeKamar.toUpperCase() == kodeKamar.toUpperCase())
        .toList();
    if (roomBills.isNotEmpty) {
      final unpaid = roomBills
          .where((b) => b.statusPembayaran != 'lunas')
          .toList();
      return unpaid.isNotEmpty ? unpaid.first : roomBills.first;
    }
    return bills.first;
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final billingState = context.watch<BillingBloc>().state;
    final ticketState = context.watch<TicketFcmBloc>().state;

    final user = (authState is AuthSuccess && !authState.user.isPemilik)
        ? authState.user
        : null;
    final String namaUser =
        (user != null && user.namaUser.trim().isNotEmpty)
            ? user.namaUser.trim()
            : 'Bagus Wihandono';
    final String kodeKamar =
        (user?.kodeKamar != null && user!.kodeKamar!.trim().isNotEmpty)
            ? user.kodeKamar!.trim()
            : 'A-04';
    final int lantai = user?.lantai ?? 1;
    final String statusSewaText =
        _statusSewaLabel(user?.statusSewa ?? 'sewa_aktif');

    final List<PembayaranModel> bills = billingState is BillingLoaded
        ? billingState.tagihanList
        : const <PembayaranModel>[];
    final PembayaranModel? activeBill =
        _resolveActiveBill(bills, user?.idUser, kodeKamar);

    final String periodeHeader = activeBill != null
        ? 'TAGIHAN SEWA • ${activeBill.periodePembayaran.toUpperCase()}'
        : 'TAGIHAN SEWA • OKTOBER 2026';
    final String nominalTagihan = activeBill != null
        ? AppFormatters.formatRupiah(activeBill.totalTagihan)
        : 'Rp 1.200.000';
    final String jatuhTempoText = activeBill != null
        ? 'Jatuh Tempo: ${activeBill.tenggatPembayaran}'
        : 'Jatuh Tempo: 25 Okt 2026';
    final String badgeTagihan = activeBill == null
        ? 'Sisa 3 Hari'
        : switch (activeBill.statusPembayaran) {
            'lunas' => 'Lunas',
            'menunggu_verifikasi' => 'Menunggu Verifikasi',
            'terlambat' => 'Terlambat ${activeBill.hariTerlambat} Hari',
            _ => 'Belum Bayar',
          };

    final List<KomplainModel> complaints = ticketState is TicketFcmLoaded
        ? ticketState.daftarKomplain
        : const <KomplainModel>[];
    final int myOpenComplaintCount = complaints.isNotEmpty
        ? complaints
              .where(
                (c) =>
                    c.statusKomplain != 'selesai' &&
                    (user == null ||
                        c.idUser == user.idUser ||
                        c.kodeKamar.toUpperCase() == kodeKamar.toUpperCase()),
              )
              .length
        : 1;

    final List<PengumumanModel> announcements = ticketState is TicketFcmLoaded
        ? ticketState.daftarPengumuman
        : const <PengumumanModel>[];
    final int bellCount =
        announcements.isNotEmpty ? announcements.length : 2;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF4FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.apartment,
                            color: Color(0xFF1545C7),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'KosAsih',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Mode Penghuni',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                        const Expanded(child: SizedBox()),

                        // Lonceng + badge
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => Navigator.of(context)
                              .pushNamed(PapanPengumumanPage.routeName),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 6),
                                child: const Icon(
                                  Icons.notifications_none,
                                  size: 26,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              if (bellCount > 0)
                                Container(
                                  width: 16,
                                  height: 16,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEF4444),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$bellCount',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Avatar
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEEF4FF),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: Color(0xFF1545C7),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Sapaan
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Halo, $namaUser 👋',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF22C55E),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                statusSewaText,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.apartment,
                          size: 14,
                          color: Color(0xFF1545C7),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'KosAsih Residence • Kamar $kodeKamar (Lantai $lantai)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Kartu Tagihan
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF2358E0), Color(0xFF1545C7)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x401545C7),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  periodeHeader,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEDD5),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.schedule,
                                      size: 12,
                                      color: Color(0xFFC2410C),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      badgeTagihan,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFC2410C),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            nominalTagihan,
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            jatuhTempoText,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text(
                                'Periode Pembayaran',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                ),
                              ),
                              Text(
                                '80% Waktu Berjalan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Progress bar 80%
                          Container(
                            height: 7,
                            decoration: BoxDecoration(
                              color: const Color(0x40FFFFFF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 80,
                                  child: Container(
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFB923C),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                                const Expanded(flex: 20, child: SizedBox()),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () =>
                                  Navigator.of(context)
                                      .pushNamed(RincianTagihanPage.routeName),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF1545C7),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.payments, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'LIHAT & BAYAR TAGIHAN',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Judul Menu Utama
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text(
                          'Menu Utama Penghuni',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        Text(
                          'Layanan Kamar',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Menu baris 1
                    Row(
                      children: [
                        // Tagihan & Kwitansi
                        Expanded(
                          child: SizedBox(
                            height: 130,
                            child: ElevatedButton(
                              onPressed: () =>
                                  Navigator.of(context)
                                      .pushNamed(RincianTagihanPage.routeName),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF1545C7),
                                surfaceTintColor: Colors.transparent,
                                shadowColor: const Color(0x33000000),
                                padding: const EdgeInsets.all(16),
                                alignment: Alignment.topLeft,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEEF4FF),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.receipt_long,
                                      size: 22,
                                      color: Color(0xFF1545C7),
                                    ),
                                  ),
                                  const Expanded(child: SizedBox()),
                                  const Text(
                                    'Tagihan & Kwitansi',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Upload bukti & PDF',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Komplain Fasilitas (dengan badge)
                        Expanded(
                          child: SizedBox(
                            height: 130,
                            child: ElevatedButton(
                              onPressed: () =>
                                  Navigator.of(context)
                                      .pushNamed(LaporanAduanPage.routeName),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF1545C7),
                                surfaceTintColor: Colors.transparent,
                                shadowColor: const Color(0x33000000),
                                padding: const EdgeInsets.all(16),
                                alignment: Alignment.topLeft,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFEF3C7),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.work,
                                          size: 22,
                                          color: Color(0xFFF59E0B),
                                        ),
                                      ),
                                      const Expanded(child: SizedBox()),
                                      if (myOpenComplaintCount > 0)
                                        Container(
                                          width: 18,
                                          height: 18,
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFEF4444),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '$myOpenComplaintCount',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const Expanded(child: SizedBox()),
                                  const Text(
                                    'Komplain Fasilitas',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Lapor kerusakan kamar',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Menu baris 2
                    Row(
                      children: [
                        // Lapor Tamu / Izin
                        Expanded(
                          child: SizedBox(
                            height: 130,
                            child: ElevatedButton(
                              onPressed: () => ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Halaman Lapor Tamu / Izin belum tersedia.',
                                      ),
                                    ),
                                  ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF1545C7),
                                surfaceTintColor: Colors.transparent,
                                shadowColor: const Color(0x33000000),
                                padding: const EdgeInsets.all(16),
                                alignment: Alignment.topLeft,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEEF4FF),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.badge,
                                      size: 22,
                                      color: Color(0xFF1545C7),
                                    ),
                                  ),
                                  const Expanded(child: SizedBox()),
                                  const Text(
                                    'Lapor Tamu / Izin',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Izin menginap & keluar',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Aturan & Panduan
                        Expanded(
                          child: SizedBox(
                            height: 130,
                            child: ElevatedButton(
                              onPressed: () =>
                                  Navigator.of(context)
                                      .pushNamed('/aturan-denda'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF1545C7),
                                surfaceTintColor: Colors.transparent,
                                shadowColor: const Color(0x33000000),
                                padding: const EdgeInsets.all(16),
                                alignment: Alignment.topLeft,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.article,
                                      size: 22,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                  const Expanded(child: SizedBox()),
                                  const Text(
                                    'Aturan & Panduan',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Tata tertib & WiFi',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Judul Pengumuman
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pengumuman Terbaru',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(context)
                              .pushNamed(PapanPengumumanPage.routeName),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lihat Semua',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F766E),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: Color(0xFF0F766E),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Daftar Pengumuman
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: () {
                          final displayList = announcements.isNotEmpty
                              ? announcements.take(2).toList()
                              : const <PengumumanModel>[
                                  PengumumanModel(
                                    idPengumuman: 1,
                                    judulPengumuman: 'Kuras Tandon Air Utama',
                                    isiPengumuman:
                                        'Aliran air akan dimatikan sementara selama proses pengurasan berlangsung.',
                                    pinPengumuman: true,
                                    tglPengumuman:
                                        'Sabtu, 18 Okt 2026 • Pukul 09:00',
                                    kategoriPengumuman: 'Penting',
                                  ),
                                  PengumumanModel(
                                    idPengumuman: 2,
                                    judulPengumuman: 'Jadwal Laundry Pick-up',
                                    isiPengumuman:
                                        'Taruh cucian kotor di keranjang depan kamar sebelum pukul 08.00.',
                                    pinPengumuman: false,
                                    tglPengumuman: 'Kemarin',
                                    kategoriPengumuman: 'Informasi Umum',
                                  ),
                                ];
                          final List<Widget> items = <Widget>[];
                          for (int i = 0; i < displayList.length; i++) {
                            final item = displayList[i];
                            if (i > 0) {
                              items.add(
                                Container(
                                  height: 1,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  color: const Color(0xFFF3F4F6),
                                ),
                              );
                            }
                            items.add(
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () => Navigator.of(context)
                                      .pushNamed(PapanPengumumanPage.routeName),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: const Color(0xFF1545C7),
                                    surfaceTintColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    elevation: 0,
                                    padding: const EdgeInsets.all(16),
                                    alignment: Alignment.topLeft,
                                    shape: const RoundedRectangleBorder(),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: item.pinPengumuman
                                              ? const Color(0xFFEEF4FF)
                                              : const Color(0xFFDCFCE7),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          item.pinPengumuman
                                              ? Icons.campaign
                                              : Icons.local_laundry_service,
                                          size: 20,
                                          color: item.pinPengumuman
                                              ? const Color(0xFF1545C7)
                                              : const Color(0xFF15803D),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                if (item.pinPengumuman) ...[
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFFFFEDD5,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        6,
                                                      ),
                                                    ),
                                                    child: const Text(
                                                      'PENTING',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Color(
                                                          0xFFC2410C,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                ],
                                                Expanded(
                                                  child: Text(
                                                    item.judulPengumuman,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Color(0xFF111827),
                                                    ),
                                                  ),
                                                ),
                                                if (!item.pinPengumuman) ...[
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    item.tglPengumuman,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF6B7280),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item.isiPengumuman,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF6B7280),
                                              ),
                                            ),
                                            if (item.pinPengumuman) ...[
                                              const SizedBox(height: 6),
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.schedule,
                                                    size: 12,
                                                    color: Color(0xFF6B7280),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    item.tglPengumuman,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF6B7280),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }
                          return items;
                        }(),
                      ),
                    ),
                  ],
                ),
              ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const PenghuniBottomNav(currentIndex: 0),
    );
  }
}
