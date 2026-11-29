import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/formatters.dart';
import '../data/models/kamar_model.dart';
import '../data/models/komplain_model.dart';
import '../data/models/pembayaran_model.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../logic/billing_bloc/billing_bloc.dart';
import '../logic/billing_bloc/billing_event.dart';
import '../logic/billing_bloc/billing_state.dart';
import '../logic/payment_verify_bloc/payment_verify_bloc.dart';
import '../logic/payment_verify_bloc/payment_verify_event.dart';
import '../logic/payment_verify_bloc/payment_verify_state.dart';
import '../logic/room_tenant_bloc/room_tenant_bloc.dart';
import '../logic/room_tenant_bloc/room_tenant_event.dart';
import '../logic/room_tenant_bloc/room_tenant_state.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_bloc.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_event.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_state.dart';
import '../widgets/kosasih_bottom_nav.dart';
import 'aturan_denda_page.dart';
import 'komplain_fasilitas_page.dart';
import 'papan_pengumuman_page.dart';
import 'verifikasi_pembayaran_page.dart';

/// Dashboard utama (mode Pemilik Kos).
class DashboardPemilikPage extends StatefulWidget {
  const DashboardPemilikPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/dashboard-pemilik';

  @override
  State<DashboardPemilikPage> createState() => _DashboardPemilikPageState();
}

class _DashboardPemilikPageState extends State<DashboardPemilikPage> {
  @override
  void initState() {
    super.initState();
    final roomBloc = context.read<RoomTenantBloc>();
    if (roomBloc.state is RoomTenantInitial) {
      roomBloc.add(const RoomTenantRequested());
    }
    final payBloc = context.read<PaymentVerifyBloc>();
    if (payBloc.state is PaymentVerifyInitial) {
      payBloc.add(const PaymentVerificationRequested());
    }
    final ticketBloc = context.read<TicketFcmBloc>();
    if (ticketBloc.state is TicketFcmInitial) {
      ticketBloc.add(const TicketRequested());
    }
    final billingBloc = context.read<BillingBloc>();
    if (billingBloc.state is BillingInitial) {
      billingBloc.add(const BillingRequested());
    }
  }

  void _navTo(BuildContext context, String routeName) {
    Navigator.of(context).pushNamed(routeName);
  }

  Future<void> _refreshAll() async {
    context.read<RoomTenantBloc>().add(const RoomTenantRequested());
    context.read<PaymentVerifyBloc>().add(const PaymentVerificationRequested());
    context.read<TicketFcmBloc>().add(const TicketRequested());
    context.read<BillingBloc>().add(const BillingRequested());
  }

  String _formatTargetJuta(int nominal) {
    if (nominal <= 0) return 'Rp 0';
    final juta = nominal / 1000000;
    return 'Rp ${juta.toStringAsFixed(1).replaceAll('.', ',')} Juta';
  }

  void _showOperationalLog(
    BuildContext context,
    List<PembayaranModel> payments,
    List<KomplainModel> complaints,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (_, controller) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: ListView(
                controller: controller,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Riwayat Operasional & Log KosAsih',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Aktivitas Pembayaran Terbaru',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (payments.isEmpty)
                    const Text(
                      'Belum ada data pembayaran tercatat.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                    )
                  else
                    ...payments.take(5).map(
                      (p) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.receipt_long,
                          color: Color(0xFF1545C7),
                        ),
                        title: Text(
                          'Kamar ${p.kodeKamar} • ${p.namaPenghuni}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${p.periodePembayaran} (${p.statusPembayaran})',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Text(
                          AppFormatters.formatRupiah(p.totalTagihan),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  const Text(
                    'Log Tiket & Komplain Fasilitas',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (complaints.isEmpty)
                    const Text(
                      'Belum ada komplain fasilitas.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                    )
                  else
                    ...complaints.take(5).map(
                      (c) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.handyman,
                          color: Color(0xFFC2410C),
                        ),
                        title: Text(
                          'Kamar ${c.kodeKamar} • ${c.judulKomplain}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${c.kodeTiket} • Status: ${c.statusKomplain}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final roomState = context.watch<RoomTenantBloc>().state;
    final payState = context.watch<PaymentVerifyBloc>().state;
    final ticketState = context.watch<TicketFcmBloc>().state;
    final billingState = context.watch<BillingBloc>().state;

    final String namaPemilik =
        (authState is AuthSuccess &&
                authState.user.isPemilik &&
                authState.user.namaUser.trim().isNotEmpty)
            ? authState.user.namaUser.trim()
            : 'Bu Asih';

    final List<KamarModel> rooms =
        roomState is RoomTenantLoaded ? roomState.rooms : const <KamarModel>[];
    final List<PembayaranModel> payments = payState is PaymentVerifyLoaded
        ? payState.daftarPembayaran
        : (billingState is BillingLoaded
              ? billingState.tagihanList
              : const <PembayaranModel>[]);
    final List<KomplainModel> complaints = ticketState is TicketFcmLoaded
        ? ticketState.daftarKomplain
        : const <KomplainModel>[];

    final int totalKamar = rooms.isNotEmpty ? rooms.length : 18;
    final int kamarTerisi = rooms.isNotEmpty
        ? rooms.where((r) => r.statusKamar == 'terisi').length
        : 16;
    final int kamarKosong = rooms.isNotEmpty
        ? rooms.where((r) => r.statusKamar == 'siap_huni').length
        : 2;

    final int pemasukanBulanIni = payments.isNotEmpty
        ? payments
              .where((p) => p.statusPembayaran == 'lunas')
              .fold<int>(0, (sum, p) => sum + p.totalTagihan)
        : 18250000;
    final int targetBulanIni = payments.isNotEmpty
        ? payments.fold<int>(0, (sum, p) => sum + p.totalTagihan)
        : 21600000;
    final int persenTercapai = targetBulanIni > 0
        ? ((pemasukanBulanIni * 100) / targetBulanIni).round().clamp(0, 100)
        : 0;

    final List<PembayaranModel> pendingVerifikasi = payments
        .where((p) => p.statusPembayaran == 'menunggu_verifikasi')
        .toList();
    final List<PembayaranModel> kamarTerlambat = payments
        .where(
          (p) =>
              p.statusPembayaran == 'terlambat' ||
              (p.statusPembayaran != 'lunas' && p.dendaPembayaran > 0),
        )
        .toList();
    final List<PembayaranModel> belumBayarList = payments
        .where(
          (p) =>
              p.statusPembayaran == 'belum_bayar' ||
              p.statusPembayaran == 'terlambat',
        )
        .toList();
    final List<KomplainModel> komplainAktif =
        complaints.where((c) => c.statusKomplain != 'selesai').toList();

    final int pendingCount =
        payments.isNotEmpty ? pendingVerifikasi.length : 2;
    final int overdueCount =
        payments.isNotEmpty ? kamarTerlambat.length : 2;
    final int belumBayarCount =
        payments.isNotEmpty ? belumBayarList.length : 2;
    final int komplainCount =
        complaints.isNotEmpty ? komplainAktif.length : 1;

    final int bellTotal = pendingCount + komplainCount;
    final int urgentCategories =
        (pendingCount > 0 ? 1 : 0) +
        (komplainCount > 0 ? 1 : 0) +
        (overdueCount > 0 ? 1 : 0);

    final String pendingSubtitle = payments.isNotEmpty
        ? (pendingVerifikasi.isNotEmpty
              ? 'Kamar ${pendingVerifikasi.take(2).map((p) => p.kodeKamar).join(' & ')} • Perlu dicek'
              : 'Semua bukti transfer sudah dicek')
        : 'Kamar A-04 & B-01 • Perlu dicek';

    final String komplainSubtitle = complaints.isNotEmpty
        ? (komplainAktif.isNotEmpty
              ? 'Kamar ${komplainAktif.first.kodeKamar} • ${komplainAktif.first.judulKomplain}'
              : 'Semua keluhan fasilitas sudah selesai')
        : 'Kamar A-04 • AC Tidak Dingin';

    final String overdueSubtitle = payments.isNotEmpty
        ? (kamarTerlambat.isNotEmpty
              ? 'Kamar ${kamarTerlambat.take(2).map((p) => p.kodeKamar).join(' & ')} • Denda aktif'
              : 'Tidak ada keterlambatan aktif')
        : 'Kamar A-06 & B-04 • Denda aktif';

    final String periodeLabel = payments.isNotEmpty
        ? payments.first.periodePembayaran
        : 'Oktober 2026';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshAll,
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
                            'Mode Pemilik',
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
                          onTap: () => _showOperationalLog(
                            context,
                            payments,
                            complaints,
                          ),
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
                              if (bellTotal > 0)
                                Container(
                                  width: 16,
                                  height: 16,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEF4444),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$bellTotal',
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
                            'Selamat Datang, $namaPemilik 👋',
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
                              const Text(
                                'Aktif Normal',
                                style: TextStyle(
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
                    Text.rich(
                      TextSpan(
                        text: 'KosAsih Residence • ',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                        children: [
                          TextSpan(
                            text: '$totalKamar Kamar',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1545C7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Kartu Pemasukan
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
                              const Expanded(
                                child: Text(
                                  'PEMASUKAN SEWA BULAN INI',
                                  style: TextStyle(
                                    fontSize: 10,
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
                                  color: const Color(0x33FFFFFF),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  periodeLabel,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            AppFormatters.formatRupiah(pemasukanBulanIni),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    text: 'Target Bulan Ini: ',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: _formatTargetJuta(targetBulanIni),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$persenTercapai% Tercapai',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF15803D),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Garis pemisah
                          Container(
                            height: 1,
                            margin: const EdgeInsets.symmetric(vertical: 16),
                            color: const Color(0x33FFFFFF),
                          ),

                          // Statistik kamar
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x1FFFFFFF),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0x33FFFFFF),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        'Terisi',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$kamarTerisi Kamar',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x1FFFFFFF),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0x33FFFFFF),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        'Kosong',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$kamarKosong Kamar',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFFFDE68A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x1FFFFFFF),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0x33FFFFFF),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        'Belum Bayar',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$belumBayarCount Kamar',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFFFDBA74),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Judul Tindakan Mendesak
                    Row(
                      children: [
                        const Icon(
                          Icons.priority_high,
                          size: 18,
                          color: Color(0xFFEF4444),
                        ),
                        const SizedBox(width: 2),
                        const Text(
                          'Tindakan Mendesak',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const Expanded(child: SizedBox()),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$urgentCategories Perlu Respon',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB91C1C),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Tindakan 1: Bukti bayar masuk
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF4FF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.verified_user,
                              size: 20,
                              color: Color(0xFF1545C7),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$pendingCount Bukti Bayar Masuk',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  pendingSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 32,
                            child: ElevatedButton(
                              onPressed: () => _navTo(
                                context,
                                VerifikasiPembayaranPage.routeName,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1545C7),
                                foregroundColor: Colors.white,
                                surfaceTintColor: Colors.transparent,
                                elevation: 0,
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Periksa',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Tindakan 2: Komplain fasilitas
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEDD5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.ac_unit,
                              size: 20,
                              color: Color(0xFFC2410C),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$komplainCount Komplain Fasilitas',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  komplainSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 32,
                            child: ElevatedButton(
                              onPressed: () => _navTo(
                                context,
                                KomplainFasilitasPage.routeName,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEEF4FF),
                                foregroundColor: const Color(0xFF1545C7),
                                surfaceTintColor: Colors.transparent,
                                elevation: 0,
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Tinjau',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Tindakan 3: Kamar terlambat
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.notifications_active,
                              size: 20,
                              color: Color(0xFFB91C1C),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$overdueCount Kamar Terlambat',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  overdueSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 32,
                            child: ElevatedButton(
                              onPressed: () =>
                                  _navTo(context, AturanDendaPage.routeName),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEEF4FF),
                                foregroundColor: const Color(0xFF1545C7),
                                surfaceTintColor: Colors.transparent,
                                elevation: 0,
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Ingatkan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Judul Menu Utama Kos
                    const Text(
                      'Menu Utama Kos',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Menu baris 1
                    Row(
                      children: [
                        // Verifikasi Bayar (badge merah)
                        Expanded(
                          child: SizedBox(
                            height: 130,
                            child: ElevatedButton(
                              onPressed: () => _navTo(
                                context,
                                VerifikasiPembayaranPage.routeName,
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
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEEF4FF),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.receipt_long,
                                          size: 22,
                                          color: Color(0xFF1545C7),
                                        ),
                                      ),
                                      const Expanded(child: SizedBox()),
                                      if (pendingCount > 0)
                                        Container(
                                          width: 18,
                                          height: 18,
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFEF4444),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '$pendingCount',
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
                                    'Verifikasi Bayar',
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
                                    'Cek struk transfer',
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

                        // Tagihan & Denda (badge oranye)
                        Expanded(
                          child: SizedBox(
                            height: 130,
                            child: ElevatedButton(
                              onPressed: () =>
                                  _navTo(context, AturanDendaPage.routeName),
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
                                          Icons.payments,
                                          size: 22,
                                          color: Color(0xFFF59E0B),
                                        ),
                                      ),
                                      const Expanded(child: SizedBox()),
                                      if (overdueCount > 0)
                                        Container(
                                          width: 18,
                                          height: 18,
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFFFEDD5),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '$overdueCount',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFFC2410C),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const Expanded(child: SizedBox()),
                                  const Text(
                                    'Tagihan & Denda',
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
                                    'Status pelunasan',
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
                        // Komplain Fasilitas (badge biru)
                        Expanded(
                          child: SizedBox(
                            height: 130,
                            child: ElevatedButton(
                              onPressed: () => _navTo(
                                context,
                                KomplainFasilitasPage.routeName,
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
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEEF4FF),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.handyman,
                                          size: 22,
                                          color: Color(0xFF1545C7),
                                        ),
                                      ),
                                      const Expanded(child: SizedBox()),
                                      if (komplainCount > 0)
                                        Container(
                                          width: 18,
                                          height: 18,
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF1545C7),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '$komplainCount',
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
                                    'Perbaikan kamar',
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

                        // Buat Pengumuman (tanpa badge)
                        Expanded(
                          child: SizedBox(
                            height: 130,
                            child: ElevatedButton(
                              onPressed: () => _navTo(
                                context,
                                PapanPengumumanPage.routeName,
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
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.campaign,
                                      size: 22,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                  const Expanded(child: SizedBox()),
                                  const Text(
                                    'Buat Pengumuman',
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
                                    'Siaran massal',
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
                    const SizedBox(height: 16),

                    // Tautan riwayat
                    Center(
                      child: ElevatedButton(
                        onPressed: () => _showOperationalLog(
                          context,
                          payments,
                          complaints,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: const Color(0xFF0F766E),
                          surfaceTintColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.history,
                              size: 16,
                              color: Color(0xFF0F766E),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Buka Riwayat Operasional & Log Lengkap',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: Color(0xFF0F766E),
                            ),
                          ],
                        ),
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
      bottomNavigationBar: PemilikBottomNav(
        currentIndex: 0,
        verifikasiBadge: pendingCount,
        komplainBadge: komplainCount,
      ),
    );
  }
}
