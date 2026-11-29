class PengaturanModel {
  const PengaturanModel({
    required this.idPengaturan,
    required this.namaKos,
    required this.namaPemilik,
    required this.emailPemilik,
    required this.noWaPemilik,
    required this.namaBank,
    required this.nomorRekening,
    required this.atasNamaRekening,
    this.nmidQris,
    this.dendaOtomatisAktif = true,
    this.tglJatuhTempoBulanan = 10,
    this.tarifDendaHarian = 20000,
    this.batasToleransiHari = 1,
    this.jadwalNotifikasiFcm = 'Notifikasi Otomatis H-3 & H-1 via FCM',
  });

  final int idPengaturan;
  final String namaKos;
  final String namaPemilik;
  final String emailPemilik;
  final String noWaPemilik;
  final String namaBank;
  final String nomorRekening;
  final String atasNamaRekening;
  final String? nmidQris;
  final bool dendaOtomatisAktif;
  final int tglJatuhTempoBulanan;
  final int tarifDendaHarian;
  final int batasToleransiHari;
  final String jadwalNotifikasiFcm;

  factory PengaturanModel.fromJson(Map<String, dynamic> json) {
    final rawAktif = json['denda_otomatis_aktif'];
    final bool aktif = rawAktif is bool
        ? rawAktif
        : (rawAktif == 1 || rawAktif?.toString() == 'true');

    return PengaturanModel(
      idPengaturan: _toInt(json['id_pengaturan'], fallback: 1),
      namaKos: (json['nama_kos'] ?? 'KosAsih Residence').toString(),
      namaPemilik: (json['nama_pemilik'] ?? 'Bu Asih').toString(),
      emailPemilik:
          (json['email_pemilik'] ?? 'admin.buasih@kosasih.com').toString(),
      noWaPemilik: (json['no_wa_pemilik'] ?? '+62 811-9234-8899').toString(),
      namaBank: (json['nama_bank'] ?? 'Bank BCA').toString(),
      nomorRekening: (json['nomor_rekening'] ?? '1234567890').toString(),
      atasNamaRekening:
          (json['atas_nama_rekening'] ?? 'PT KosAsih Sejahtera Utama')
              .toString(),
      nmidQris: json['nmid_qris']?.toString(),
      dendaOtomatisAktif: aktif,
      tglJatuhTempoBulanan:
          _toInt(json['tgl_jatuh_tempo_bulanan'], fallback: 10),
      tarifDendaHarian: _toInt(json['tarif_denda_harian'], fallback: 20000),
      batasToleransiHari: _toInt(json['batas_toleransi_hari'], fallback: 1),
      jadwalNotifikasiFcm: (json['jadwal_notifikasi_fcm'] ??
              'Notifikasi Otomatis H-3 & H-1 via FCM')
          .toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_pengaturan': idPengaturan,
      'nama_kos': namaKos,
      'nama_pemilik': namaPemilik,
      'email_pemilik': emailPemilik,
      'no_wa_pemilik': noWaPemilik,
      'nama_bank': namaBank,
      'nomor_rekening': nomorRekening,
      'atas_nama_rekening': atasNamaRekening,
      'nmid_qris': nmidQris,
      'denda_otomatis_aktif': dendaOtomatisAktif ? 1 : 0,
      'tgl_jatuh_tempo_bulanan': tglJatuhTempoBulanan,
      'tarif_denda_harian': tarifDendaHarian,
      'batas_toleransi_hari': batasToleransiHari,
      'jadwal_notifikasi_fcm': jadwalNotifikasiFcm,
    };
  }

  PengaturanModel copyWith({
    bool? dendaOtomatisAktif,
    int? tglJatuhTempoBulanan,
    int? tarifDendaHarian,
    int? batasToleransiHari,
    String? jadwalNotifikasiFcm,
  }) {
    return PengaturanModel(
      idPengaturan: idPengaturan,
      namaKos: namaKos,
      namaPemilik: namaPemilik,
      emailPemilik: emailPemilik,
      noWaPemilik: noWaPemilik,
      namaBank: namaBank,
      nomorRekening: nomorRekening,
      atasNamaRekening: atasNamaRekening,
      nmidQris: nmidQris,
      dendaOtomatisAktif: dendaOtomatisAktif ?? this.dendaOtomatisAktif,
      tglJatuhTempoBulanan:
          tglJatuhTempoBulanan ?? this.tglJatuhTempoBulanan,
      tarifDendaHarian: tarifDendaHarian ?? this.tarifDendaHarian,
      batasToleransiHari: batasToleransiHari ?? this.batasToleransiHari,
      jadwalNotifikasiFcm: jadwalNotifikasiFcm ?? this.jadwalNotifikasiFcm,
    );
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
