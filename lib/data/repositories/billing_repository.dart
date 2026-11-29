import 'package:dio/dio.dart';

import '../../core/network/dio_client.dart';
import '../models/panduan_model.dart';
import '../models/pembayaran_model.dart';
import '../models/pengaturan_model.dart';
import '../services/fcm_service.dart';
import 'repository_exception.dart';

class BillingRepository {
  BillingRepository({FcmService? fcmService, DioClient? dioClient})
    : _fcmService = fcmService ?? FcmService.instance,
      _dioClient = dioClient ?? DioClient.instance;

  final FcmService _fcmService;
  final DioClient _dioClient;

  PengaturanModel _pengaturan = const PengaturanModel(
    idPengaturan: 1,
    namaKos: 'KosAsih Residence',
    namaPemilik: 'Bu Asih',
    emailPemilik: 'admin.buasih@kosasih.com',
    noWaPemilik: '+62 811-9234-8899',
    namaBank: 'Bank BCA',
    nomorRekening: '1234567890',
    atasNamaRekening: 'PT KosAsih Sejahtera Utama',
    nmidQris: 'ID10260639281928',
    dendaOtomatisAktif: true,
    tglJatuhTempoBulanan: 10,
    tarifDendaHarian: 20000,
    batasToleransiHari: 1,
    jadwalNotifikasiFcm: 'Notifikasi Otomatis H-3 & H-1 via FCM',
  );

  final List<PembayaranModel> _tagihanList = [
    const PembayaranModel(
      idPembayaran: 101,
      idKamar: 4,
      idUser: 12,
      periodePembayaran: 'Oktober 2026',
      tenggatPembayaran: '25 Oktober 2026',
      nominalPembayaran: 1200000,
      biayaTamuPembayaran: 50000,
      dendaPembayaran: 40000,
      statusPembayaran: 'terlambat',
      kodeKamar: 'A-04',
      namaPenghuni: 'Bagus Wihandono',
      infoKamar: 'Fasilitas AC, Kamar Mandi Dalam, Wi-Fi',
      hariTerlambat: 2,
    ),
    const PembayaranModel(
      idPembayaran: 105,
      idKamar: 3,
      idUser: 13,
      periodePembayaran: 'Oktober 2026',
      tenggatPembayaran: '10 Okt 2026',
      nominalPembayaran: 1200000,
      biayaTamuPembayaran: 0,
      dendaPembayaran: 60000,
      statusPembayaran: 'terlambat',
      kodeKamar: 'A-06',
      namaPenghuni: 'Dimas Anggara',
      infoKamar: 'Lt. 1',
      hariTerlambat: 3,
    ),
    const PembayaranModel(
      idPembayaran: 106,
      idKamar: 7,
      idUser: 16,
      periodePembayaran: 'Oktober 2026',
      tenggatPembayaran: '10 Okt 2026',
      nominalPembayaran: 1200000,
      biayaTamuPembayaran: 0,
      dendaPembayaran: 40000,
      statusPembayaran: 'terlambat',
      kodeKamar: 'B-04',
      namaPenghuni: 'Fajar Nugraha',
      infoKamar: 'Lt. 2',
      hariTerlambat: 2,
    ),
  ];

  final List<PanduanModel> _panduanList = const [
    PanduanModel(
      idPanduan: 1,
      judulPanduan: 'Jam Malam & Keamanan Gerbang',
      kategoriPanduan: 'Tata Tertib',
      isiPanduan:
          'Gerbang utama dikunci mulai pukul 22.00 WIB. Penghuni yang pulang lebih malam wajib mengunci kembali gembok gerbang.',
      urutan: 1,
    ),
    PanduanModel(
      idPanduan: 2,
      judulPanduan: 'Akses WiFi KosAsih Lantai 1 & 2',
      kategoriPanduan: 'WiFi & Jaringan',
      isiPanduan:
          'SSID: KosAsih_Residence_5G | Password Oktober 2026: KosAsihOktober26. Dilarang mengunduh torrent atau aktivitas ilegal.',
      urutan: 2,
    ),
    PanduanModel(
      idPanduan: 3,
      judulPanduan: 'Aturan Tamu Menginap',
      kategoriPanduan: 'Tata Tertib',
      isiPanduan:
          'Tamu menginap wajib dilaporkan melalui menu Lapor Tamu / Izin sebelum pukul 21.00 WIB dengan tarif Rp 50.000/malam.',
      urutan: 3,
    ),
    PanduanModel(
      idPanduan: 4,
      judulPanduan: 'Jadwal Pengambilan Sampah & Laundry',
      kategoriPanduan: 'Jadwal Kebersihan',
      isiPanduan:
          'Sampah rumah tangga diangkut setiap Senin, Rabu, Jumat pukul 07.30 WIB. Laundry pick-up setiap hari sebelum pukul 08.00 WIB.',
      urutan: 4,
    ),
  ];

  Future<
    ({
      PengaturanModel pengaturan,
      List<PembayaranModel> tagihanList,
      List<PanduanModel> panduanList,
    })
  >
  fetchBillingData() async {
    if (_dioClient.isRemoteEnabled) {
      try {
        final responses = await Future.wait([
          _dioClient.dio.get<Map<String, dynamic>>('/pengaturan'),
          _dioClient.dio.get<Map<String, dynamic>>('/pembayaran'),
          _dioClient.dio.get<Map<String, dynamic>>('/panduan'),
        ]);
        final pengaturanMap =
            responses[0].data?['data'] as Map<String, dynamic>? ??
            <String, dynamic>{};
        final rawTagihan =
            responses[1].data?['data'] as List<dynamic>? ?? <dynamic>[];
        final rawPanduan =
            responses[2].data?['data'] as List<dynamic>? ?? <dynamic>[];
        return (
          pengaturan: PengaturanModel.fromJson(pengaturanMap),
          tagihanList: rawTagihan
              .map((e) => PembayaranModel.fromJson(e as Map<String, dynamic>))
              .toList(),
          panduanList: rawPanduan.isNotEmpty
              ? rawPanduan
                    .map(
                      (e) => PanduanModel.fromJson(e as Map<String, dynamic>),
                    )
                    .toList()
              : List<PanduanModel>.unmodifiable(_panduanList),
        );
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));
    return (
      pengaturan: _pengaturan,
      tagihanList: List<PembayaranModel>.unmodifiable(_tagihanList),
      panduanList: List<PanduanModel>.unmodifiable(_panduanList),
    );
  }

  Future<PengaturanModel> updateAturanDenda({
    required bool dendaOtomatisAktif,
    required int tglJatuhTempoBulanan,
    required int tarifDendaHarian,
    required int batasToleransiHari,
  }) async {
    if (_dioClient.isRemoteEnabled) {
      try {
        final response = await _dioClient.dio.put<Map<String, dynamic>>(
          '/pengaturan/denda',
          data: <String, dynamic>{
            'denda_otomatis_aktif': dendaOtomatisAktif ? 1 : 0,
            'tgl_jatuh_tempo_bulanan': tglJatuhTempoBulanan,
            'tarif_denda_harian': tarifDendaHarian,
            'batas_toleransi_hari': batasToleransiHari,
          },
        );
        return PengaturanModel.fromJson(
          response.data?['data'] as Map<String, dynamic>,
        );
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    _pengaturan = _pengaturan.copyWith(
      dendaOtomatisAktif: dendaOtomatisAktif,
      tglJatuhTempoBulanan: tglJatuhTempoBulanan,
      tarifDendaHarian: tarifDendaHarian,
      batasToleransiHari: batasToleransiHari,
    );
    return _pengaturan;
  }

  Future<void> bebaskanDenda(int idPembayaran) async {
    if (_dioClient.isRemoteEnabled) {
      try {
        await _dioClient.dio.post<void>(
          '/pembayaran/$idPembayaran/bebaskan-denda',
        );
        return;
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    final idx = _tagihanList.indexWhere((e) => e.idPembayaran == idPembayaran);
    if (idx != -1) {
      final item = _tagihanList[idx];
      _tagihanList[idx] = PembayaranModel(
        idPembayaran: item.idPembayaran,
        idKamar: item.idKamar,
        idUser: item.idUser,
        periodePembayaran: item.periodePembayaran,
        tenggatPembayaran: item.tenggatPembayaran,
        nominalPembayaran: item.nominalPembayaran,
        biayaTamuPembayaran: item.biayaTamuPembayaran,
        dendaPembayaran: 0,
        statusPembayaran: 'belum_bayar',
        kodeKamar: item.kodeKamar,
        namaPenghuni: item.namaPenghuni,
        infoKamar: item.infoKamar,
        hariTerlambat: 0,
      );
    }
  }

  Future<void> kirimPengingatFcm(PembayaranModel tagihan) async {
    if (_dioClient.isRemoteEnabled) {
      try {
        await _dioClient.dio.post<void>(
          '/pembayaran/${tagihan.idPembayaran}/ingatkan',
        );
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await _fcmService.sendPushNotification(
      title: 'Pengingat Tagihan Kamar ${tagihan.kodeKamar}',
      body:
          'Halo ${tagihan.namaPenghuni}, tagihan ${tagihan.periodePembayaran} sebesar Rp ${tagihan.totalTagihan} telah melewati jatuh tempo.',
      type: 'pembayaran',
      targetId: tagihan.idPembayaran,
    );
  }
}
