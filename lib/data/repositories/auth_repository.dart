import 'package:dio/dio.dart';

import '../../core/network/dio_client.dart';
import '../models/user_model.dart';
import '../services/fcm_service.dart';
import 'repository_exception.dart';

class AuthRepository {
  AuthRepository({FcmService? fcmService, DioClient? dioClient})
    : _fcmService = fcmService ?? FcmService.instance,
      _dioClient = dioClient ?? DioClient.instance;

  final FcmService _fcmService;
  final DioClient _dioClient;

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
        final response = await _dioClient.dio.post<Map<String, dynamic>>(
          '/auth/login',
          data: <String, dynamic>{
            'email': normalizedEmail,
            'password': password,
            'fcm_token': fcmToken,
          },
        );
        final body = response.data ?? <String, dynamic>{};
        _dioClient.setToken(body['token']?.toString());
        final userMap = body['user'] as Map<String, dynamic>? ?? <String, dynamic>{};
        _currentUser = UserModel.fromJson(userMap);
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
      return _currentUser!;
    }

    final isPemilik = normalizedEmail.contains('admin') ||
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
    return _currentUser!;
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
        final response = await _dioClient.dio.post<Map<String, dynamic>>(
          '/auth/register',
          data: <String, dynamic>{
            'nama_user': nama.trim(),
            'email': normalizedEmail,
            'no_wa': noWa.trim(),
            'password': password,
            'role': role,
            'kode_kamar': kodeKamar,
          },
        );
        final body = response.data ?? <String, dynamic>{};
        final userMap = body['user'] as Map<String, dynamic>? ?? <String, dynamic>{};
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

  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _dioClient.clearToken();
    _currentUser = null;
  }
}
