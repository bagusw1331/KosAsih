import '../../data/models/pembayaran_model.dart';

/// Event untuk BillingBloc.
sealed class BillingEvent {
  const BillingEvent();
}

class BillingRequested extends BillingEvent {
  const BillingRequested();
}

class BillingRulesSaved extends BillingEvent {
  const BillingRulesSaved({
    required this.dendaOtomatisAktif,
    required this.tglJatuhTempoBulanan,
    required this.tarifDendaHarian,
    required this.batasToleransiHari,
  });

  final bool dendaOtomatisAktif;
  final int tglJatuhTempoBulanan;
  final int tarifDendaHarian;
  final int batasToleransiHari;
}

class BillingFineWaived extends BillingEvent {
  const BillingFineWaived(this.idPembayaran);

  final int idPembayaran;
}

class BillingReminderSent extends BillingEvent {
  const BillingReminderSent(this.tagihan);

  final PembayaranModel tagihan;
}
