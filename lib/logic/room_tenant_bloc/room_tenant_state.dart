import '../../data/models/kamar_model.dart';
import '../../data/models/tamu_model.dart';
import '../../data/models/user_model.dart';

/// State untuk RoomTenantBloc.
sealed class RoomTenantState {
  const RoomTenantState();
}

class RoomTenantInitial extends RoomTenantState {
  const RoomTenantInitial();
}

class RoomTenantLoading extends RoomTenantState {
  const RoomTenantLoading();
}

class RoomTenantLoaded extends RoomTenantState {
  const RoomTenantLoaded({
    required this.rooms,
    required this.tenants,
    required this.guestReports,
    this.actionMessage,
  });

  final List<KamarModel> rooms;
  final List<UserModel> tenants;
  final List<TamuModel> guestReports;
  final String? actionMessage;
}

class RoomTenantFailure extends RoomTenantState {
  const RoomTenantFailure(this.message);

  final String message;
}
