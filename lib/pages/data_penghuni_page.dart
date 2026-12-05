import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/formatters.dart';
import '../core/utils/wa_launcher.dart';
import '../data/models/kamar_model.dart';
import '../data/models/tamu_model.dart';
import '../data/models/user_model.dart';
import '../logic/room_tenant_bloc/room_tenant_bloc.dart';
import '../logic/room_tenant_bloc/room_tenant_event.dart';
import '../logic/room_tenant_bloc/room_tenant_state.dart';

class DataPenghuniPage extends StatefulWidget {
  const DataPenghuniPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/data-penghuni';

  @override
  State<DataPenghuniPage> createState() => _DataPenghuniPageState();
}

class _DataPenghuniPageState extends State<DataPenghuniPage> {
  final TextEditingController _searchController = TextEditingController();
  int _tabIndex = 0; // 0 = Daftar Penghuni, 1 = Laporan Tamu & Mudik
  int _filterIndex =
      0; // 0 = Semua, 1 = Lantai 1, 2 = Lantai 2, 3 = Ada Catatan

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

  void _showSnackBar(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  List<UserModel> _filterTenants(List<UserModel> tenants) {
    final query = _searchController.text.trim().toLowerCase();
    return tenants.where((t) {
      if (_filterIndex == 1 && t.lantai != 1) return false;
      if (_filterIndex == 2 && t.lantai != 2) return false;
      if (_filterIndex == 3 && t.statusSewa == 'sewa_aktif') return false;
      if (query.isEmpty) return true;
      return t.namaUser.toLowerCase().contains(query) ||
          (t.kodeKamar ?? '').toLowerCase().contains(query);
    }).toList();
  }

  List<TamuModel> _filterGuests(List<TamuModel> reports) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return reports;
    return reports.where((r) {
      return r.namaPenghuni.toLowerCase().contains(query) ||
          r.kodeKamar.toLowerCase().contains(query) ||
          (r.namaTamu ?? '').toLowerCase().contains(query);
    }).toList();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _hubungiWhatsApp(UserModel tenant) async {
    final msg = await WaLauncher.openChat(
      rawPhone: tenant.noWa,
      namaPenghuni: tenant.namaUser,
      kodeKamar: tenant.kodeKamar,
    );
    if (mounted) {
      _showSnackBar(msg);
    }
  }

  void _tampilkanFormTambahPenghuni(List<KamarModel> vacantRooms) {
    if (vacantRooms.isEmpty) {
      _showSnackBar('Semua unit kamar saat ini sudah terisi.');
      return;
    }

    final namaCtrl = TextEditingController();
    final waCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final pekerjaanCtrl = TextEditingController(text: 'Mahasiswa');
    final daruratCtrl = TextEditingController();
    final tglMulaiCtrl = TextEditingController(text: '2026-10-15');
    int selectedKamarId = vacantRooms.first.idKamar;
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
          final selectedRoom = vacantRooms.firstWhere(
            (r) => r.idKamar == selectedKamarId,
            orElse: () => vacantRooms.first,
          );
          final totalSewa = selectedRoom.hargaSewa * durasiBulan;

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
                    const Row(
                      children: [
                        Icon(
                          Icons.person_add_alt_1,
                          color: Color(0xFF1545C7),
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tambah Penghuni Baru',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: selectedKamarId,
                      decoration: InputDecoration(
                        labelText: 'Pilih Kamar Kosong *',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: vacantRooms
                          .map(
                            (r) => DropdownMenuItem<int>(
                              value: r.idKamar,
                              child: Text(
                                'Kamar ${r.nomorKamar} (Lt. ${r.lantai}) • ${AppFormatters.formatRupiah(r.hargaSewa)}/bln',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setSheetState(() => selectedKamarId = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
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
                              DropdownMenuItem(
                                value: 1,
                                child: Text('1 Bulan'),
                              ),
                              DropdownMenuItem(
                                value: 3,
                                child: Text('3 Bulan'),
                              ),
                              DropdownMenuItem(
                                value: 6,
                                child: Text('6 Bulan'),
                              ),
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
                                    idKamar: selectedKamarId,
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
                                'SIMPAN PENGHUNI',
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

  void _tampilkanFormPindahKamar(
    UserModel tenant,
    List<KamarModel> vacantRooms,
  ) {
    if (vacantRooms.isEmpty) {
      _showSnackBar('Tidak ada kamar kosong yang tersedia untuk pindah.');
      return;
    }

    int targetKamarId = vacantRooms.first.idKamar;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final targetRoom = vacantRooms.firstWhere(
            (r) => r.idKamar == targetKamarId,
            orElse: () => vacantRooms.first,
          );

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                        Icons.swap_horiz,
                        color: Color(0xFF1545C7),
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pindah Kamar • ${tenant.namaUser}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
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
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.door_back_door_outlined,
                          size: 18,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Kamar Saat Ini: Kamar ${tenant.kodeKamar ?? '-'} (Lantai ${tenant.lantai ?? 1})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF374151),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'PILIH KAMAR KOSONG TUJUAN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: targetKamarId,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: vacantRooms
                        .map(
                          (r) => DropdownMenuItem<int>(
                            value: r.idKamar,
                            child: Text(
                              'Kamar ${r.nomorKamar} • Lt. ${r.lantai} (${AppFormatters.formatRupiah(r.hargaSewa)}/bln)',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setSheetState(() => targetKamarId = val);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  if (targetRoom.fasilitas.isNotEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: targetRoom.fasilitas
                          .map(
                            (f) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF4FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                f,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1545C7),
                                ),
                              ),
                            ),
                          )
                          .toList(),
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
                              Navigator.of(ctx).pop();
                              context.read<RoomTenantBloc>().add(
                                TenantMoved(
                                  idUser: tenant.idUser,
                                  idKamarBaru: targetKamarId,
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
                              'KONFIRMASI PINDAH',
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
          );
        },
      ),
    );
  }

  void _konfirmasiCheckOut(UserModel tenant) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Check-Out ${tenant.namaUser}?'),
        content: Text(
          'Status hunian kamar ${tenant.kodeKamar ?? '-'} akan diubah menjadi Check-Out dan kamar menjadi Siap Huni.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<RoomTenantBloc>().add(
                TenantCheckedOut(tenant.idUser),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Check-Out'),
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
        final List<KamarModel> vacantRooms = allRooms
            .where((r) => r.statusKamar == 'siap_huni')
            .toList();
        final List<UserModel> allTenants = state is RoomTenantLoaded
            ? state.tenants
            : const <UserModel>[];
        final List<TamuModel> guestReports = state is RoomTenantLoaded
            ? state.guestReports
            : const <TamuModel>[];

        final activeTenants = allTenants
            .where((t) => t.statusSewa != 'check_out')
            .toList();
        final lt1Count = activeTenants.where((t) => t.lantai == 1).length;
        final lt2Count = activeTenants.where((t) => t.lantai == 2).length;
        final catatanCount = activeTenants
            .where((t) => t.statusSewa != 'sewa_aktif')
            .length;

        final tamuCount = guestReports
            .where((g) => g.jenisLaporan == 'tamu_menginap')
            .length;
        final mudikCount = guestReports
            .where((g) => g.jenisLaporan == 'izin_mudik')
            .length;

        final filteredTenants = _filterTenants(activeTenants);
        final filteredGuests = _filterGuests(guestReports);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FB),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Data Penghuni & Pantauan Tamu',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'KosAsih Residence • ${activeTenants.length} Penghuni Aktif',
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
                        height: 36,
                        child: ElevatedButton(
                          onPressed: () =>
                              _tampilkanFormTambahPenghuni(vacantRooms),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1545C7),
                            foregroundColor: Colors.white,
                            surfaceTintColor: Colors.transparent,
                            elevation: 0,
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.person_add, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'Tambah',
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
                              Icons.shield,
                              size: 14,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'RINGKASAN PENGHUNI & KEAMANAN',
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
                            _buildSummaryTile(
                              icon: Icons.groups,
                              label: 'Penghuni',
                              count: '${activeTenants.length}',
                              unit: ' Jiwa',
                              sub: 'Aktif menghuni',
                              subColor: const Color(0xFF86EFAC),
                            ),
                            const SizedBox(width: 8),
                            _buildSummaryTile(
                              icon: Icons.hotel,
                              label: 'Tamu Menginap',
                              count: '$tamuCount',
                              unit: ' Laporan',
                              sub:
                                  guestReports
                                      .where(
                                        (g) =>
                                            g.jenisLaporan == 'tamu_menginap',
                                      )
                                      .map((g) => 'Kamar ${g.kodeKamar}')
                                      .firstOrNull ??
                                  'Nihil',
                              subColor: const Color(0xFFFDE68A),
                            ),
                            const SizedBox(width: 8),
                            _buildSummaryTile(
                              icon: Icons.luggage,
                              label: 'Izin Mudik',
                              count: '$mudikCount',
                              unit: ' Kamar',
                              sub:
                                  guestReports
                                      .where(
                                        (g) => g.jenisLaporan == 'izin_mudik',
                                      )
                                      .map((g) => 'Kamar ${g.kodeKamar}')
                                      .firstOrNull ??
                                  'Nihil',
                              subColor: const Color(0xFFFDBA74),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 30,
                          child: ElevatedButton(
                            onPressed: () => context.read<RoomTenantBloc>().add(
                              const RoomTenantRequested(),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0x26FFFFFF),
                              foregroundColor: Colors.white,
                              surfaceTintColor: Colors.transparent,
                              elevation: 0,
                              minimumSize: const Size(0, 30),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.sync, size: 14),
                                SizedBox(width: 6),
                                Text(
                                  'Sinkronisasi',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: () => setState(() => _tabIndex = 0),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _tabIndex == 0
                                    ? Colors.white
                                    : Colors.transparent,
                                foregroundColor: _tabIndex == 0
                                    ? const Color(0xFF1545C7)
                                    : const Color(0xFF4B5563),
                                surfaceTintColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.groups,
                                    size: 16,
                                    color: _tabIndex == 0
                                        ? const Color(0xFF1545C7)
                                        : const Color(0xFF6B7280),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Daftar Penghuni (${activeTenants.length})',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: _tabIndex == 0
                                            ? const Color(0xFF1545C7)
                                            : const Color(0xFF6B7280),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: () => setState(() => _tabIndex = 1),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _tabIndex == 1
                                    ? Colors.white
                                    : Colors.transparent,
                                foregroundColor: _tabIndex == 1
                                    ? const Color(0xFF1545C7)
                                    : const Color(0xFF4B5563),
                                surfaceTintColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.assignment_ind,
                                    size: 16,
                                    color: _tabIndex == 1
                                        ? const Color(0xFF1545C7)
                                        : const Color(0xFF6B7280),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Laporan Tamu & Mudik',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _tabIndex == 1
                                            ? const Color(0xFF1545C7)
                                            : const Color(0xFF6B7280),
                                      ),
                                    ),
                                  ),
                                  if (guestReports.isNotEmpty) ...[
                                    const SizedBox(width: 4),
                                    Container(
                                      width: 16,
                                      height: 16,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFEF4444),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '${guestReports.length}',
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText:
                          'Cari nama penghuni, nomor kamar (misal: A-04)...',
                      hintStyle: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF9CA3AF),
                      ),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_tabIndex == 0) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterPill(
                            'Semua (${activeTenants.length})',
                            selected: _filterIndex == 0,
                            onTap: () => setState(() => _filterIndex = 0),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            'Lantai 1 ($lt1Count)',
                            selected: _filterIndex == 1,
                            onTap: () => setState(() => _filterIndex = 1),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            'Lantai 2 ($lt2Count)',
                            selected: _filterIndex == 2,
                            onTap: () => setState(() => _filterIndex = 2),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            'Ada Catatan ($catatanCount)',
                            dotColor: const Color(0xFFF59E0B),
                            selected: _filterIndex == 3,
                            onTap: () => setState(() => _filterIndex = 3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (state is RoomTenantLoading && activeTenants.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (filteredTenants.isEmpty)
                      _buildEmptyState('Tidak ada data penghuni sesuai filter.')
                    else
                      ...filteredTenants.map(
                        (tenant) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _buildTenantCard(tenant, vacantRooms),
                        ),
                      ),
                  ] else ...[
                    const SizedBox(height: 4),
                    if (filteredGuests.isEmpty)
                      _buildEmptyState(
                        'Belum ada laporan tamu atau izin mudik.',
                      )
                    else
                      ...filteredGuests.map(
                        (report) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildGuestReportCard(report),
                        ),
                      ),
                  ],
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
    required String count,
    required String unit,
    required String sub,
    required Color subColor,
  }) {
    return Expanded(
      child: Container(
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
                text: count,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                children: [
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
      ),
    );
  }

  Widget _buildFilterPill(
    String label, {
    Color? dotColor,
    required bool selected,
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
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null && !selected) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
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

  Widget _buildTenantCard(UserModel tenant, List<KamarModel> vacantRooms) {
    final bool isTerlambat = tenant.statusSewa == 'terlambat_bayar';
    final bool isMudik = tenant.statusSewa == 'sedang_mudik';

    final Color avatarBg = isTerlambat
        ? const Color(0xFFFEE2E2)
        : const Color(0xFFEEF4FF);
    final Color avatarTextColor = isTerlambat
        ? const Color(0xFFB91C1C)
        : const Color(0xFF1545C7);
    final Color badgeBg = isTerlambat
        ? const Color(0xFFFEE2E2)
        : isMudik
        ? const Color(0xFFEEF4FF)
        : const Color(0xFFDCFCE7);
    final Color badgeTextColor = isTerlambat
        ? const Color(0xFFB91C1C)
        : isMudik
        ? const Color(0xFF1545C7)
        : const Color(0xFF15803D);
    final String badgeText = isTerlambat
        ? 'TERLAMBAT BAYAR'
        : isMudik
        ? 'SEDANG MUDIK'
        : 'SEWA AKTIF';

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
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: avatarBg,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _initials(tenant.namaUser),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: avatarTextColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tenant.namaUser,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kamar ${tenant.kodeKamar ?? '-'} • Lt. ${tenant.lantai ?? 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1545C7),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: badgeTextColor,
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
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 13,
                      color: Color(0xFF6B7280),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mulai Sewa: ${tenant.tglMulaiSewa ?? '-'} • ${tenant.pekerjaan ?? 'Penghuni'}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.phone, size: 13, color: Color(0xFF6B7280)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tenant.kontakDarurat != null &&
                                tenant.kontakDarurat!.isNotEmpty
                            ? '${tenant.noWa} • ${tenant.kontakDarurat}'
                            : tenant.noWa,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: () => _konfirmasiCheckOut(tenant),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFFDC2626),
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout, size: 14),
                        SizedBox(width: 4),
                        Text(
                          'Check-Out',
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
                  height: 36,
                  child: ElevatedButton(
                    onPressed: () =>
                        _tampilkanFormPindahKamar(tenant, vacantRooms),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEEF4FF),
                      foregroundColor: const Color(0xFF1545C7),
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.swap_horiz, size: 14),
                        SizedBox(width: 4),
                        Text(
                          'Pindah',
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
                  height: 36,
                  child: ElevatedButton(
                    onPressed: () => _hubungiWhatsApp(tenant),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF15803D),
                      foregroundColor: Colors.white,
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat, size: 14),
                        SizedBox(width: 4),
                        Text(
                          'Chat WA',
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
      ),
    );
  }

  Widget _buildGuestReportCard(TamuModel report) {
    final bool isTamu = report.jenisLaporan == 'tamu_menginap';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isTamu
                      ? const Color(0xFFFFEDD5)
                      : const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isTamu ? Icons.hotel : Icons.luggage,
                  size: 18,
                  color: isTamu
                      ? const Color(0xFFC2410C)
                      : const Color(0xFF1545C7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTamu
                          ? 'Tamu Menginap • Kamar ${report.kodeKamar}'
                          : 'Izin Mudik • Kamar ${report.kodeKamar}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    Text(
                      'Penghuni: ${report.namaPenghuni}',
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
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  report.statusIzin.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (report.namaTamu != null && report.namaTamu!.isNotEmpty)
            Text(
              'Nama Tamu: ${report.namaTamu} (${report.lamaMenginapMalam} malam • ${AppFormatters.formatRupiah(report.biayaTamu)})',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF111827),
              ),
            ),
          Text(
            'Periode: ${report.tglMulai} s.d. ${report.tglSelesai}',
            style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
          ),
          if (report.keterangan != null && report.keterangan!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                report.keterangan!,
                style: const TextStyle(fontSize: 11, color: Color(0xFF374151)),
              ),
            ),
          if (report.statusIzin == 'menunggu') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _ubahStatusTamu(report, 'ditolak'),
                    icon: const Icon(Icons.close, size: 15),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    label: const Text(
                      'Tolak',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _ubahStatusTamu(report, 'disetujui'),
                    icon: const Icon(Icons.check, size: 15),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF15803D),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    label: const Text(
                      'Setujui',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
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

  /// Mengubah status laporan tamu/mudik dari sisi pemilik.
  void _ubahStatusTamu(TamuModel report, String statusBaru) {
    context.read<RoomTenantBloc>().add(
      GuestReportStatusUpdated(idTamu: report.idTamu, statusBaru: statusBaru),
    );
  }

  Widget _buildEmptyState(String pesan) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Center(
        child: Text(
          pesan,
          style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
        ),
      ),
    );
  }
}
