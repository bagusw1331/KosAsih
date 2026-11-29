class PanduanModel {
  const PanduanModel({
    required this.idPanduan,
    required this.judulPanduan,
    required this.kategoriPanduan,
    required this.isiPanduan,
    this.urutan = 1,
  });

  final int idPanduan;
  final String judulPanduan;
  final String kategoriPanduan;
  final String isiPanduan;
  final int urutan;

  factory PanduanModel.fromJson(Map<String, dynamic> json) {
    return PanduanModel(
      idPanduan: _toInt(json['id_panduan']),
      judulPanduan: (json['judul_panduan'] ?? '').toString(),
      kategoriPanduan: (json['kategori_panduan'] ?? 'Tata Tertib').toString(),
      isiPanduan: (json['isi_panduan'] ?? '').toString(),
      urutan: _toInt(json['urutan'], fallback: 1),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_panduan': idPanduan,
      'judul_panduan': judulPanduan,
      'kategori_panduan': kategoriPanduan,
      'isi_panduan': isiPanduan,
      'urutan': urutan,
    };
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
