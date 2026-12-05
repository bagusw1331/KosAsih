import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/repository_exception.dart';
import '../../data/repositories/room_tenant_repository.dart';
import 'room_tenant_event.dart';
import 'room_tenant_state.dart';

class RoomTenantBloc extends Bloc<RoomTenantEvent, RoomTenantState> {
  RoomTenantBloc({RoomTenantRepository? repository})
    : _repository = repository ?? RoomTenantRepository(),
      super(const RoomTenantInitial()) {
    on<RoomTenantRequested>(_onRequested);
    on<RoomCreated>(_onRoomCreated);
    on<RoomUpdated>(_onRoomUpdated);
    on<RoomDeleted>(_onRoomDeleted);
    on<TenantAssigned>(_onTenantAssigned);
    on<TenantMoved>(_onTenantMoved);
    on<TenantCheckedOut>(_onTenantCheckedOut);
    on<GuestReportCreated>(_onGuestReportCreated);
    on<GuestReportStatusUpdated>(_onGuestReportStatusUpdated);
  }

  final RoomTenantRepository _repository;

  Future<void> _onRequested(
    RoomTenantRequested event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      final data = await _repository.fetchAll();
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
        ),
      );
    } on RepositoryException catch (e) {
      emit(RoomTenantFailure(e.message));
    } catch (e) {
      emit(RoomTenantFailure('Gagal memuat data kamar & penghuni: $e'));
    }
  }

  Future<void> _onRoomCreated(
    RoomCreated event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      final created = await _repository.createRoom(
        nomorKamar: event.nomorKamar,
        lantai: event.lantai,
        tipeKamar: event.tipeKamar,
        hargaSewa: event.hargaSewa,
        fasilitas: event.fasilitas,
      );
      final data = await _repository.fetchAll();
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
          actionMessage: 'Kamar ${created.nomorKamar} berhasil ditambahkan.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(RoomTenantFailure(e.message));
    } catch (e) {
      emit(RoomTenantFailure('Gagal menambah kamar: $e'));
    }
  }

  Future<void> _onRoomUpdated(
    RoomUpdated event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      final updated = await _repository.updateRoom(
        idKamar: event.idKamar,
        nomorKamar: event.nomorKamar,
        lantai: event.lantai,
        tipeKamar: event.tipeKamar,
        hargaSewa: event.hargaSewa,
        fasilitas: event.fasilitas,
        statusKamar: event.statusKamar,
        catatanKondisi: event.catatanKondisi,
      );
      final data = await _repository.fetchAll();
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
          actionMessage:
              'Detail Kamar ${updated.nomorKamar} berhasil diperbarui.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(RoomTenantFailure(e.message));
    } catch (e) {
      emit(RoomTenantFailure('Gagal memperbarui kamar: $e'));
    }
  }

  Future<void> _onRoomDeleted(
    RoomDeleted event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      await _repository.deleteRoom(event.idKamar);
      final data = await _repository.fetchAll();
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
          actionMessage: 'Kamar berhasil dihapus.',
        ),
      );
    } catch (e) {
      emit(RoomTenantFailure('Gagal menghapus kamar: $e'));
    }
  }

  Future<void> _onTenantAssigned(
    TenantAssigned event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      final tenant = await _repository.assignTenant(
        namaUser: event.namaUser,
        email: event.email,
        noWa: event.noWa,
        kontakDarurat: event.kontakDarurat,
        pekerjaan: event.pekerjaan,
        idKamar: event.idKamar,
        tglMulaiSewa: event.tglMulaiSewa,
        durasiBulan: event.durasiBulan,
      );
      final data = await _repository.fetchAll();
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
          actionMessage:
              '${tenant.namaUser} berhasil ditempatkan di Kamar ${tenant.kodeKamar}.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(RoomTenantFailure(e.message));
    } catch (e) {
      emit(RoomTenantFailure('Gagal menambahkan penghuni: $e'));
    }
  }

  Future<void> _onTenantMoved(
    TenantMoved event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      final moved = await _repository.moveTenant(
        idUser: event.idUser,
        idKamarBaru: event.idKamarBaru,
      );
      final data = await _repository.fetchAll();
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
          actionMessage:
              '${moved.namaUser} berhasil dipindahkan ke Kamar ${moved.kodeKamar}.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(RoomTenantFailure(e.message));
    } catch (e) {
      emit(RoomTenantFailure('Gagal memindahkan kamar penghuni: $e'));
    }
  }

  Future<void> _onTenantCheckedOut(
    TenantCheckedOut event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      await _repository.checkOutTenant(event.idUser);
      final data = await _repository.fetchAll();
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
          actionMessage: 'Penghuni berhasil check-out.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(RoomTenantFailure(e.message));
    } catch (e) {
      emit(RoomTenantFailure('Gagal memproses check-out: $e'));
    }
  }

  Future<void> _onGuestReportStatusUpdated(
    GuestReportStatusUpdated event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      final updated = await _repository.updateStatusTamu(
        idTamu: event.idTamu,
        statusBaru: event.statusBaru,
      );
      final data = await _repository.fetchAll();
      final label = event.statusBaru == 'disetujui'
          ? 'disetujui'
          : (event.statusBaru == 'ditolak' ? 'ditolak' : 'selesai');
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
          actionMessage: 'Laporan tamu ${updated.namaTamu ?? ''} $label.'
              .trim(),
        ),
      );
    } on RepositoryException catch (e) {
      emit(RoomTenantFailure(e.message));
    } catch (e) {
      emit(RoomTenantFailure('Gagal memperbarui status laporan tamu: $e'));
    }
  }

  Future<void> _onGuestReportCreated(
    GuestReportCreated event,
    Emitter<RoomTenantState> emit,
  ) async {
    emit(const RoomTenantLoading());
    try {
      await _repository.createGuestReport(
        idUser: event.idUser,
        idKamar: event.idKamar,
        kodeKamar: event.kodeKamar,
        namaPenghuni: event.namaPenghuni,
        jenisLaporan: event.jenisLaporan,
        namaTamu: event.namaTamu,
        jumlahTamu: event.jumlahTamu,
        lamaMenginapMalam: event.lamaMenginapMalam,
        tglMulai: event.tglMulai,
        tglSelesai: event.tglSelesai,
        keterangan: event.keterangan,
      );
      final data = await _repository.fetchAll();
      emit(
        RoomTenantLoaded(
          rooms: data.rooms,
          tenants: data.tenants,
          guestReports: data.guestReports,
          actionMessage: event.jenisLaporan == 'tamu_menginap'
              ? 'Laporan tamu menginap berhasil dikirim.'
              : 'Pengajuan izin mudik berhasil dikirim.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(RoomTenantFailure(e.message));
    } catch (e) {
      emit(RoomTenantFailure('Gagal mengirim laporan tamu/izin: $e'));
    }
  }
}
