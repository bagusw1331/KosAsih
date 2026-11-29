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

class RoomDeleted extends RoomTenantEvent {
  const RoomDeleted(this.idKamar);

  final int idKamar;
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
