import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/repository_exception.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({AuthRepository? repository})
    : _repository = repository ?? AuthRepository(),
      super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthResetPasswordRequested>(_onResetPasswordRequested);
    on<AuthProfileUpdateRequested>(_onProfileUpdateRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
  }

  final AuthRepository _repository;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final user = await _repository.restoreSession();
    if (user != null) {
      emit(AuthSuccess(user: user));
    } else {
      emit(const AuthInitial());
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.login(
        email: event.email,
        password: event.password,
      );
      emit(
        AuthSuccess(
          user: user,
          message: 'Login berhasil sebagai ${user.namaUser}.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(AuthFailure(e.message));
    } catch (e) {
      emit(AuthFailure('Gagal login: $e'));
    }
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.register(
        nama: event.nama,
        email: event.email,
        noWa: event.noWa,
        password: event.password,
        role: event.role,
        kodeKamar: event.kodeKamar,
      );
      emit(
        AuthRegistered(
          user: user,
          message: 'Akun ${user.role} berhasil dibuat. Silakan login.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(AuthFailure(e.message));
    } catch (e) {
      emit(AuthFailure('Gagal mendaftar: $e'));
    }
  }

  Future<void> _onResetPasswordRequested(
    AuthResetPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final msg = await _repository.resetPassword(
        email: event.email,
        noWa: event.noWa,
        newPassword: event.newPassword,
      );
      emit(AuthPasswordResetSuccess(msg));
    } on RepositoryException catch (e) {
      emit(AuthFailure(e.message));
    } catch (e) {
      emit(AuthFailure('Gagal mereset kata sandi: $e'));
    }
  }

  Future<void> _onProfileUpdateRequested(
    AuthProfileUpdateRequested event,
    Emitter<AuthState> emit,
  ) async {
    final previousState = state;
    emit(const AuthLoading());
    try {
      final updatedUser = await _repository.updateProfile(
        namaUser: event.namaUser,
        noWa: event.noWa,
        kontakDarurat: event.kontakDarurat,
        pekerjaan: event.pekerjaan,
      );
      emit(
        AuthSuccess(
          user: updatedUser,
          message: 'Profil berhasil diperbarui.',
        ),
      );
    } on RepositoryException catch (e) {
      emit(AuthFailure(e.message));
      if (previousState is AuthSuccess) {
        emit(previousState);
      }
    } catch (e) {
      emit(AuthFailure('Gagal memperbarui profil: $e'));
      if (previousState is AuthSuccess) {
        emit(previousState);
      }
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.logout();
    emit(const AuthInitial());
  }
}