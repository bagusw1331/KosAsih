import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/formatters.dart';
import '../core/utils/wa_launcher.dart';
import '../data/models/pembayaran_model.dart';
import '../data/models/pengaturan_model.dart';
import '../logic/billing_bloc/billing_bloc.dart';
import '../logic/billing_bloc/billing_event.dart';
import '../logic/billing_bloc/billing_state.dart';
import '../logic/room_tenant_bloc/room_tenant_bloc.dart';
import '../logic/room_tenant_bloc/room_tenant_event.dart';
import '../logic/room_tenant_bloc/room_tenant_state.dart';

class AturanDendaPage extends StatefulWidget {
  const AturanDendaPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/aturan-denda';

  @override
  State<AturanDendaPage> createState() => _AturanDendaPageState();
}

class _AturanDendaPageState extends State<AturanDendaPage> {
  final TextEditingController _tarifCtrl = TextEditingController(text: '20000');
  bool _dendaAktif = true;
  int _tglJatuhTempo = 10;
  int _toleransiHari = 1;
  bool _syncedFromState = false;
  int _filterIndex = 0; // 0 = Terlambat Aktif, 1 = Denda Dibayar, 2 = Semua

  @override
  void initState() {
    super.initState();
    context.read<BillingBloc>().add(const BillingRequested());
    final roomTenantBloc = context.read<RoomTenantBloc>();
    if (roomTenantBloc.state is! RoomTenantLoaded) {
      roomTenantBloc.add(const RoomTenantRequested());
    }
  }

  @override
  void dispose() {
    _tarifCtrl.dispose();
    super.dispose();
  }

  void _syncRules(PengaturanModel p) {
    if (_syncedFromState) return;
    _syncedFromState = true;
    _dendaAktif = p.dendaOtomatisAktif;
    _tglJatuhTempo = p.tglJatuhTempoBulanan;
    _toleransiHari = p.batasToleransiHari;
    _tarifCtrl.text = p.tarifDendaHarian.toString();
  }

  void _simpanAturan() {
    final tarif =
        int.tryParse(_tarifCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 20000;
    context.read<BillingBloc>().add(
      BillingRulesSaved(
        dendaOtomatisAktif: _dendaAktif,
        tglJatuhTempoBulanan: _tglJatuhTempo,
        tarifDendaHarian: tarif,
        batasToleransiHari: _toleransiHari,
      ),
    );
  }

  Future<void> _kirimFcmDanWhatsApp(PembayaranModel tagihan) async {
    context.read<BillingBloc>().add(BillingReminderSent(tagihan));

    String? noWa;
    final rtState = context.read<RoomTenantBloc>().state;
    if (rtState is RoomTenantLoaded) {
      final tenant = rtState.tenants
          .where((t) => t.idUser == tagihan.idUser)
          .firstOrNull;
      noWa = tenant?.noWa;
    }

    if (noWa == null || noWa.trim().isEmpty || noWa.trim() == '-') {
      return;
    }

    final pesanWa =
        'Halo ${tagihan.namaPenghuni} (Kamar ${tagihan.kodeKamar}), '
        'pengingat tagihan sewa ${tagihan.periodePembayaran} telah melewati jatuh tempo '
        '(${tagihan.tenggatPembayaran}) selama ${tagihan.hariTerlambat} hari. '
        'Total tagihan berjalan: ${AppFormatters.formatRupiah(tagihan.totalTagihan)} '
        '(termasuk denda ${AppFormatters.formatRupiah(tagihan.dendaPembayaran)}). '
        'Mohon segera melakukan pembayaran. Terima kasih - KosAsih Residence.';

    final waStatus = await WaLauncher.openChat(
      rawPhone: noWa,
      namaPenghuni: tagihan.namaPenghuni,
      kodeKamar: tagihan.kodeKamar,
      customMessage: pesanWa,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('FCM terkirim • $waStatus')),
      );
    }
  }

  void _pilihTanggalJatuhTempo() {
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Pilih Tanggal Jatuh Tempo'),
        children: [1, 5, 10, 15, 20, 25]
            .map(
              (tgl) => SimpleDialogOption(
                onPressed: () {
                  setState(() => _tglJatuhTempo = tgl);
                  Navigator.of(ctx).pop();
                },
                child: Text('Setiap Tanggal $tgl Bulan Berjalan'),
              ),
            )
            .toList(),
      ),
    );
  }

  void _pilihToleransi() {
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Pilih Batas Toleransi'),
        children: [0, 1, 2, 3]
            .map(
              (hari) => SimpleDialogOption(
                onPressed: () {
                  setState(() => _toleransiHari = hari);
                  Navigator.of(ctx).pop();
                },
                child: Text(
                  hari == 0 ? 'Tanpa Toleransi' : 'Toleransi $hari Hari',
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  String _initials(String nama) {
    final parts = nama.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BillingBloc, BillingState>(
      listener: (context, state) {
        if (state is BillingLoaded) {
          _syncRules(state.pengaturan);
          if (state.actionMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.actionMessage!)),
            );
          }
        } else if (state is BillingFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      builder: (context, state) {
        final List<PembayaranModel> allList = state is BillingLoaded
            ? state.tagihanList
            : const <PembayaranModel>[];
        final terlambatList = allList
            .where((e) => e.statusPembayaran == 'terlambat')
            .toList();
        final dibayarList = allList
            .where(
              (e) => e.statusPembayaran == 'lunas' && e.dendaPembayaran > 0,
            )
            .toList();
        final semuaDendaList = allList
            .where(
              (e) =>
                  e.statusPembayaran == 'terlambat' || e.dendaPembayaran > 0,
            )
            .toList();

        final List<PembayaranModel> tampilList = switch (_filterIndex) {
          0 => terlambatList,
          1 => dibayarList,
          _ => semuaDendaList,
        };

        final int akumulasiDenda = terlambatList.fold<int>(
          0,
          (sum, e) => sum + e.dendaPembayaran,
        );
        final int tarifDisplay =
            int.tryParse(_tarifCtrl.text.replaceAll(RegExp(r'\D'), '')) ??
            20000;
        final String kamarRingkas = terlambatList.isEmpty
            ? 'Nihil'
            : terlambatList.map((e) => e.kodeKamar).take(2).join(' & ');

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FB),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: const Color(0xFF111827),
                            surfaceTintColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            elevation: 0,
                            padding: EdgeInsets.zero,
                            shape: const CircleBorder(),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            size: 22,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Aturan dan Tarif Denda',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'KosAsih Residence • Otomasi Penagihan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 36,
                        child: ElevatedButton(
                          onPressed: _simpanAturan,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF1545C7),
                            surfaceTintColor: Colors.transparent,
                            elevation: 0,
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            side: const BorderSide(color: Color(0xFFC7D7F8)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.save, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'Simpan',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: Color(0xFF1545C7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Kartu ringkasan denda
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF2358E0), Color(0xFF1545C7)],
                      ),
                      borderRadius: BorderRadius.circular(20),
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
                            const Icon(
                              Icons.gavel,
                              size: 14,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'RINGKASAN DENDA & JATUH TEMPO',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x33FFFFFF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Oktober 2026',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildSummaryTile(
                                icon: Icons.meeting_room,
                                label: 'Kamar',
                                mainValue: '${terlambatList.length}',
                                unit: ' Kamar',
                                sub: kamarRingkas,
                                subColor: const Color(0xFFFDBA74),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildSummaryTile(
                                icon: Icons.payments,
                                label: 'Tarif Harian',
                                mainValue:
                                    'Rp ${(tarifDisplay / 1000).round()}rb',
                                unit: '',
                                sub: 'Per Hari Telat',
                                subColor: Colors.white70,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildSummaryTile(
                                icon: Icons.trending_up,
                                label: 'Akumulasi',
                                mainValue:
                                    'Rp ${(akumulasiDenda / 1000).round()}rb',
                                unit: '',
                                sub: 'Bulan Berjalan',
                                subColor: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x1FFFFFFF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.bolt,
                                size: 14,
                                color: Color(0xFFFDE68A),
                              ),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Kalkulasi BillingBloc aktif • Pengingat H-3 & H-1 via FCM',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Judul konfigurasi
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'KONFIGURASI KEBIJAKAN DENDA OTOMATIS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ),
                      Icon(Icons.tune, size: 16, color: Color(0xFF6B7280)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Status otomasi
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
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.bolt,
                            size: 20,
                            color: Color(0xFF15803D),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Status Otomasi Denda & FCM',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Hitung denda harian otomatis saat lewat jatuh tempo',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () =>
                              setState(() => _dendaAktif = !_dendaAktif),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _dendaAktif
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _dendaAktif
                                        ? const Color(0xFF22C55E)
                                        : const Color(0xFF9CA3AF),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _dendaAktif ? 'AKTIF' : 'NONAKTIF',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: _dendaAktif
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Form konfigurasi
                  Container(
                    padding: const EdgeInsets.all(14),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.event,
                              size: 14,
                              color: Color(0xFF6B7280),
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Tanggal jatuh tempo Sewa Bulanan',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _pilihTanggalJatuhTempo,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF9FAFB),
                              foregroundColor: const Color(0xFF1545C7),
                              surfaceTintColor: Colors.transparent,
                              elevation: 0,
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Setiap Tanggal $_tglJatuhTempo Bulan Berjalan',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 20,
                                  color: Color(0xFF6B7280),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        const Row(
                          children: [
                            Icon(
                              Icons.payments,
                              size: 14,
                              color: Color(0xFF6B7280),
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Nominal Tarif Denda per Hari Keterlambatan',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _tarifCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                          decoration: InputDecoration(
                            prefixText: 'IDR   ',
                            prefixStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF6B7280),
                            ),
                            suffixText: '/hari',
                            suffixIcon: const Icon(
                              Icons.edit,
                              size: 18,
                              color: Color(0xFF1545C7),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF9FAFB),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFE5E7EB),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFE5E7EB),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        const Row(
                          children: [
                            Icon(
                              Icons.hourglass_bottom,
                              size: 14,
                              color: Color(0xFF6B7280),
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Batas Toleransi (Grace Period) & Jadwal Notifikasi',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: ElevatedButton(
                            onPressed: _pilihToleransi,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF9FAFB),
                              foregroundColor: const Color(0xFF1545C7),
                              surfaceTintColor: Colors.transparent,
                              elevation: 0,
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _toleransiHari == 0
                                            ? 'Tanpa Toleransi'
                                            : 'Toleransi $_toleransiHari Hari',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Notifikasi Otomatis H-3 & H-1 via FCM',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF6B7280),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 20,
                                  color: Color(0xFF6B7280),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Filter
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterButton(
                          'Terlambat Aktif (${terlambatList.length})',
                          selected: _filterIndex == 0,
                          showDot: true,
                          onTap: () => setState(() => _filterIndex = 0),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterButton(
                          'Denda Dibayar (${dibayarList.length})',
                          selected: _filterIndex == 1,
                          onTap: () => setState(() => _filterIndex = 1),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterButton(
                          'Semua (${semuaDendaList.length})',
                          selected: _filterIndex == 2,
                          onTap: () => setState(() => _filterIndex = 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Judul daftar kamar terkena denda
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'DAFTAR KAMAR TERKENA DENDA BERJALAN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '• ${terlambatList.length} Perlu Tindak',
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

                  if (state is BillingLoading && allList.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (tampilList.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: const Center(
                        child: Text(
                          'Tidak ada kamar terkena denda pada filter ini.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ),
                    )
                  else
                    ...tampilList.map(
                      (tagihan) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildFineCard(tagihan),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryTile({
    required IconData icon,
    required String label,
    required String mainValue,
    required String unit,
    required String sub,
    required Color subColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 11, color: Colors.white70),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: Colors.white70),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              text: mainValue,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              children: [
                if (unit.isNotEmpty)
                  TextSpan(
                    text: unit,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.normal,
                      color: Colors.white70,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: subColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(
    String label, {
    required bool selected,
    bool showDot = false,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 34,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: selected ? const Color(0xFF1545C7) : Colors.white,
          foregroundColor: selected ? Colors.white : const Color(0xFF4B5563),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          side: selected ? null : const BorderSide(color: Color(0xFFE5E7EB)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: Row(
          children: [
            if (showDot && selected) ...[
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFineCard(PembayaranModel tagihan) {
    final bool isTerlambat = tagihan.statusPembayaran == 'terlambat';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isTerlambat
              ? const Color(0xFFFECACA)
              : const Color(0xFFE5E7EB),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF4FF),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _initials(tagihan.namaPenghuni),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1545C7),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tagihan.namaPenghuni,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kamar ${tagihan.kodeKamar} • JT: ${tagihan.tenggatPembayaran}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${tagihan.hariTerlambat} HARI',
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rincian Tagihan Tertunda:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '• Sewa Pokok',
                      style: TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                    ),
                    Text(
                      AppFormatters.formatRupiah(tagihan.nominalPembayaran),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '• Denda (${tagihan.hariTerlambat} Hari)',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                    Text(
                      '+${AppFormatters.formatRupiah(tagihan.dendaPembayaran)}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, color: Color(0xFFE5E7EB)),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total Tagihan Berjalan:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                    Text(
                      AppFormatters.formatRupiah(tagihan.totalTagihan),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isTerlambat) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () => context
                          .read<BillingBloc>()
                          .add(BillingFineWaived(tagihan.idPembayaran)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF4B5563),
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.money_off, size: 14),
                          SizedBox(width: 6),
                          Text(
                            'Bebaskan Denda',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () => _kirimFcmDanWhatsApp(tagihan),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_active, size: 14),
                          SizedBox(width: 6),
                          Text(
                            'FCM & WhatsApp',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}