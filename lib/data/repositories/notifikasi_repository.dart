import 'package:dio/dio.dart';

import '../../core/network/dio_client.dart';
import '../models/notifikasi_model.dart';
import 'repository_exception.dart';

/// Repository notifikasi: daftar riwayat dan tandai sudah dibaca.
class NotifikasiRepository {
  NotifikasiRepository({DioClient? dioClient})
    : _dioClient = dioClient ?? DioClient.instance;

  final DioClient _dioClient;

  final List<NotifikasiModel> _sample = const <NotifikasiModel>[
    NotifikasiModel(
      idNotifikasi: 1,
      idUserTujuan: 12,
      judul: 'Pengingat Tagihan Oktober',
      pesan: 'Tagihan sewa Oktober 2026 sebesar Rp 1.290.000 sedang menunggu verifikasi bendahara.',
      tipe: 'pembayaran',
      targetId: 101,
      sudahDibaca: false,
    ),
    NotifikasiModel(
      idNotifikasi: 2,
      idUserTujuan: 12,
      judul: 'Jadwal Teknisi AC',
      pesan: 'Teknisi AC CV Sentosa Dingin dijadwalkan datang hari ini pukul 14.00 WIB.',
      tipe: 'komplain',
      targetId: 14,
      sudahDibaca: false,
    ),
    NotifikasiModel(
      idNotifikasi: 3,
      idUserTujuan: 12,
      judul: 'Pengumuman Baru: Jadwal Pengurasan Tandon Air',
      pesan: 'Jumat, 16 Okt 2026 pukul 09.00 - 11.30 WIB akan dilakukan pengurasan tandon air utama.',
      tipe: 'pengumuman',
      targetId: 1,
      sudahDibaca: true,
    ),
  ];

  Future<List<NotifikasiModel>> fetchDaftarNotifikasi() async {
    if (_dioClient.isRemoteEnabled) {
      try {
        final response = await _dioClient.dio.get<Map<String, dynamic>>(
          '/notifikasi',
        );
        final rawList = response.data?['data'] as List<dynamic>? ?? <dynamic>[];
        return rawList
            .map((e) => NotifikasiModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    return List<NotifikasiModel>.unmodifiable(_sample);
  }

  Future<void> tandaiSudahDibaca(int idNotifikasi) async {
    if (_dioClient.isRemoteEnabled) {
      try {
        await _dioClient.dio.patch<void>('/notifikasi/$idNotifikasi/baca');
        return;
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
}
