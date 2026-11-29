import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/formatters.dart';
import '../data/models/tamu_model.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../logic/room_tenant_bloc/room_tenant_bloc.dart';
import '../logic/room_tenant_bloc/room_tenant_event.dart';
import '../logic/room_tenant_bloc/room_tenant_state.dart';
import '../widgets/kosasih_bottom_nav.dart';

/// Halaman Lapor Tamu Menginap & Izin Mudik (mode Penghuni).
class LaporTamuPage extends StatefulWidget {
  const LaporTamuPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/lapor-tamu';

  @override
  State<LaporTamuPage> createState() => _LaporTamuPageState();
}

class _LaporTamuPageState extends State<LaporTamuPage> {
  String _jenisLaporan = 'tamu_menginap';
  final TextEditingController _namaTamuController = TextEditingController();
  final TextEditingController _keteranganController = TextEditingController();
  int _jumlahTamu = 1;
  int _lamaMalam = 1;
  DateTime _tglMulai = DateTime.now();
  DateTime _tglSelesai = DateTime.now().add(const Duration(days: 1));

  @override
  void initState() {
    super.initState();
    final bloc = context.read<RoomTenantBloc>();
    if (bloc.state is RoomTenantInitial) {
      bloc.add(const RoomTenantRequested());
    }
  }

  @override
  void dispose() {
    _namaTamuController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  String _toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _tglMulai : _tglSelesai;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2025),
      lastDate: DateTime(2028),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _tglMulai = picked;
        if (_tglSelesai.isBefore(picked)) {
          _tglSelesai = picked.add(const Duration(days: 1));
        }
      } else {
        _tglSelesai = picked.isBefore(_tglMulai) ? _tglMulai : picked;
      }
    });
  }

  void _submitReport({
    required int idUser,
    required int idKamar,
    required String kodeKamar,
    required String namaPenghuni,
  }) {
    if (_jenisLaporan == 'tamu_menginap' &&
        _namaTamuController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mohon isi nama tamu terlebih dahulu.')),
      );
      return;
    }

    context.read<RoomTenantBloc>().add(
      GuestReportCreated(
        idUser: idUser,
        idKamar: idKamar,
        kodeKamar: kodeKamar,
        namaPenghuni: namaPenghuni,
        jenisLaporan: _jenisLaporan,
        namaTamu: _jenisLaporan == 'tamu_menginap'
            ? _namaTamuController.text.trim()
            : null,
        jumlahTamu: _jenisLaporan == 'tamu_menginap' ? _jumlahTamu : 0,
        lamaMenginapMalam: _jenisLaporan == 'tamu_menginap' ? _lamaMalam : 0,
        tglMulai: _toIsoDate(_tglMulai),
        tglSelesai: _toIsoDate(_tglSelesai),
        keterangan: _keteranganController.text.trim(),
      ),
    );
  }

  Color _statusBg(String status) {
    switch (status) {
      case 'disetujui':
      case 'selesai':
        return const Color(0xFFDCFCE7);
      case 'ditolak':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFFEF3C7);
    }
  }

  Color _statusText(String status) {
    switch (status) {
      case 'disetujui':
      case 'selesai':
        return const Color(0xFF15803D);
      case 'ditolak':
        return const Color(0xFFB91C1C);
      default:
        return const Color(0xFFB45309);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final roomState = context.watch<RoomTenantBloc>().state;

    final user = (authState is AuthSuccess && !authState.user.isPemilik)
        ? authState.user
        : null;
    final int idUser = user?.idUser ?? 12;
    final int idKamar = user?.idKamar ?? 4;
    final String kodeKamar =
        (user?.kodeKamar != null && user!.kodeKamar!.trim().isNotEmpty)
            ? user.kodeKamar!.trim()
            : 'A-04';
    final String namaPenghuni =
        (user != null && user.namaUser.trim().isNotEmpty)
            ? user.namaUser.trim()
            : 'Bagus Wihandono';

    final int estimasiBiaya = _jenisLaporan == 'tamu_menginap'
        ? 50000 * _jumlahTamu * _lamaMalam
        : 0;

    final List<TamuModel> allReports = roomState is RoomTenantLoaded
        ? roomState.guestReports
        : const <TamuModel>[];
    final List<TamuModel> myReports = allReports
        .where(
          (r) =>
              r.idUser == idUser ||
              r.kodeKamar.toUpperCase() == kodeKamar.toUpperCase(),
        )
        .toList();

    return BlocListener<RoomTenantBloc, RoomTenantState>(
      listener: (context, state) {
        if (state is RoomTenantLoaded && state.actionMessage != null) {
          _namaTamuController.clear();
          _keteranganController.clear();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.actionMessage!)),
          );
        } else if (state is RoomTenantFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: const Color(0xFFB91C1C),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0.5,
          title: const Text(
            'Lapor Tamu & Izin Mudik',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              // Formulir Pelaporan
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Formulir Kamar $kodeKamar • $namaPenghuni',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1545C7),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Tamu Menginap')),
                            selected: _jenisLaporan == 'tamu_menginap',
                            selectedColor: const Color(0xFF1545C7),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _jenisLaporan == 'tamu_menginap'
                                  ? Colors.white
                                  : const Color(0xFF374151),
                            ),
                            onSelected: (_) => setState(
                              () => _jenisLaporan = 'tamu_menginap',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Izin Mudik')),
                            selected: _jenisLaporan == 'izin_mudik',
                            selectedColor: const Color(0xFF1545C7),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _jenisLaporan == 'izin_mudik'
                                  ? Colors.white
                                  : const Color(0xFF374151),
                            ),
                            onSelected: (_) => setState(
                              () => _jenisLaporan = 'izin_mudik',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (_jenisLaporan == 'tamu_menginap') ...[
                      TextField(
                        controller: _namaTamuController,
                        decoration: InputDecoration(
                          labelText: 'Nama Lengkap Tamu',
                          hintText: 'Contoh: Rizky Ramadhan',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: _jumlahTamu,
                              decoration: InputDecoration(
                                labelText: 'Jumlah Tamu',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: const [1, 2, 3, 4]
                                  .map(
                                    (n) => DropdownMenuItem<int>(
                                      value: n,
                                      child: Text('$n Orang'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _jumlahTamu = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: _lamaMalam,
                              decoration: InputDecoration(
                                labelText: 'Lama Menginap',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: const [1, 2, 3, 4, 5, 6, 7]
                                  .map(
                                    (n) => DropdownMenuItem<int>(
                                      value: n,
                                      child: Text('$n Malam'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _lamaMalam = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickDate(isStart: true),
                            icon: const Icon(Icons.date_range, size: 16),
                            label: Text('Mulai: ${_toIsoDate(_tglMulai)}'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickDate(isStart: false),
                            icon: const Icon(Icons.event, size: 16),
                            label: Text('Selesai: ${_toIsoDate(_tglSelesai)}'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: _keteranganController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Keterangan Tambahan',
                        hintText: _jenisLaporan == 'tamu_menginap'
                            ? 'Hubungan keluarga / jam kedatangan'
                            : 'Tujuan mudik & perkiraan kembali',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_jenisLaporan == 'tamu_menginap')
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF4FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Biaya Tamu Menginap',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E3A8A),
                              ),
                            ),
                            Text(
                              AppFormatters.formatRupiah(estimasiBiaya),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1545C7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: roomState is RoomTenantLoading
                            ? null
                            : () => _submitReport(
                                idUser: idUser,
                                idKamar: idKamar,
                                kodeKamar: kodeKamar,
                                namaPenghuni: namaPenghuni,
                              ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1545C7),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: roomState is RoomTenantLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Kirim Laporan',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              const Text(
                'Riwayat Laporan Tamu & Izin',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 10),

              if (myReports.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Text(
                      'Belum ada riwayat laporan tamu atau izin mudik.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
                    ),
                  ),
                )
              else
                ...myReports.map(
                  (item) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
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
                                item.jenisLaporan == 'tamu_menginap'
                                    ? 'Tamu: ${item.namaTamu ?? '-'}'
                                    : 'Izin Mudik • Kamar ${item.kodeKamar}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _statusBg(item.statusIzin),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.statusIzin.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: _statusText(item.statusIzin),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.tglMulai} s.d. ${item.tglSelesai}'
                          '${item.biayaTamu > 0 ? ' • ${AppFormatters.formatRupiah(item.biayaTamu)}' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                        if (item.keterangan != null &&
                            item.keterangan!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.keterangan!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: const PenghuniBottomNav(
          currentIndex: 0,
          allowReselectCurrent: true,
        ),
      ),
    );
  }
}
