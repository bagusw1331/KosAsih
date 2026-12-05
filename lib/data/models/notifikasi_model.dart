/// Satu baris notifikasi dari `kostasih_tr_notifikasi`.
class NotifikasiModel {
  const NotifikasiModel({
    required this.idNotifikasi,
    required this.idUserTujuan,
    required this.judul,
    required this.pesan,
    required this.tipe,
    required this.sudahDibaca,
    this.targetId,
    this.createdAt,
  });

  final int idNotifikasi;
  final int idUserTujuan;
  final String judul;
  final String pesan;

  /// 'pembayaran' | 'komplain' | 'pengumuman' | 'denda' | 'tamu'
  final String tipe;
  final int? targetId;
  final bool sudahDibaca;
  final DateTime? createdAt;

  factory NotifikasiModel.fromJson(Map<String, dynamic> json) {
    return NotifikasiModel(
      idNotifikasi: _toInt(json['id_notifikasi']),
      idUserTujuan: _toInt(json['id_user_tujuan']),
      judul: (json['judul'] ?? '').toString(),
      pesan: (json['pesan'] ?? '').toString(),
      tipe: (json['tipe'] ?? 'umum').toString(),
      targetId: json['target_id'] != null ? _toInt(json['target_id']) : null,
      sudahDibaca: json['sudah_dibaca'] == 1 || json['sudah_dibaca'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  static int _toInt(dynamic value) => int.tryParse('$value') ?? 0;
}
