class UserModel {
  const UserModel({
    required this.idUser,
    required this.namaUser,
    required this.email,
    required this.noWa,
    required this.role,
    this.kontakDarurat,
    this.pekerjaan,
    this.fcmToken,
    this.statusAkun = 'aktif',
    // Field pendamping dari relasi hunian/kamar
    this.idKamar,
    this.kodeKamar,
    this.lantai,
    this.tglMulaiSewa,
    this.tglSelesaiSewa,
    this.statusSewa = 'sewa_aktif',
  });

  final int idUser;
  final String namaUser;
  final String email;
  final String noWa;

  /// 'pemilik' | 'penghuni'
  final String role;
  final String? kontakDarurat;
  final String? pekerjaan;
  final String? fcmToken;
  final String statusAkun;

  final int? idKamar;
  final String? kodeKamar;
  final int? lantai;
  final String? tglMulaiSewa;
  final String? tglSelesaiSewa;

  /// 'sewa_aktif' | 'terlambat_bayar' | 'sedang_mudik' | 'check_out'
  final String statusSewa;

  bool get isPemilik => role == 'pemilik';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      idUser: _toInt(json['id_user']),
      namaUser: (json['nama_user'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      noWa: (json['no_wa'] ?? '').toString(),
      role: (json['role'] ?? 'penghuni').toString(),
      kontakDarurat: json['kontak_darurat']?.toString(),
      pekerjaan: json['pekerjaan']?.toString(),
      fcmToken: json['fcm_token']?.toString(),
      statusAkun: (json['status_akun'] ?? 'aktif').toString(),
      idKamar: json['id_kamar'] != null ? _toInt(json['id_kamar']) : null,
      kodeKamar: (json['nomor_kamar'] ?? json['kode_kamar'])?.toString(),
      lantai: json['lantai'] != null ? _toInt(json['lantai']) : null,
      tglMulaiSewa: json['tgl_mulai_sewa']?.toString(),
      tglSelesaiSewa: json['tgl_selesai_sewa']?.toString(),
      statusSewa: (json['status_sewa'] ?? 'sewa_aktif').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_user': idUser,
      'nama_user': namaUser,
      'email': email,
      'no_wa': noWa,
      'role': role,
      'kontak_darurat': kontakDarurat,
      'pekerjaan': pekerjaan,
      'fcm_token': fcmToken,
      'status_akun': statusAkun,
      'id_kamar': idKamar,
      'nomor_kamar': kodeKamar,
      'lantai': lantai,
      'tgl_mulai_sewa': tglMulaiSewa,
      'tgl_selesai_sewa': tglSelesaiSewa,
      'status_sewa': statusSewa,
    };
  }

  UserModel copyWith({
    String? namaUser,
    String? noWa,
    String? kontakDarurat,
    String? pekerjaan,
    int? idKamar,
    String? kodeKamar,
    int? lantai,
    String? statusSewa,
  }) {
    return UserModel(
      idUser: idUser,
      namaUser: namaUser ?? this.namaUser,
      email: email,
      noWa: noWa ?? this.noWa,
      role: role,
      kontakDarurat: kontakDarurat ?? this.kontakDarurat,
      pekerjaan: pekerjaan ?? this.pekerjaan,
      fcmToken: fcmToken,
      statusAkun: statusAkun,
      idKamar: idKamar ?? this.idKamar,
      kodeKamar: kodeKamar ?? this.kodeKamar,
      lantai: lantai ?? this.lantai,
      tglMulaiSewa: tglMulaiSewa,
      tglSelesaiSewa: tglSelesaiSewa,
      statusSewa: statusSewa ?? this.statusSewa,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
