import 'package:dio/dio.dart';

import '../../core/network/dio_client.dart';
import '../models/kamar_model.dart';
import '../models/tamu_model.dart';
import '../models/user_model.dart';
import 'repository_exception.dart';

class RoomTenantRepository {
  RoomTenantRepository({DioClient? dioClient})
    : _dioClient = dioClient ?? DioClient.instance;

  final DioClient _dioClient;

  final List<KamarModel> _rooms = [
    const KamarModel(
      idKamar: 1,
      nomorKamar: 'A-08',
      lantai: 1,
      tipeKamar: 'KosAsih Residence Sayap Timur',
      hargaSewa: 1200000,
      fasilitas: [
        'AC 1/2 PK',
        'KM Dalam & Shower',
        'Kasur Springbed No. 2',
        'Wi-Fi 50 Mbps',
        'Lemari Pakaian',
      ],
      statusKamar: 'siap_huni',
      catatanKondisi:
          'Siap Huni: Bersih & Kunci Tersedia di Kantor (Tidak ada kerusakan fisik).',
    ),
    const KamarModel(
      idKamar: 9,
      nomorKamar: 'B-09',
      lantai: 2,
      tipeKamar: 'KosAsih Sayap Barat (View Taman)',
      hargaSewa: 1200000,
      fasilitas: [
        'AC 1/2 PK',
        'KM Dalam',
        'Meja Belajar & Kursi',
        'Kasur Springbed',
        'Wi-Fi',
      ],
      statusKamar: 'siap_huni',
      catatanKondisi:
          'Siap Huni: Sirkulasi Udara Bagus, Jendela Menghadap Taman & Kolam Ikan.',
    ),
    const KamarModel(
      idKamar: 4,
      nomorKamar: 'A-04',
      lantai: 1,
      tipeKamar: 'Kamar Utama AC • Lt 1',
      hargaSewa: 1200000,
      fasilitas: ['AC', 'KM Dalam', 'Kasur Springbed', 'Wi-Fi'],
      statusKamar: 'terisi',
      catatanKondisi:
          'AC Tidak Dingin & Menetes ke lantai. Teknisi AC dijadwalkan datang hari ini pukul 14.00 WIB.',
      namaPenghuni: 'Dimas Bagus',
      tglSelesaiSewa: 'S.d Jan 2027',
      adaKomplainAktif: true,
      nomorTiketKomplain: 'Tiket #TC-2026-088',
    ),
    const KamarModel(
      idKamar: 5,
      nomorKamar: 'B-01',
      lantai: 2,
      tipeKamar: 'Lantai 2 • Balkon Luar',
      hargaSewa: 1200000,
      fasilitas: [
        'AC',
        'KM Dalam',
        'Kasur Springbed',
        'Meja Kerja',
        'Balkon Luar',
      ],
      statusKamar: 'terisi',
      catatanKondisi:
          'Kondisi Prima: Seluruh fasilitas dan kelistrikan berfungsi dengan normal.',
      namaPenghuni: 'Sarah Kartika',
      tglSelesaiSewa: 'S.d Nov 2026',
    ),
  ];

  final List<UserModel> _tenants = [
    const UserModel(
      idUser: 12,
      namaUser: 'Bagus Wihandono',
      email: 'bagus@email.com',
      noWa: '0812-8821-9012',
      kontakDarurat: 'Ortu: 0813-9021-xxxx',
      pekerjaan: 'Mahasiswa',
      role: 'penghuni',
      idKamar: 4,
      kodeKamar: 'A-04',
      lantai: 1,
      tglMulaiSewa: '10 Jan 2026',
      statusSewa: 'sewa_aktif',
    ),
    const UserModel(
      idUser: 13,
      namaUser: 'Dimas Anggara',
      email: 'dimas@email.com',
      noWa: '0857-1123-8890',
      kontakDarurat: 'Ibu: 0856-7788-xxxx',
      pekerjaan: 'Karyawan Swasta',
      role: 'penghuni',
      idKamar: 3,
      kodeKamar: 'A-06',
      lantai: 1,
      tglMulaiSewa: '10 Mar 2026',
      statusSewa: 'terlambat_bayar',
    ),
    const UserModel(
      idUser: 14,
      namaUser: 'Andi Pratama',
      email: 'andi@email.com',
      noWa: '0821-9988-1234',
      pekerjaan: 'Mhs. Teknik',
      role: 'penghuni',
      idKamar: 6,
      kodeKamar: 'B-03',
      lantai: 2,
      tglMulaiSewa: '15 Agu 2025',
      statusSewa: 'sedang_mudik',
    ),
  ];

  final List<TamuModel> _guestReports = [
    const TamuModel(
      idTamu: 1,
      idUser: 12,
      idKamar: 4,
      jenisLaporan: 'tamu_menginap',
      namaTamu: 'Rizky Ramadhan',
      jumlahTamu: 1,
      lamaMenginapMalam: 1,
      biayaTamu: 50000,
      tglMulai: '2026-10-12',
      tglSelesai: '2026-10-13',
      keterangan: 'Saudara menginap 1 malam',
      statusIzin: 'selesai',
      kodeKamar: 'A-04',
      namaPenghuni: 'Bagus Wihandono',
    ),
    const TamuModel(
      idTamu: 2,
      idUser: 14,
      idKamar: 6,
      jenisLaporan: 'izin_mudik',
      jumlahTamu: 0,
      lamaMenginapMalam: 0,
      biayaTamu: 0,
      tglMulai: '2026-10-12',
      tglSelesai: '2026-10-20',
      keterangan: 'Izin mudik berlaku s.d. 20 Okt 2026',
      statusIzin: 'disetujui',
      kodeKamar: 'B-03',
      namaPenghuni: 'Andi Pratama',
    ),
  ];

  Future<({List<KamarModel> rooms, List<UserModel> tenants, List<TamuModel> guestReports})>
  fetchAll() async {
    if (_dioClient.isRemoteEnabled) {
      try {
        final responses = await Future.wait([
          _dioClient.dio.get<Map<String, dynamic>>('/kamar'),
          _dioClient.dio.get<Map<String, dynamic>>('/penghuni'),
          _dioClient.dio.get<Map<String, dynamic>>('/tamu'),
        ]);
        final rooms = (responses[0].data?['data'] as List<dynamic>? ?? <dynamic>[])
            .map((e) => KamarModel.fromJson(e as Map<String, dynamic>))
            .toList();
        final tenants = (responses[1].data?['data'] as List<dynamic>? ?? <dynamic>[])
            .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
            .toList();
        final guests = (responses[2].data?['data'] as List<dynamic>? ?? <dynamic>[])
            .map((e) => TamuModel.fromJson(e as Map<String, dynamic>))
            .toList();
        return (rooms: rooms, tenants: tenants, guestReports: guests);
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));
    return (
      rooms: List<KamarModel>.unmodifiable(_rooms),
      tenants: List<UserModel>.unmodifiable(_tenants),
      guestReports: List<TamuModel>.unmodifiable(_guestReports),
    );
  }

  Future<KamarModel> createRoom({
    required String nomorKamar,
    required int lantai,
    required String tipeKamar,
    required int hargaSewa,
    required List<String> fasilitas,
  }) async {
    if (nomorKamar.trim().isEmpty) {
      throw const RepositoryException('Kode kamar wajib diisi.');
    }

    if (_dioClient.isRemoteEnabled) {
      try {
        final response = await _dioClient.dio.post<Map<String, dynamic>>(
          '/kamar',
          data: <String, dynamic>{
            'nomor_kamar': nomorKamar.trim().toUpperCase(),
            'lantai': lantai,
            'tipe_kamar': tipeKamar.trim().isEmpty
                ? 'KosAsih Residence Lt. $lantai'
                : tipeKamar.trim(),
            'harga_sewa': hargaSewa,
            'fasilitas': fasilitas,
          },
        );
        return KamarModel.fromJson(
          response.data?['data'] as Map<String, dynamic>,
        );
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    final nextId = _rooms.isEmpty
        ? 1
        : _rooms.map((e) => e.idKamar).reduce((a, b) => a > b ? a : b) + 1;
    final room = KamarModel(
      idKamar: nextId,
      nomorKamar: nomorKamar.trim().toUpperCase(),
      lantai: lantai,
      tipeKamar: tipeKamar.trim().isEmpty
          ? 'KosAsih Residence Lt. $lantai'
          : tipeKamar.trim(),
      hargaSewa: hargaSewa,
      fasilitas: fasilitas,
      statusKamar: 'siap_huni',
      catatanKondisi: 'Siap Huni: Bersih & Kunci Tersedia di Kantor.',
    );
    _rooms.insert(0, room);
    return room;
  }

  Future<void> deleteRoom(int idKamar) async {
    if (_dioClient.isRemoteEnabled) {
      try {
        await _dioClient.dio.delete<void>('/kamar/$idKamar');
        return;
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    _rooms.removeWhere((r) => r.idKamar == idKamar);
  }

  Future<void> checkOutTenant(int idUser) async {
    if (_dioClient.isRemoteEnabled) {
      try {
        await _dioClient.dio.post<void>('/penghuni/$idUser/checkout');
        return;
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    final idx = _tenants.indexWhere((t) => t.idUser == idUser);
    if (idx != -1) {
      _tenants[idx] = _tenants[idx].copyWith(statusSewa: 'check_out');
    }
  }

  Future<TamuModel> createGuestReport({
    required int idUser,
    required int idKamar,
    required String kodeKamar,
    required String namaPenghuni,
    required String jenisLaporan,
    String? namaTamu,
    int jumlahTamu = 1,
    int lamaMenginapMalam = 1,
    required String tglMulai,
    required String tglSelesai,
    String? keterangan,
  }) async {
    final isGuest = jenisLaporan == 'tamu_menginap';
    if (isGuest && (namaTamu == null || namaTamu.trim().isEmpty)) {
      throw const RepositoryException(
        'Nama tamu wajib diisi untuk laporan tamu menginap.',
      );
    }

    if (_dioClient.isRemoteEnabled) {
      try {
        final response = await _dioClient.dio.post<Map<String, dynamic>>(
          '/tamu',
          data: <String, dynamic>{
            'id_user': idUser,
            'id_kamar': idKamar,
            'jenis_laporan': jenisLaporan,
            'nama_tamu': isGuest ? namaTamu?.trim() : null,
            'jumlah_tamu': isGuest ? jumlahTamu : 0,
            'lama_menginap_malam': isGuest ? lamaMenginapMalam : 0,
            'tgl_mulai': tglMulai,
            'tgl_selesai': tglSelesai,
            'keterangan': keterangan?.trim(),
          },
        );
        return TamuModel.fromJson(
          response.data?['data'] as Map<String, dynamic>,
        );
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    final nextId = _guestReports.isEmpty
        ? 1
        : _guestReports.map((e) => e.idTamu).reduce((a, b) => a > b ? a : b) +
              1;
    final biaya = isGuest
        ? 50000 *
              (jumlahTamu < 1 ? 1 : jumlahTamu) *
              (lamaMenginapMalam < 1 ? 1 : lamaMenginapMalam)
        : 0;
    final created = TamuModel(
      idTamu: nextId,
      idUser: idUser,
      idKamar: idKamar,
      jenisLaporan: jenisLaporan,
      namaTamu: isGuest ? namaTamu?.trim() : null,
      jumlahTamu: isGuest ? jumlahTamu : 0,
      lamaMenginapMalam: isGuest ? lamaMenginapMalam : 0,
      biayaTamu: biaya,
      tglMulai: tglMulai,
      tglSelesai: tglSelesai,
      keterangan: keterangan?.trim(),
      statusIzin: 'menunggu',
      kodeKamar: kodeKamar,
      namaPenghuni: namaPenghuni,
    );
    _guestReports.insert(0, created);
    return created;
  }
}
