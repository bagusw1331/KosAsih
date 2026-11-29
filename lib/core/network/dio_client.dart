import 'package:dio/dio.dart';

import '../constants/app_constants.dart';

/// HTTP client terpusat menggunakan Dio dengan dukungan JWT Bearer token.
class DioClient {
  DioClient._internal()
    : dio = Dio(
        BaseOptions(
          baseUrl: AppConstants.resolvedBaseUrl,
          connectTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 10),
          headers: const <String, dynamic>{'Accept': 'application/json'},
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          if (_token != null && _token!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          handler.next(options);
        },
      ),
    );
  }

  static final DioClient instance = DioClient._internal();

  factory DioClient() => instance;

  final Dio dio;
  String? _token;

  String? get token => _token;

  /// Aktif pada `flutter run` (bukan `flutter test`).
  bool get isRemoteEnabled =>
      !AppConstants.isTestEnv && AppConstants.resolvedBaseUrl.isNotEmpty;

  void setToken(String? token) {
    _token = token;
  }

  void clearToken() {
    _token = null;
  }

  /// Mengekstrak pesan error yang ramah pengguna dari [DioException].
  String extractErrorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Tidak dapat terhubung ke server API (${AppConstants.resolvedBaseUrl}). Pastikan backend PHP & MySQL aktif.';
    }
    return e.message ?? 'Terjadi kesalahan jaringan.';
  }
}
