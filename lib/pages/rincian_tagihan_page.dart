import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/formatters.dart';
import '../data/models/pembayaran_model.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../logic/billing_bloc/billing_bloc.dart';
import '../logic/billing_bloc/billing_event.dart';
import '../logic/billing_bloc/billing_state.dart';
import '../widgets/kosasih_bottom_nav.dart';
import 'pembayaran_qris_page.dart';
import 'pembayaran_transfer_page.dart';

/// Halaman Rincian Tagihan (mode Penghuni).
class RincianTagihanPage extends StatefulWidget {
  const RincianTagihanPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/rincian-tagihan';

  @override
  State<RincianTagihanPage> createState() => _RincianTagihanPageState();
}

class _RincianTagihanPageState extends State<RincianTagihanPage> {
  /// 0 = Transfer Bank (BCA), 1 = QRIS.
  int _metode = 0;

  @override
  void initState() {
    super.initState();
    context.read<BillingBloc>().add(const BillingRequested());
  }

  void _lanjutPembayaran() {
    if (_metode == 0) {
      Navigator.of(context).pushNamed(PembayaranTransferPage.routeName);
    } else {
      Navigator.of(context).pushNamed(PembayaranQrisPage.routeName);
    }
  }

  PembayaranModel? _resolveTagihan(BillingState billingState, AuthState authState) {
    if (billingState is! BillingLoaded || billingState.tagihanList.isEmpty) {
      return null;
    }
    final int? userId = authState is AuthSuccess ? authState.user.idUser : null;
    if (userId != null) {
      final matched = billingState.tagihanList
          .where((e) => e.idUser == userId)
          .firstOrNull;
      if (matched != null) return matched;
    }
    return billingState.tagihanList
        .where((e) => e.kodeKamar == 'A-04')
        .firstOrNull ??
        billingState.tagihanList.first;
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    return BlocBuilder<BillingBloc, BillingState>(
      builder: (context, billingState) {
        final tagihan = _resolveTagihan(billingState, authState);
        final periode = tagihan?.periodePembayaran ?? 'Oktober 2026';
        final kodeKamar = tagihan?.kodeKamar ?? 'A-04';
        final namaPenghuni = tagihan?.namaPenghuni ?? 'Bagus Wihandono';
        final tenggat = tagihan?.tenggatPembayaran ?? '25 Oktober 2026';
        final hariTelat = tagihan?.hariTerlambat ?? 2;
        final sewaPokok = tagihan?.nominalPembayaran ?? 1200000;
        final biayaTamu = tagihan?.biayaTamuPembayaran ?? 50000;
        final denda = tagihan?.dendaPembayaran ?? 40000;
        final total = tagihan?.totalTagihan ?? (sewaPokok + biayaTamu + denda);
        final isTerlambat = (tagihan?.statusPembayaran ?? 'terlambat') == 'terlambat';
        final isLunas = tagihan?.statusPembayaran == 'lunas';

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: 12,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.apartment,
                    color: Color(0xFF1D4ED8),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KosAsih',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    Text(
                      'Tagihan',
                      style: TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Penghuni',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_none,
                  color: Color(0xFF1E293B),
                ),
                onPressed: () =>
                    Navigator.of(context).pushNamed('/papan-pengumuman'),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 16, left: 4),
                child: CircleAvatar(
                  radius: 15,
                  backgroundColor: Color(0xFF1D4ED8),
                  child: Icon(Icons.person, size: 16, color: Colors.white),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rincian Tagihan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.door_front_door_outlined,
                        size: 14,
                        color: Color(0xFF1D4ED8),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Kamar $kodeKamar • $namaPenghuni',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF475563),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Panel periode & status
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isLunas
                          ? const Color(0xFFF0FDF4)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isLunas
                            ? const Color(0xFFBBF7D0)
                            : const Color(0xFFFECACA),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Periode $periode',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isLunas
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isLunas
                                    ? 'LUNAS'
                                    : isTerlambat
                                        ? 'TERLAMBAT • DENDA'
                                        : 'MENUNGGU BAYAR',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: isLunas
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFFB91C1C),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              isLunas ? Icons.check_circle : Icons.event_busy,
                              size: 13,
                              color: isLunas
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB91C1C),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Jatuh tempo: $tenggat',
                              style: TextStyle(
                                fontSize: 11,
                                color: isLunas
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFFB91C1C),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if (hariTelat > 0) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Keterlambatan berjalan $hariTelat hari berturut-turut.',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF7F1D1D),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Rincian biaya
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'ID #INV-202610-$kodeKamar',
                              style: const TextStyle(
                                fontSize: 10,
                                fontFamily: 'monospace',
                                color: Color(0xFF64748B),
                              ),
                            ),
                            Text(
                              denda > 0 ? '2 Item + Denda' : 'Tagihan Bulanan',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildBiayaRow(
                          'Sewa kamar bulanan',
                          'AC, kamar mandi dalam, Wi-Fi',
                          AppFormatters.formatRupiah(sewaPokok),
                        ),
                        if (biayaTamu > 0) ...[
                          const SizedBox(height: 10),
                          _buildBiayaRow(
                            'Biaya tamu menginap',
                            '1 tamu × 1 malam',
                            AppFormatters.formatRupiah(biayaTamu),
                          ),
                        ],
                        if (denda > 0) ...[
                          const SizedBox(height: 10),
                          _buildBiayaRow(
                            'Denda keterlambatan',
                            '$hariTelat hari × Rp 20.000 per hari',
                            AppFormatters.formatRupiah(denda),
                            warnaNominal: const Color(0xFFB91C1C),
                          ),
                        ],
                        Container(
                          height: 1,
                          margin: const EdgeInsets.symmetric(vertical: 12),
                          color: const Color(0xFFE5E7EB),
                        ),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'TOTAL KESELURUHAN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                            Text(
                              AppFormatters.formatRupiah(total),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'Pilih Metode Pembayaran',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildMetodeCard(
                    index: 0,
                    icon: Icons.account_balance,
                    judul: 'Transfer Bank (BCA)',
                    sub: 'Rekening resmi KosAsih Residence',
                    badge: null,
                  ),
                  const SizedBox(height: 10),
                  _buildMetodeCard(
                    index: 1,
                    icon: Icons.qr_code_2,
                    judul: 'QRIS (Instan)',
                    sub: 'GoPay, OVO, DANA, BCA Mobile & lainnya',
                    badge: 'OTOMATIS',
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _lanjutPembayaran,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward, size: 16),
                      label: const Text(
                        'LANJUTKAN PEMBAYARAN',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: const PenghuniBottomNav(currentIndex: 1),
        );
      },
    );
  }

  Widget _buildBiayaRow(
    String judul,
    String sub,
    String nominal, {
    Color? warnaNominal,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          nominal,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: warnaNominal ?? const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildMetodeCard({
    required int index,
    required IconData icon,
    required String judul,
    required String sub,
    String? badge,
  }) {
    final bool dipilih = _metode == index;
    return InkWell(
      onTap: () => setState(() => _metode = index),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: dipilih ? const Color(0xFF1D4ED8) : const Color(0xFFE2E8F0),
            width: dipilih ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: const Color(0xFF1D4ED8)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          judul,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              dipilih ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: dipilih
                  ? const Color(0xFF1D4ED8)
                  : const Color(0xFFCBD5E1),
            ),
          ],
        ),
      ),
    );
  }
}
