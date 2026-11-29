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
    on<RoomDeleted>(_onRoomDeleted);
    on<TenantCheckedOut>(_onTenantCheckedOut);
    on<GuestReportCreated>(_onGuestReportCreated);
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
    } catch (e) {
      emit(RoomTenantFailure('Gagal memproses check-out: $e'));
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
