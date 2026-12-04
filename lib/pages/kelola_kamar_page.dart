import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/formatters.dart';
import '../data/models/kamar_model.dart';
import '../logic/room_tenant_bloc/room_tenant_bloc.dart';
import '../logic/room_tenant_bloc/room_tenant_event.dart';
import '../logic/room_tenant_bloc/room_tenant_state.dart';
import 'komplain_fasilitas_page.dart';

/// Halaman Daftar & Kelola Kamar (mode Pemilik).
class KelolaKamarPage extends StatefulWidget {
  const KelolaKamarPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/kelola-kamar';

  @override
  State<KelolaKamarPage> createState() => _KelolaKamarPageState();
}

class _KelolaKamarPageState extends State<KelolaKamarPage> {
  final TextEditingController _searchController = TextEditingController();
  int _filterIndex = 0; // 0 = Semua, 1 = Kosong, 2 = Terisi, 3 = Perbaikan

  static const List<String> _presetFasilitas = <String>[
    'AC 1/2 PK',
    'KM Dalam',
    'Kasur Springbed',
    'Wi-Fi',
    'Lemari Pakaian',
    'Meja Belajar',
    'Water Heater',
    'Balkon',
  ];

  @override
  void initState() {
    super.initState();
    context.read<RoomTenantBloc>().add(const RoomTenantRequested());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<KamarModel> _filterRooms(List<KamarModel> rooms) {
    final query = _searchController.text.trim().toLowerCase();
    return rooms.where((kamar) {
      if (_filterIndex == 1 && kamar.statusKamar != 'siap_huni') return false;
      if (_filterIndex == 2 && kamar.statusKamar != 'terisi') return false;
      if (_filterIndex == 3 && kamar.statusKamar != 'perbaikan') return false;
      if (query.isEmpty) return true;
      return kamar.nomorKamar.toLowerCase().contains(query) ||
          kamar.tipeKamar.toLowerCase().contains(query) ||
          (kamar.namaPenghuni ?? '').toLowerCase().contains(query) ||
          kamar.fasilitas.any((f) => f.toLowerCase().contains(query));
    }).toList();
  }

  void _showSnackBar(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'siap_huni':
        return 'Siap Huni (Kosong)';
      case 'perbaikan':
        return 'Dalam Perbaikan';
      default:
        return 'Terisi';
    }
  }

  void _tampilkanFormIsiPenghuni(KamarModel kamar) {
    final namaCtrl = TextEditingController();
    final waCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final pekerjaanCtrl = TextEditingController(text: 'Mahasiswa');
    final daruratCtrl = TextEditingController();
    final tglMulaiCtrl = TextEditingController(text: '2026-10-15');
    int durasiBulan = 1;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final totalSewa = kamar.hargaSewa * durasiBulan;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1545C7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            kamar.nomorKamar,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Isi Penghuni Baru • Kamar ${kamar.nomorKamar}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              Text(
                                'Lantai ${kamar.lantai} • ${AppFormatters.formatRupiah(kamar.hargaSewa)} / bulan',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: namaCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Nama Lengkap Penghuni *',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: waCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'No. WhatsApp *',
                              hintText: '0812-xxxx-xxxx',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: pekerjaanCtrl,
                            decoration: InputDecoration(
                              labelText: 'Pekerjaan / Status',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'Email (Opsional)',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: daruratCtrl,
                            decoration: InputDecoration(
                              labelText: 'Kontak Darurat',
                              hintText: 'Ortu: 0813-xxxx',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: tglMulaiCtrl,
                            decoration: InputDecoration(
                              labelText: 'Tanggal Masuk',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: durasiBulan,
                            decoration: InputDecoration(
                              labelText: 'Durasi Sewa',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(value: 1, child: Text('1 Bulan')),
                              DropdownMenuItem(value: 3, child: Text('3 Bulan')),
                              DropdownMenuItem(value: 6, child: Text('6 Bulan')),
                              DropdownMenuItem(
                                value: 12,
                                child: Text('12 Bulan'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() => durasiBulan = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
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
                            'Total Sewa Awal',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                          Text(
                            AppFormatters.formatRupiah(totalSewa),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1545C7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Batal'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: () {
                                if (namaCtrl.text.trim().isEmpty ||
                                    waCtrl.text.trim().isEmpty) {
                                  _showSnackBar(
                                    'Nama dan nomor WhatsApp penghuni wajib diisi.',
                                  );
                                  return;
                                }
                                Navigator.of(ctx).pop();
                                context.read<RoomTenantBloc>().add(
                                  TenantAssigned(
                                    namaUser: namaCtrl.text.trim(),
                                    email: emailCtrl.text.trim(),
                                    noWa: waCtrl.text.trim(),
                                    kontakDarurat: daruratCtrl.text.trim(),
                                    pekerjaan: pekerjaanCtrl.text.trim(),
                                    idKamar: kamar.idKamar,
                                    tglMulaiSewa: tglMulaiCtrl.text.trim(),
                                    durasiBulan: durasiBulan,
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1545C7),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'DAFTARKAN PENGHUNI',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _tampilkanDetailFisik(KamarModel kamar) {
    final bool isKosong = kamar.statusKamar == 'siap_huni';
    final bool isPerbaikan = kamar.statusKamar == 'perbaikan';

    final Color badgeBg = isKosong
        ? const Color(0xFFDCFCE7)
        : isPerbaikan
        ? const Color(0xFFFEF3C7)
        : const Color(0xFFEEF4FF);
    final Color badgeFg = isKosong
        ? const Color(0xFF15803D)
        : isPerbaikan
        ? const Color(0xFFB45309)
        : const Color(0xFF1545C7);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF4FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          kamar.nomorKamar,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1545C7),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Detail Fisik Kamar ${kamar.nomorKamar}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'KosAsih Residence • Lantai ${kamar.lantai}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _statusLabel(kamar.statusKamar),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          icon: Icons.layers_outlined,
                          label: 'Posisi & Tipe Unit',
                          value: kamar.tipeKamar.trim().isNotEmpty
                              ? 'Lantai ${kamar.lantai} • ${kamar.tipeKamar}'
                              : 'Lantai ${kamar.lantai} • Unit Standar',
                        ),
                        const Divider(height: 18, color: Color(0xFFE5E7EB)),
                        _buildDetailRow(
                          icon: Icons.payments_outlined,
                          label: 'Tarif Sewa Bulanan',
                          value:
                              '${AppFormatters.formatRupiah(kamar.hargaSewa)} / bulan',
                        ),
                        const Divider(height: 18, color: Color(0xFFE5E7EB)),
                        _buildDetailRow(
                          icon: Icons.person_outline,
                          label: 'Status Penghuni',
                          value:
                              (kamar.namaPenghuni != null &&
                                  kamar.namaPenghuni!.trim().isNotEmpty)
                              ? '${kamar.namaPenghuni}${kamar.tglSelesaiSewa != null ? ' (${kamar.tglSelesaiSewa})' : ''}'
                              : 'Kosong (Siap Dipasarkan)',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'INVENTARIS & FASILITAS TERPASANG',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (kamar.fasilitas.isEmpty)
                    const Text(
                      'Belum ada data fasilitas tercatat.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kamar.fasilitas
                          .map(
                            (f) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF4FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFC7D7F8),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _iconUntukFasilitas(f),
                                    size: 14,
                                    color: const Color(0xFF1545C7),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    f,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1E3A8A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  const SizedBox(height: 16),
                  const Text(
                    'CATATAN KONDISI FISIK & PERAWATAN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kamar.adaKomplainAktif
                          ? const Color(0xFFFFF7ED)
                          : const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: kamar.adaKomplainAktif
                            ? const Color(0xFFFED7AA)
                            : const Color(0xFFBBF7D0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              kamar.adaKomplainAktif
                                  ? Icons.warning_amber_rounded
                                  : Icons.verified_outlined,
                              size: 18,
                              color: kamar.adaKomplainAktif
                                  ? const Color(0xFFC2410C)
                                  : const Color(0xFF15803D),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                kamar.adaKomplainAktif
                                    ? 'Terdapat Komplain Fasilitas Aktif ${kamar.nomorTiketKomplain ?? ''}'
                                    : 'Kondisi Fisik Baik & Terawat',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: kamar.adaKomplainAktif
                                      ? const Color(0xFFC2410C)
                                      : const Color(0xFF15803D),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          kamar.catatanKondisi?.trim().isNotEmpty == true
                              ? kamar.catatanKondisi!
                              : 'Kondisi Prima: Seluruh fasilitas berfungsi normal.',
                          style: TextStyle(
                            fontSize: 12,
                            color: kamar.adaKomplainAktif
                                ? const Color(0xFF7C2D12)
                                : const Color(0xFF166534),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Tutup'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              _tampilkanFormEditKamar(kamar);
                            },
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text(
                              'Edit Kamar Ini',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1545C7),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF1545C7)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _tampilkanFormEditKamar(KamarModel kamar) {
    final kodeCtrl = TextEditingController(text: kamar.nomorKamar);
    final tipeCtrl = TextEditingController(text: kamar.tipeKamar);
    final hargaCtrl = TextEditingController(text: '${kamar.hargaSewa}');
    final fasilitasCtrl = TextEditingController(
      text: kamar.fasilitas.join(', '),
    );
    final kondisiCtrl = TextEditingController(
      text:
          kamar.catatanKondisi ??
          'Kondisi Prima: Seluruh fasilitas berfungsi normal.',
    );

    int lantai = kamar.lantai;
    String statusKamar = kamar.statusKamar;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          List<String> currentFasilitas() => fasilitasCtrl.text
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();

          void togglePreset(String item) {
            final list = currentFasilitas();
            final idx = list.indexWhere(
              (e) => e.toLowerCase() == item.toLowerCase(),
            );
            if (idx >= 0) {
              list.removeAt(idx);
            } else {
              list.add(item);
            }
            setSheetState(() {
              fasilitasCtrl.text = list.join(', ');
            });
          }

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Icon(
                          Icons.edit_note,
                          color: Color(0xFF1545C7),
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Edit Detail Kamar ${kamar.nomorKamar}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: kodeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: 'Kode Kamar',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: lantai,
                            decoration: InputDecoration(
                              labelText: 'Lantai',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(value: 1, child: Text('Lantai 1')),
                              DropdownMenuItem(value: 2, child: Text('Lantai 2')),
                              DropdownMenuItem(value: 3, child: Text('Lantai 3')),
                            ],
                            onChanged: (val) {
                              if (val != null) setSheetState(() => lantai = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: statusKamar,
                            decoration: InputDecoration(
                              labelText: 'Status Unit',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'siap_huni',
                                child: Text('Siap Huni (Kosong)'),
                              ),
                              DropdownMenuItem(
                                value: 'terisi',
                                child: Text('Terisi'),
                              ),
                              DropdownMenuItem(
                                value: 'perbaikan',
                                child: Text('Perbaikan'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() => statusKamar = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: hargaCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Tarif / Bulan (Rp)',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: tipeCtrl,
                      decoration: InputDecoration(
                        labelText: 'Keterangan / Sayap Kamar',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Pilih Cepat Fasilitas:',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _presetFasilitas.map((item) {
                        final selected = currentFasilitas().any(
                          (f) => f.toLowerCase() == item.toLowerCase(),
                        );
                        return FilterChip(
                          label: Text(
                            item,
                            style: TextStyle(
                              fontSize: 11,
                              color: selected
                                  ? const Color(0xFF1545C7)
                                  : const Color(0xFF374151),
                            ),
                          ),
                          selected: selected,
                          selectedColor: const Color(0xFFDBEAFE),
                          checkmarkColor: const Color(0xFF1545C7),
                          onSelected: (_) => togglePreset(item),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: fasilitasCtrl,
                      maxLines: 2,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Daftar Fasilitas (pisahkan koma)',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: kondisiCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Catatan Kondisi Fisik Kamar',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Batal'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: () {
                                final kode = kodeCtrl.text.trim();
                                if (kode.isEmpty) {
                                  _showSnackBar('Kode kamar wajib diisi.');
                                  return;
                                }
                                final harga =
                                    int.tryParse(
                                      hargaCtrl.text.replaceAll(
                                        RegExp(r'\D'),
                                        '',
                                      ),
                                    ) ??
                                    kamar.hargaSewa;
                                final fasilitas = currentFasilitas();
                                Navigator.of(ctx).pop();
                                context.read<RoomTenantBloc>().add(
                                  RoomUpdated(
                                    idKamar: kamar.idKamar,
                                    nomorKamar: kode,
                                    lantai: lantai,
                                    tipeKamar: tipeCtrl.text.trim(),
                                    hargaSewa: harga,
                                    fasilitas: fasilitas,
                                    statusKamar: statusKamar,
                                    catatanKondisi: kondisiCtrl.text.trim(),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1545C7),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'SIMPAN PERUBAHAN',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _tampilkanFormTambahKamar() {
    final kodeCtrl = TextEditingController();
    final tipeCtrl = TextEditingController();
    final hargaCtrl = TextEditingController(text: '1200000');
    final fasilitasCtrl = TextEditingController(
      text: 'AC 1/2 PK, KM Dalam, Kasur Springbed, Wi-Fi',
    );
    int lantai = 1;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Tambah Unit Kamar Baru',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: kodeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Kode Kamar (misal: C-02)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: lantai,
                  decoration: const InputDecoration(
                    labelText: 'Lantai',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Lantai 1')),
                    DropdownMenuItem(value: 2, child: Text('Lantai 2')),
                    DropdownMenuItem(value: 3, child: Text('Lantai 3')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => lantai = val);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: tipeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan / Sayap Kamar',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hargaCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tarif Sewa Bulanan (Rp)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: fasilitasCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Fasilitas (pisahkan dengan koma)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final kode = kodeCtrl.text.trim();
                if (kode.isEmpty) {
                  _showSnackBar('Kode kamar wajib diisi.');
                  return;
                }
                final harga =
                    int.tryParse(hargaCtrl.text.replaceAll(RegExp(r'\D'), '')) ??
                    1200000;
                final fasilitas = fasilitasCtrl.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                Navigator.of(ctx).pop();
                context.read<RoomTenantBloc>().add(
                  RoomCreated(
                    nomorKamar: kode,
                    lantai: lantai,
                    tipeKamar: tipeCtrl.text.trim(),
                    hargaSewa: harga,
                    fasilitas: fasilitas,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1545C7),
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _konfirmasiHapus(KamarModel kamar) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Hapus Kamar ${kamar.nomorKamar}?'),
        content: const Text(
          'Unit kamar ini akan dihapus dari daftar kamar KosAsih.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<RoomTenantBloc>().add(RoomDeleted(kamar.idKamar));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RoomTenantBloc, RoomTenantState>(
      listener: (context, state) {
        if (state is RoomTenantLoaded && state.actionMessage != null) {
          _showSnackBar(state.actionMessage!);
        } else if (state is RoomTenantFailure) {
          _showSnackBar(state.message);
        }
      },
      builder: (context, state) {
        final List<KamarModel> allRooms = state is RoomTenantLoaded
            ? state.rooms
            : const <KamarModel>[];
        final totalKamar = allRooms.length;
        final jumlahTerisi = allRooms
            .where((r) => r.statusKamar == 'terisi')
            .length;
        final jumlahKosong = allRooms
            .where((r) => r.statusKamar == 'siap_huni')
            .length;
        final jumlahPerbaikan = allRooms
            .where((r) => r.statusKamar == 'perbaikan')
            .length;
        final okupansiPersen = totalKamar == 0
            ? 0
            : ((jumlahTerisi / totalKamar) * 100).round();
        final kamarList = _filterRooms(allRooms);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FB),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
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
                              'Daftar & Kelola Kamar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'KosAsih Residence • Master Data',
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
                      ElevatedButton.icon(
                        onPressed: _tampilkanFormTambahKamar,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text(
                          'Tambah',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1545C7),
                          foregroundColor: Colors.white,
                          surfaceTintColor: Colors.transparent,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 36),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const CircleAvatar(
                        radius: 17,
                        backgroundColor: Color(0xFF1545C7),
                        child: Icon(
                          Icons.person,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2358E0), Color(0xFF1545C7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x331545C7),
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: Color(0xFF4ADE80),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'STATUS KETERSEDIAAN KAMAR',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x26FFFFFF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Oktober 2026',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _buildSummaryTile(
                              icon: Icons.apartment,
                              title: 'Total Kamar',
                              value: '$totalKamar',
                              valueColor: Colors.white,
                              subtitle: 'Unit KosAsih',
                              subtitleColor: Colors.white70,
                            ),
                            const SizedBox(width: 8),
                            _buildSummaryTile(
                              icon: Icons.people_outline,
                              title: 'Terisi',
                              value: '$jumlahTerisi',
                              valueColor: Colors.white,
                              subtitle: '$okupansiPersen% Okupansi',
                              subtitleColor: const Color(0xFF4ADE80),
                            ),
                            const SizedBox(width: 8),
                            _buildSummaryTile(
                              icon: Icons.door_front_door_outlined,
                              title: 'Kosong',
                              value: '$jumlahKosong',
                              valueColor: const Color(0xFF4ADE80),
                              subtitle: 'Siap Pasarkan',
                              subtitleColor: Colors.white70,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () => context.read<RoomTenantBloc>().add(
                            const RoomTenantRequested(),
                          ),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x18FFFFFF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.sync,
                                  size: 14,
                                  color: Color(0xFF4ADE80),
                                ),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Sinkronisasi data kamar aktif',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText:
                                'Cari kode kamar (misal: A-04, B-09, AC)...',
                            hintStyle: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF9CA3AF),
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Color(0xFF6B7280),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFE5E7EB),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFF1545C7),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _filterIndex = 0);
                          },
                          icon: const Icon(
                            Icons.tune,
                            size: 20,
                            color: Color(0xFF374151),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          label: 'Semua',
                          count: totalKamar,
                          selected: _filterIndex == 0,
                          onTap: () => setState(() => _filterIndex = 0),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: 'Kosong',
                          count: jumlahKosong,
                          dotColor: const Color(0xFF22C55E),
                          selected: _filterIndex == 1,
                          onTap: () => setState(() => _filterIndex = 1),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: 'Terisi',
                          count: jumlahTerisi,
                          dotColor: const Color(0xFF1545C7),
                          selected: _filterIndex == 2,
                          onTap: () => setState(() => _filterIndex = 2),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: 'Perbaikan',
                          count: jumlahPerbaikan,
                          dotColor: const Color(0xFFF59E0B),
                          selected: _filterIndex == 3,
                          onTap: () => setState(() => _filterIndex = 3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Daftar Unit Kamar KosAsih ',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                Text(
                                  '($totalKamar Unit)',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            const Row(
                              children: [
                                Icon(
                                  Icons.sort,
                                  size: 13,
                                  color: Color(0xFF15803D),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Prioritas Kamar Kosong Teratas',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF15803D),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => _showSnackBar(
                            'Urutan kamar kosong teratas aktif.',
                          ),
                          icon: const Icon(
                            Icons.sort,
                            size: 18,
                            color: Color(0xFF4B5563),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (state is RoomTenantLoading && allRooms.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (kamarList.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: const Center(
                        child: Text(
                          'Tidak ada kamar sesuai filter.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ),
                    )
                  else
                    ...kamarList.map(
                      (kamar) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _buildRoomCard(kamar),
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
    required String title,
    required String value,
    required Color valueColor,
    required String subtitle,
    required Color subtitleColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0x1FFFFFFF),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: Colors.white70),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: subtitleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int count,
    Color? dotColor,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1545C7) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? const Color(0xFF1545C7) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Icon(
                Icons.circle,
                size: 8,
                color: selected ? Colors.white : dotColor,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : const Color(0xFF374151),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: selected ? Colors.white : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: selected
                      ? const Color(0xFF1545C7)
                      : const Color(0xFF6B7280),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomCard(KamarModel kamar) {
    final bool isKosong = kamar.statusKamar == 'siap_huni';
    final bool isPerbaikan = kamar.statusKamar == 'perbaikan';
    final String subjudul =
        kamar.namaPenghuni != null && kamar.namaPenghuni!.isNotEmpty
        ? 'Penghuni: ${kamar.namaPenghuni}${kamar.tglSelesaiSewa != null ? ' (${kamar.tglSelesaiSewa})' : ''}'
        : kamar.tipeKamar;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isKosong
                      ? const Color(0xFF1545C7)
                      : isPerbaikan
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  kamar.nomorKamar,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isKosong
                        ? Colors.white
                        : isPerbaikan
                        ? const Color(0xFFB45309)
                        : const Color(0xFF1545C7),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Kamar ${kamar.nomorKamar}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Lt. ${kamar.lantai}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subjudul,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isKosong
                      ? const Color(0xFFDCFCE7)
                      : isPerbaikan
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isKosong
                      ? '• SIAP HUNI'
                      : isPerbaikan
                      ? '• PERBAIKAN'
                      : '• TERISI',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: isKosong
                        ? const Color(0xFF15803D)
                        : isPerbaikan
                        ? const Color(0xFFB45309)
                        : const Color(0xFF1545C7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isKosong ? 'Tarif Sewa Reguler' : 'Sewa Terkontrak',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6B7280),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      AppFormatters.formatRupiah(kamar.hargaSewa),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isKosong
                            ? const Color(0xFF1545C7)
                            : const Color(0xFF111827),
                      ),
                    ),
                    const Text(
                      ' / bulan',
                      style: TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (isKosong) ...[
            const Text(
              'FASILITAS KAMAR',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: kamar.fasilitas
                .map(
                  (f) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _iconUntukFasilitas(f),
                          size: 12,
                          color: const Color(0xFF1545C7),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          f,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF374151),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: kamar.adaKomplainAktif
                ? () => Navigator.of(
                    context,
                  ).pushNamed(KomplainFasilitasPage.routeName)
                : () => _tampilkanDetailFisik(kamar),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kamar.adaKomplainAktif
                    ? const Color(0xFFFFF7ED)
                    : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: kamar.adaKomplainAktif
                      ? const Color(0xFFFED7AA)
                      : const Color(0xFFBBF7D0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        kamar.adaKomplainAktif
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_outline,
                        size: 16,
                        color: kamar.adaKomplainAktif
                            ? const Color(0xFFC2410C)
                            : const Color(0xFF15803D),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (kamar.adaKomplainAktif)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 2),
                                child: Text(
                                  '1 Komplain Fasilitas Aktif (Ketuk untuk kelola)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFC2410C),
                                  ),
                                ),
                              ),
                            Text(
                              kamar.catatanKondisi ??
                                  'Kondisi normal dan siap digunakan.',
                              style: TextStyle(
                                fontSize: 11,
                                color: kamar.adaKomplainAktif
                                    ? const Color(0xFF7C2D12)
                                    : const Color(0xFF166534),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (kamar.nomorTiketKomplain != null) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        kamar.nomorTiketKomplain!,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (isKosong) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _tampilkanFormIsiPenghuni(kamar),
                icon: const Icon(Icons.person_add_alt_1, size: 16),
                label: const Text(
                  '+ Isi Penghuni Baru',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1545C7),
                  foregroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _tampilkanDetailFisik(kamar),
                    icon: const Icon(Icons.info_outline, size: 14),
                    label: const Text(
                      'Detail Fisik',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF8FAFC),
                      foregroundColor: const Color(0xFF374151),
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: const BorderSide(color: Color(0xFFE5E7EB)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _tampilkanFormEditKamar(kamar),
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    label: const Text(
                      'Edit Kamar',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1545C7),
                      side: const BorderSide(color: Color(0xFFC7D7F8)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 38,
                  child: OutlinedButton(
                    onPressed: () => _konfirmasiHapus(kamar),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Icon(Icons.delete_outline, size: 16),
                  ),
                ),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _tampilkanDetailFisik(kamar),
                    icon: const Icon(Icons.info_outline, size: 14),
                    label: const Text(
                      'Detail Fisik',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF8FAFC),
                      foregroundColor: const Color(0xFF374151),
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: const BorderSide(color: Color(0xFFE5E7EB)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _tampilkanFormEditKamar(kamar),
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    label: const Text(
                      'Edit Kamar',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1545C7),
                      side: const BorderSide(color: Color(0xFFC7D7F8)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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

  IconData _iconUntukFasilitas(String fasilitas) {
    final lower = fasilitas.toLowerCase();
    if (lower.contains('ac')) return Icons.ac_unit;
    if (lower.contains('km') || lower.contains('shower')) {
      return Icons.bathtub_outlined;
    }
    if (lower.contains('kasur')) return Icons.bed_outlined;
    if (lower.contains('wi-fi') || lower.contains('wifi')) return Icons.wifi;
    if (lower.contains('lemari')) return Icons.door_sliding_outlined;
    if (lower.contains('meja')) return Icons.desk_outlined;
    if (lower.contains('balkon')) return Icons.balcony_outlined;
    if (lower.contains('heater')) return Icons.hot_tub_outlined;
    return Icons.check_circle_outline;
  }
}