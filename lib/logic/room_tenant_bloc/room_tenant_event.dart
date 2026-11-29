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
