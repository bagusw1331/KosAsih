import '../../data/models/user_model.dart';

/// State untuk AuthBloc.
sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  const AuthSuccess({
    required this.user,
    this.message,
  });

  final UserModel user;
  final String? message;
}

class AuthRegistered extends AuthState {
  const AuthRegistered({
    required this.user,
    required this.message,
  });

  final UserModel user;
  final String message;
}

class AuthFailure extends AuthState {
  const AuthFailure(this.message);

  final String message;
}

class AuthPasswordResetSuccess extends AuthState {
  const AuthPasswordResetSuccess(this.message);

  final String message;
}
