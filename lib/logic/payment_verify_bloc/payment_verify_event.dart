import 'dart:io';
import 'dart:typed_data';

sealed class PaymentVerifyEvent {
  const PaymentVerifyEvent();
}

final class PaymentVerificationRequested extends PaymentVerifyEvent {
  const PaymentVerificationRequested();
}

final class PaymentProofSubmitted extends PaymentVerifyEvent {
  const PaymentProofSubmitted({
    required this.idPembayaran,
    this.fileBukti,
    this.fileBytes,
    this.fileName,
    required this.metodePembayaran,
  });

  final int idPembayaran;
  final File? fileBukti;
  final Uint8List? fileBytes;
  final String? fileName;
  final String metodePembayaran;
}

final class PaymentApproved extends PaymentVerifyEvent {
  const PaymentApproved(this.idPembayaran);

  final int idPembayaran;
}

final class PaymentRejected extends PaymentVerifyEvent {
  const PaymentRejected({
    required this.idPembayaran,
    required this.alasanPenolakan,
  });

  final int idPembayaran;
  final String alasanPenolakan;
}