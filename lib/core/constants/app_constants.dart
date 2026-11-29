import 'dart:io';

import 'package:flutter/foundation.dart';

/// Konstanta bersama aplikasi KosAsih.
abstract final class AppConstants {
  /// Override saat build/run via `--dart-define=API_BASE_URL=http://...`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Deteksi apakah kode sedang berjalan di dalam `flutter test`.
  static bool get isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  /// Base URL otomatis sesuai platform jika `API_BASE_URL` tidak diisi.
  static String get resolvedBaseUrl {
    if (baseUrl.isNotEmpty) return baseUrl;
    if (kIsWeb) return 'http://127.0.0.1:8000/api';
    if (Platform.isAndroid) return 'http://10.0.2.2:8000/api';
    return 'http://127.0.0.1:8000/api';
  }

  static const String rolePemilik = 'pemilik';
  static const String rolePenghuni = 'penghuni';

  static const int primaryColorValue = 0xFF1545C7;
}
