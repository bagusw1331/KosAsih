class KamarModel {
  const KamarModel({
    required this.idKamar,
    required this.nomorKamar,
    required this.lantai,
    required this.tipeKamar,
    required this.hargaSewa,
    required this.fasilitas,
    required this.statusKamar,
    this.catatanKondisi,
    this.namaPenghuni,
    this.tglSelesaiSewa,
    this.adaKomplainAktif = false,
    this.nomorTiketKomplain,
  });

  final int idKamar;
  final String nomorKamar;
  final int lantai;
  final String tipeKamar;
  final int hargaSewa;
  final List<String> fasilitas;

  /// 'siap_huni' | 'terisi' | 'perbaikan'
  final String statusKamar;
  final String? catatanKondisi;

  // Field pendamping dari relasi hunian & komplain aktif
  final String? namaPenghuni;
  final String? tglSelesaiSewa;
  final bool adaKomplainAktif;
  final String? nomorTiketKomplain;

  factory KamarModel.fromJson(Map<String, dynamic> json) {
    final rawFasilitas = json['fasilitas'];
    final List<String> parsedFasilitas;
    if (rawFasilitas is List) {
      parsedFasilitas = rawFasilitas.map((e) => e.toString().trim()).toList();
    } else {
      parsedFasilitas = (rawFasilitas ?? '')
          .toString()
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return KamarModel(
      idKamar: _toInt(json['id_kamar']),
      nomorKamar: (json['nomor_kamar'] ?? '').toString(),
      lantai: _toInt(json['lantai'], fallback: 1),
      tipeKamar: (json['tipe_kamar'] ?? '').toString(),
      hargaSewa: _toInt(json['harga_sewa']),
      fasilitas: parsedFasilitas,
      statusKamar: (json['status_kamar'] ?? 'siap_huni').toString(),
      catatanKondisi: json['catatan_kondisi']?.toString(),
      namaPenghuni: json['nama_penghuni']?.toString(),
      tglSelesaiSewa: json['tgl_selesai_sewa']?.toString(),
      adaKomplainAktif: json['ada_komplain_aktif'] == true ||
          json['ada_komplain_aktif'] == 1,
      nomorTiketKomplain: json['nomor_tiket_komplain']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_kamar': idKamar,
      'nomor_kamar': nomorKamar,
      'lantai': lantai,
      'tipe_kamar': tipeKamar,
      'harga_sewa': hargaSewa,
      'fasilitas': fasilitas.join(', '),
      'status_kamar': statusKamar,
      'catatan_kondisi': catatanKondisi,
    };
  }

  KamarModel copyWith({
    String? nomorKamar,
    int? lantai,
    String? tipeKamar,
    int? hargaSewa,
    List<String>? fasilitas,
    String? statusKamar,
    String? catatanKondisi,
    String? namaPenghuni,
    String? tglSelesaiSewa,
  }) {
    return KamarModel(
      idKamar: idKamar,
      nomorKamar: nomorKamar ?? this.nomorKamar,
      lantai: lantai ?? this.lantai,
      tipeKamar: tipeKamar ?? this.tipeKamar,
      hargaSewa: hargaSewa ?? this.hargaSewa,
      fasilitas: fasilitas ?? this.fasilitas,
      statusKamar: statusKamar ?? this.statusKamar,
      catatanKondisi: catatanKondisi ?? this.catatanKondisi,
      namaPenghuni: namaPenghuni ?? this.namaPenghuni,
      tglSelesaiSewa: tglSelesaiSewa ?? this.tglSelesaiSewa,
      adaKomplainAktif: adaKomplainAktif,
      nomorTiketKomplain: nomorTiketKomplain,
    );
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
