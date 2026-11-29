import '../../data/models/panduan_model.dart';
import '../../data/models/pembayaran_model.dart';
import '../../data/models/pengaturan_model.dart';

/// State untuk BillingBloc.
sealed class BillingState {
  const BillingState();
}

class BillingInitial extends BillingState {
  const BillingInitial();
}

class BillingLoading extends BillingState {
  const BillingLoading();
}

class BillingLoaded extends BillingState {
  const BillingLoaded({
    required this.pengaturan,
    required this.tagihanList,
    this.panduanList = const <PanduanModel>[],
    this.actionMessage,
  });

  final PengaturanModel pengaturan;
  final List<PembayaranModel> tagihanList;
  final List<PanduanModel> panduanList;
  final String? actionMessage;
}

class BillingFailure extends BillingState {
  const BillingFailure(this.message);

  final String message;
}
