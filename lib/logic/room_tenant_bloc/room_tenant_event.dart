/// Event untuk RoomTenantBloc.
sealed class RoomTenantEvent {
  const RoomTenantEvent();
}

class RoomTenantRequested extends RoomTenantEvent {
  const RoomTenantRequested();
}

class RoomCreated extends RoomTenantEvent {
  const RoomCreated({
    required this.nomorKamar,
    required this.lantai,
    required this.tipeKamar,
    required this.hargaSewa,
    required this.fasilitas,
  });

  final String nomorKamar;
  final int lantai;
  final String tipeKamar;
  final int hargaSewa;
  final List<String> fasilitas;
}

class RoomUpdated extends RoomTenantEvent {
  const RoomUpdated({
    required this.idKamar,
    required this.nomorKamar,
    required this.lantai,
    required this.tipeKamar,
    required this.hargaSewa,
    required this.fasilitas,
    required this.statusKamar,
    this.catatanKondisi,
  });

  final int idKamar;
  final String nomorKamar;
  final int lantai;
  final String tipeKamar;
  final int hargaSewa;
  final List<String> fasilitas;
  final String statusKamar;
  final String? catatanKondisi;
}

class RoomDeleted extends RoomTenantEvent {
  const RoomDeleted(this.idKamar);

  final int idKamar;
}

class TenantAssigned extends RoomTenantEvent {
  const TenantAssigned({
    required this.namaUser,
    required this.email,
    required this.noWa,
    this.kontakDarurat,
    this.pekerjaan,
    required this.idKamar,
    required this.tglMulaiSewa,
    this.durasiBulan = 1,
  });

  final String namaUser;
  final String email;
  final String noWa;
  final String? kontakDarurat;
  final String? pekerjaan;
  final int idKamar;
  final String tglMulaiSewa;
  final int durasiBulan;
}

class TenantMoved extends RoomTenantEvent {
  const TenantMoved({required this.idUser, required this.idKamarBaru});

  final int idUser;
  final int idKamarBaru;
}

class TenantCheckedOut extends RoomTenantEvent {
  const TenantCheckedOut(this.idUser);

  final int idUser;
}

class GuestReportCreated extends RoomTenantEvent {
  const GuestReportCreated({
    required this.idUser,
    required this.idKamar,
    required this.kodeKamar,
    required this.namaPenghuni,
    required this.jenisLaporan,
    this.namaTamu,
    this.jumlahTamu = 1,
    this.lamaMenginapMalam = 1,
    required this.tglMulai,
    required this.tglSelesai,
    this.keterangan,
  });

  final int idUser;
  final int idKamar;
  final String kodeKamar;
  final String namaPenghuni;
  final String jenisLaporan;
  final String? namaTamu;
  final int jumlahTamu;
  final int lamaMenginapMalam;
  final String tglMulai;
  final String tglSelesai;
  final String? keterangan;
}

class GuestReportStatusUpdated extends RoomTenantEvent {
  const GuestReportStatusUpdated({
    required this.idTamu,
    required this.statusBaru,
  });

  final int idTamu;

  /// 'disetujui' | 'ditolak' | 'selesai'
  final String statusBaru;
}
