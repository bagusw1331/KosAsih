import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../models/user_model.dart';

/// Penyimpanan sesi autentikasi lokal (JWT token & profil user) lintas restart
/// tanpa bergantung pada plugin native yang membutuhkan symlink platform.
class SessionStorageService {
  SessionStorageService({
    this._customDirectoryPath,
    this._forceInMemory,
  });

  static final SessionStorageService instance = SessionStorageService();

  final String? _customDirectoryPath;
  final bool? _forceInMemory;
  Map<String, dynamic>? _memoryStore;

  bool get _useMemoryOnly =>
      _forceInMemory ?? (kIsWeb || AppConstants.isTestEnv);

  File? _resolveSessionFile() {
    if (_useMemoryOnly) return null;
    final baseDir =
        _customDirectoryPath ??
        Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['APPDATA'] ??
        Platform.environment['HOME'] ??
        Directory.systemTemp.path;
    return File('$baseDir${Platform.pathSeparator}.kosasih_session.json');
  }

  Future<void> saveSession({String? token, required UserModel user}) async {
    final payload = <String, dynamic>{
      'token': token,
      'user': user.toJson(),
      'saved_at': DateTime.now().toIso8601String(),
    };

    if (_useMemoryOnly) {
      _memoryStore = payload;
      return;
    }

    try {
      final file = _resolveSessionFile();
      if (file == null) return;
      if (!await file.parent.exists()) {
        await file.parent.create(recursive: true);
      }
      await file.writeAsString(jsonEncode(payload), flush: true);
    } catch (_) {
      _memoryStore = payload;
    }
  }

  Future<({String? token, UserModel? user})> readSession() async {
    Map<String, dynamic>? payload;

    if (_useMemoryOnly) {
      payload = _memoryStore;
    } else {
      try {
        final file = _resolveSessionFile();
        if (file != null && await file.exists()) {
          final raw = await file.readAsString();
          if (raw.trim().isNotEmpty) {
            final decoded = jsonDecode(raw);
            if (decoded is Map<String, dynamic>) {
              payload = decoded;
            }
          }
        }
      } catch (_) {
        payload = _memoryStore;
      }
    }

    if (payload == null) {
      return (token: null, user: null);
    }

    final token = payload['token']?.toString();
    final rawUser = payload['user'];
    final UserModel? user = rawUser is Map<String, dynamic>
        ? UserModel.fromJson(rawUser)
        : null;
    return (token: token, user: user);
  }

  Future<void> clearSession() async {
    _memoryStore = null;
    if (_useMemoryOnly) return;

    try {
      final file = _resolveSessionFile();
      if (file != null && await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Abaikan kegagalan I/O non-kritis saat membersihkan cache sesi lokal.
    }
  }
}
