import 'package:dio/dio.dart';

import '../../core/network/dio_client.dart';
import '../models/user_model.dart';
import '../services/fcm_service.dart';
import '../services/session_storage_service.dart';
import 'repository_exception.dart';

class AuthRepository {
  AuthRepository({
    FcmService? fcmService,
    DioClient? dioClient,
    SessionStorageService? sessionStorage,
  }) : _fcmService = fcmService ?? FcmService.instance,
       _dioClient = dioClient ?? DioClient.instance,
       _sessionStorage = sessionStorage ?? SessionStorageService.instance;

  final FcmService _fcmService;
  final DioClient _dioClient;
  final SessionStorageService _sessionStorage;

  final List<UserModel> _users = [
    const UserModel(
      idUser: 1,
      namaUser: 'Bu Asih',
      email: 'admin.buasih@kosasih.com',
      noWa: '+62 811-9234-8899',
      pekerjaan: 'Pemilik Kos',
      role: 'pemilik',
    ),
    const UserModel(
      idUser: 12,
      namaUser: 'Bagus Wihandono',
      email: 'bagus@email.com',
      noWa: '0812-8821-9012',
      kontakDarurat: 'Ortu: 0813-9021-8899',
      pekerjaan: 'Mahasiswa',
      role: 'penghuni',
      idKamar: 4,
      kodeKamar: 'A-04',
      lantai: 1,
      tglMulaiSewa: '10 Jan 2026',
      statusSewa: 'sewa_aktif',
    ),
  ];

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw const RepositoryException('Email dan kata sandi wajib diisi.');
    }

    final fcmToken = await _fcmService.getFcmToken();

    if (_dioClient.isRemoteEnabled) {
      try {
        final response = await _dioClient.dio.post(
          '/auth/login',
          data: {
            'email': normalizedEmail,
            'password': password,
            'fcm_token': fcmToken,
          },
        );
        final body = _asMap(response.data);
        final token = body['token']?.toString();
        _dioClient.setToken(token);
        final userMap = _asMap(body['user']);
        _currentUser = UserModel.fromJson(userMap);
        await _sessionStorage.saveSession(token: token, user: _currentUser!);
        return _currentUser!;
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));

    final found = _users.cast<UserModel?>().firstWhere(
      (u) => u!.email.toLowerCase() == normalizedEmail,
      orElse: () => null,
    );

    if (found != null) {
      _currentUser = UserModel(
        idUser: found.idUser,
        namaUser: found.namaUser,
        email: found.email,
        noWa: found.noWa,
        role: found.role,
        kontakDarurat: found.kontakDarurat,
        pekerjaan: found.pekerjaan,
        fcmToken: fcmToken,
        idKamar: found.idKamar,
        kodeKamar: found.kodeKamar,
        lantai: found.lantai,
        tglMulaiSewa: found.tglMulaiSewa,
        statusSewa: found.statusSewa,
      );
      await _sessionStorage.saveSession(
        token: 'local_session_${found.idUser}',
        user: _currentUser!,
      );
      return _currentUser!;
    }

    final isPemilik =
        normalizedEmail.contains('admin') ||
        normalizedEmail.contains('asih') ||
        normalizedEmail.contains('pemilik');
    _currentUser = UserModel(
      idUser: isPemilik ? 1 : 99,
      namaUser: isPemilik ? 'Bu Asih' : normalizedEmail.split('@').first,
      email: normalizedEmail,
      noWa: '081234567890',
      role: isPemilik ? 'pemilik' : 'penghuni',
      fcmToken: fcmToken,
      kodeKamar: isPemilik ? null : 'A-04',
      lantai: isPemilik ? null : 1,
    );
    await _sessionStorage.saveSession(
      token: 'local_session_${_currentUser!.idUser}',
      user: _currentUser!,
    );
    return _currentUser!;
  }

  /// Memulihkan sesi tersimpan dari penyimpanan lokal saat aplikasi dibuka.
  Future<UserModel?> restoreSession() async {
    final stored = await _sessionStorage.readSession();
    final savedToken = stored.token;
    final savedUser = stored.user;
    if (savedUser == null && (savedToken == null || savedToken.isEmpty)) {
      return _currentUser;
    }

    if (savedToken != null && savedToken.isNotEmpty) {
      _dioClient.setToken(savedToken);
    }

    if (_dioClient.isRemoteEnabled &&
        savedToken != null &&
        savedToken.isNotEmpty) {
      try {
        final response = await _dioClient.dio.get('/auth/me');
        final body = _asMap(response.data);
        final userMap = _asMap(body['user']);
        _currentUser = UserModel.fromJson(userMap);
        await _sessionStorage.saveSession(
          token: savedToken,
          user: _currentUser!,
        );
        await _fcmService.syncTokenToBackend(
          _dioClient,
          idUser: _currentUser!.idUser,
        );
        return _currentUser;
      } on DioException catch (e) {
        if (e.response?.statusCode == 401 || e.response?.statusCode == 404) {
          await logout();
          return null;
        }
      }
    }

    _currentUser = savedUser;
    return _currentUser;
  }

  /// Memproses reset kata sandi dengan verifikasi email & nomor WhatsApp terdaftar.
  Future<String> resetPassword({
    required String email,
    required String noWa,
    required String newPassword,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final digitsWa = noWa.replaceAll(RegExp(r'\D+'), '');

    if (normalizedEmail.isEmpty || digitsWa.isEmpty || newPassword.isEmpty) {
      throw const RepositoryException(
        'Email, nomor WhatsApp, dan kata sandi baru wajib diisi.',
      );
    }
    if (newPassword.length < 8) {
      throw const RepositoryException('Kata sandi baru minimal 8 karakter.');
    }

    if (_dioClient.isRemoteEnabled) {
      try {
        final response = await _dioClient.dio.post(
          '/auth/reset-password',
          data: {
            'email': normalizedEmail,
            'no_wa': noWa.trim(),
            'password_baru': newPassword,
          },
        );
        final body = _asMap(response.data);
        return (body['message'] ??
                'Kata sandi berhasil diperbarui. Silakan login kembali.')
            .toString();
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));
    final found = _users.cast<UserModel?>().firstWhere(
      (u) => u!.email.toLowerCase() == normalizedEmail,
      orElse: () => null,
    );
    if (found == null) {
      throw const RepositoryException(
        'Akun dengan email tersebut tidak ditemukan.',
      );
    }
    final storedDigits = found.noWa.replaceAll(RegExp(r'\D+'), '');
    final matchesPhone =
        storedDigits.isNotEmpty &&
        (storedDigits == digitsWa ||
            storedDigits.endsWith(digitsWa) ||
            digitsWa.endsWith(storedDigits));
    if (!matchesPhone) {
      throw const RepositoryException(
        'Nomor WhatsApp tidak sesuai dengan akun terdaftar.',
      );
    }
    return 'Kata sandi berhasil diperbarui. Silakan login kembali.';
  }

  Future<UserModel> register({
    required String nama,
    required String email,
    required String noWa,
    required String password,
    required String role,
    String? kodeKamar,
  }) async {
    if (nama.trim().isEmpty || email.trim().isEmpty || password.isEmpty) {
      throw const RepositoryException(
        'Nama, email, dan kata sandi wajib diisi.',
      );
    }
    if (password.length < 8) {
      throw const RepositoryException('Kata sandi minimal 8 karakter.');
    }

    final normalizedEmail = email.trim().toLowerCase();

    if (_dioClient.isRemoteEnabled) {
      try {
        final response = await _dioClient.dio.post(
          '/auth/register',
          data: {
            'nama_user': nama.trim(),
            'email': normalizedEmail,
            'no_wa': noWa.trim(),
            'password': password,
            'role': role,
            'kode_kamar': kodeKamar,
          },
        );
        final body = _asMap(response.data);
        final userMap = _asMap(body['user']);
        return UserModel.fromJson(userMap);
      } on DioException catch (e) {
        throw RepositoryException(_dioClient.extractErrorMessage(e));
      }
    }

    final alreadyExists = _users.any(
      (u) => u.email.toLowerCase() == normalizedEmail,
    );
    if (alreadyExists) {
      throw const RepositoryException('Email sudah terdaftar.');
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    final nextId =
        _users.map((e) => e.idUser).reduce((a, b) => a > b ? a : b) + 1;
    final userBaru = UserModel(
      idUser: nextId,
      namaUser: nama.trim(),
      email: normalizedEmail,
      noWa: noWa.trim(),
      role: role,
      kodeKamar: role == 'penghuni' ? (kodeKamar ?? 'A-08') : null,
    );
    _users.add(userBaru);
    return userBaru;
  }

  /// Memperbarui data profil pengguna yang sedang login.
  Future<UserModel> updateProfile({
    required String namaUser,
    required String noWa,
    String? kontakDarurat,
    String? pekerjaan,
  }) async {
    final trimmedNama = namaUser.trim();
    final trimmedWa = noWa.trim();
    if (trimmedNama.isEmpty || trimmedWa.isEmpty) {
      throw const RepositoryException(
        'Nama lengkap dan nomor WhatsApp wajib diisi.',
      );
    }

    final stored = await _sessionStorage.readSession();
    final existing = _currentUser ?? stored.user;
    if (existing == null) {
      throw const RepositoryException(
        'Sesi pengguna tidak ditemukan. Silakan login ulang.',
      );
    }

    final cleanKontak =
        (kontakDarurat != null && kontakDarurat.trim().isNotEmpty)
        ? kontakDarurat.trim()
        : null;
    final cleanPekerjaan = (pekerjaan != null && pekerjaan.trim().isNotEmpty)
        ? pekerjaan.trim()
        : null;

    if (_dioClient.isRemoteEnabled) {
      try {
        final response = await _dioClient.dio.put(
          '/auth/profile',
          data: {
            'nama_user': trimmedNama,
            'no_wa': trimmedWa,
            'kontak_darurat': cleanKontak,
            'pekerjaan': cleanPekerjaan,
          },
        );
        final body = _asMap(response.data);
        final userMap = _asMap(body['user']);
        final updated = userMap.isNotEmpty
            ? UserModel.fromJson(userMap)
            : existing.copyWith(
                namaUser: trimmedNama,
                noWa: trimmedWa,
                kontakDarurat: cleanKontak,
                pekerjaan: cleanPekerjaan,
              );
        _currentUser = updated;
        await _sessionStorage.saveSession(token: stored.token, user: updated);
        return updated;
      } on DioException catch (e) {
        final code = e.response?.statusCode;
        if (code != 404 && code != 405) {
          throw RepositoryException(_dioClient.extractErrorMessage(e));
        }
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));
    final updated = existing.copyWith(
      namaUser: trimmedNama,
      noWa: trimmedWa,
      kontakDarurat: cleanKontak,
      pekerjaan: cleanPekerjaan,
    );

    final idx = _users.indexWhere((u) => u.idUser == existing.idUser);
    if (idx != -1) {
      _users[idx] = updated;
    }
    _currentUser = updated;
    await _sessionStorage.saveSession(
      token: stored.token ?? 'local_session_${updated.idUser}',
      user: updated,
    );
    return updated;
  }

  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await _sessionStorage.clearSession();
    _dioClient.clearToken();
    _currentUser = null;
  }
}