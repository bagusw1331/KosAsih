import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/billing_repository.dart';
import '../../data/repositories/repository_exception.dart';
import 'billing_event.dart';
import 'billing_state.dart';

class BillingBloc extends Bloc<BillingEvent, BillingState> {
  BillingBloc({BillingRepository? repository})
    : _repository = repository ?? BillingRepository(),
      super(const BillingInitial()) {
    on<BillingRequested>(_onRequested);
    on<BillingRulesSaved>(_onRulesSaved);
    on<BillingFineWaived>(_onFineWaived);
    on<BillingReminderSent>(_onReminderSent);
  }

  final BillingRepository _repository;

  Future<void> _onRequested(
    BillingRequested event,
    Emitter<BillingState> emit,
  ) async {
    emit(const BillingLoading());
    try {
      final data = await _repository.fetchBillingData();
      emit(
        BillingLoaded(
          pengaturan: data.pengaturan,
          tagihanList: data.tagihanList,
          panduanList: data.panduanList,
        ),
      );
    } on RepositoryException catch (e) {
      emit(BillingFailure(e.message));
    } catch (e) {
      emit(BillingFailure('Gagal memuat data tagihan & denda: $e'));
    }
  }

  Future<void> _onRulesSaved(
    BillingRulesSaved event,
    Emitter<BillingState> emit,
  ) async {
    emit(const BillingLoading());
    try {
      await _repository.updateAturanDenda(
        dendaOtomatisAktif: event.dendaOtomatisAktif,
        tglJatuhTempoBulanan: event.tglJatuhTempoBulanan,
        tarifDendaHarian: event.tarifDendaHarian,
        batasToleransiHari: event.batasToleransiHari,
      );
      final data = await _repository.fetchBillingData();
      emit(
        BillingLoaded(
          pengaturan: data.pengaturan,
          tagihanList: data.tagihanList,
          panduanList: data.panduanList,
          actionMessage: 'Aturan & tarif denda berhasil disimpan.',
        ),
      );
    } catch (e) {
      emit(BillingFailure('Gagal menyimpan aturan denda: $e'));
    }
  }

  Future<void> _onFineWaived(
    BillingFineWaived event,
    Emitter<BillingState> emit,
  ) async {
    emit(const BillingLoading());
    try {
      await _repository.bebaskanDenda(event.idPembayaran);
      final data = await _repository.fetchBillingData();
      emit(
        BillingLoaded(
          pengaturan: data.pengaturan,
          tagihanList: data.tagihanList,
          panduanList: data.panduanList,
          actionMessage: 'Denda keterlambatan berhasil dibebaskan.',
        ),
      );
    } catch (e) {
      emit(BillingFailure('Gagal membebaskan denda: $e'));
    }
  }

  Future<void> _onReminderSent(
    BillingReminderSent event,
    Emitter<BillingState> emit,
  ) async {
    try {
      await _repository.kirimPengingatFcm(event.tagihan);
      final data = await _repository.fetchBillingData();
      emit(
        BillingLoaded(
          pengaturan: data.pengaturan,
          tagihanList: data.tagihanList,
          panduanList: data.panduanList,
          actionMessage:
              'Pengingat FCM terkirim ke ${event.tagihan.namaPenghuni} (${event.tagihan.kodeKamar}).',
        ),
      );
    } catch (e) {
      emit(BillingFailure('Gagal mengirim pengingat: $e'));
    }
  }
}
