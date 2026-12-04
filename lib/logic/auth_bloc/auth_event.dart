/// Event untuk AuthBloc.
sealed class AuthEvent {
  const AuthEvent();
}

class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;
}

class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.nama,
    required this.email,
    required this.noWa,
    required this.password,
    required this.role,
    this.kodeKamar,
  });

  final String nama;
  final String email;
  final String noWa;
  final String password;
  final String role;
  final String? kodeKamar;
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthResetPasswordRequested extends AuthEvent {
  const AuthResetPasswordRequested({
    required this.email,
    required this.noWa,
    required this.newPassword,
  });

  final String email;
  final String noWa;
  final String newPassword;
}

class AuthProfileUpdateRequested extends AuthEvent {
  const AuthProfileUpdateRequested({
    required this.namaUser,
    required this.noWa,
    this.kontakDarurat,
    this.pekerjaan,
  });

  final String namaUser;
  final String noWa;
  final String? kontakDarurat;
  final String? pekerjaan;
}