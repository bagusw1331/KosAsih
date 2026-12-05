class TamuModel {
  const TamuModel({
    required this.idTamu,
    required this.idUser,
    required this.idKamar,
    required this.jenisLaporan,
    this.namaTamu,
    this.jumlahTamu = 1,
    this.lamaMenginapMalam = 0,
    this.biayaTamu = 0,
    required this.tglMulai,
    required this.tglSelesai,
    this.keterangan,
    this.statusIzin = 'disetujui',
    this.kodeKamar = '-',
    this.namaPenghuni = 'Penghuni',
  });

  final int idTamu;
  final int idUser;
  final int idKamar;

  /// 'tamu_menginap' | 'izin_mudik'
  final String jenisLaporan;
  final String? namaTamu;
  final int jumlahTamu;
  final int lamaMenginapMalam;
  final int biayaTamu;
  final String tglMulai;
  final String tglSelesai;
  final String? keterangan;

  /// 'menunggu' | 'disetujui' | 'selesai' | 'ditolak'
  final String statusIzin;

  final String kodeKamar;
  final String namaPenghuni;

  factory TamuModel.fromJson(Map<String, dynamic> json) {
    return TamuModel(
      idTamu: _toInt(json['id_tamu']),
      idUser: _toInt(json['id_user']),
      idKamar: _toInt(json['id_kamar']),
      jenisLaporan: (json['jenis_laporan'] ?? 'tamu_menginap').toString(),
      namaTamu: json['nama_tamu']?.toString(),
      jumlahTamu: _toInt(json['jumlah_tamu'], fallback: 1),
      lamaMenginapMalam: _toInt(json['lama_menginap_malam']),
      biayaTamu: _toInt(json['biaya_tamu']),
      tglMulai: (json['tgl_mulai'] ?? '').toString(),
      tglSelesai: (json['tgl_selesai'] ?? '').toString(),
      keterangan: json['keterangan']?.toString(),
      statusIzin: (json['status_izin'] ?? 'disetujui').toString(),
      kodeKamar: (json['nomor_kamar'] ?? json['kode_kamar'] ?? '-').toString(),
      namaPenghuni: (json['nama_user'] ?? json['nama_penghuni'] ?? 'Penghuni')
          .toString(),
    );
  }

  TamuModel copyWith({
    int? idTamu,
    int? idUser,
    int? idKamar,
    String? jenisLaporan,
    String? namaTamu,
    int? jumlahTamu,
    int? lamaMenginapMalam,
    int? biayaTamu,
    String? tglMulai,
    String? tglSelesai,
    String? keterangan,
    String? statusIzin,
    String? kodeKamar,
    String? namaPenghuni,
  }) {
    return TamuModel(
      idTamu: idTamu ?? this.idTamu,
      idUser: idUser ?? this.idUser,
      idKamar: idKamar ?? this.idKamar,
      jenisLaporan: jenisLaporan ?? this.jenisLaporan,
      namaTamu: namaTamu ?? this.namaTamu,
      jumlahTamu: jumlahTamu ?? this.jumlahTamu,
      lamaMenginapMalam: lamaMenginapMalam ?? this.lamaMenginapMalam,
      biayaTamu: biayaTamu ?? this.biayaTamu,
      tglMulai: tglMulai ?? this.tglMulai,
      tglSelesai: tglSelesai ?? this.tglSelesai,
      keterangan: keterangan ?? this.keterangan,
      statusIzin: statusIzin ?? this.statusIzin,
      kodeKamar: kodeKamar ?? this.kodeKamar,
      namaPenghuni: namaPenghuni ?? this.namaPenghuni,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_tamu': idTamu,
      'id_user': idUser,
      'id_kamar': idKamar,
      'jenis_laporan': jenisLaporan,
      'nama_tamu': namaTamu,
      'jumlah_tamu': jumlahTamu,
      'lama_menginap_malam': lamaMenginapMalam,
      'biaya_tamu': biayaTamu,
      'tgl_mulai': tglMulai,
      'tgl_selesai': tglSelesai,
      'keterangan': keterangan,
      'status_izin': statusIzin,
    };
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
