import 'dart:async';

import 'package:dio/dio.dart';

import '../../core/network/dio_client.dart';

class FcmNotificationPayload {
  const FcmNotificationPayload({
    required this.title,
    required this.body,
    required this.type,
    this.targetId,
    required this.receivedAt,
  });

  final String title;
  final String body;

  /// 'komplain' | 'pengumuman' | 'pembayaran'
  final String type;
  final int? targetId;
  final DateTime receivedAt;
}

class FcmService {
  FcmService._internal();
  static final FcmService instance = FcmService._internal();

  final StreamController<FcmNotificationPayload> _notificationController =
      StreamController<FcmNotificationPayload>.broadcast();

  String? _cachedToken;

  Stream<FcmNotificationPayload> get onMessageStream =>
      _notificationController.stream;

  /// Mengambil token FCM perangkat untuk disinkronkan ke tabel kostASIH_md_user.
  Future<String> getFcmToken() async {
    if (_cachedToken != null) return _cachedToken!;
    _cachedToken =
        'fcm_kostasih_device_${DateTime.now().millisecondsSinceEpoch}';
    return _cachedToken!;
  }

  /// Menyinkronkan token perangkat aktif ke backend REST API saat sesi aktif.
  Future<void> syncTokenToBackend(DioClient dioClient, {int? idUser}) async {
    final token = await getFcmToken();
    if (!dioClient.isRemoteEnabled) return;
    try {
      await dioClient.dio.post<void>(
        '/auth/fcm-token',
        data: <String, dynamic>{
          'fcm_token': token,
          'id_user': ?idUser,
        },
      );
    } on DioException {
      // Sinkronisasi token bersifat best-effort agar tidak mengganggu alur login.
    }
  }

  /// Mengambil daftar notifikasi tersimpan dari backend REST API.
  Future<List<Map<String, dynamic>>> fetchNotifications(
    DioClient dioClient, {
    int? idUser,
  }) async {
    if (!dioClient.isRemoteEnabled) {
      return const <Map<String, dynamic>>[];
    }
    try {
      final response = await dioClient.dio.get<Map<String, dynamic>>(
        '/notifikasi',
        queryParameters: idUser != null
            ? <String, dynamic>{'id_user': idUser}
            : null,
      );
      final raw = response.data?['data'] as List<dynamic>? ?? <dynamic>[];
      return raw.whereType<Map<String, dynamic>>().toList();
    } on DioException {
      return const <Map<String, dynamic>>[];
    }
  }

  /// Listener notifikasi foreground & background.
  void initializeListeners({
    void Function(FcmNotificationPayload payload)? onForegroundMessage,
  }) {
    if (onForegroundMessage != null) {
      onMessageStream.listen(onForegroundMessage);
    }
  }

  /// Memicu notifikasi push saat ada perubahan status komplain, pembayaran, atau siaran baru.
  Future<void> sendPushNotification({
    required String title,
    required String body,
    required String type,
    int? targetId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final payload = FcmNotificationPayload(
      title: title,
      body: body,
      type: type,
      targetId: targetId,
      receivedAt: DateTime.now(),
    );
    _notificationController.add(payload);
  }

  void dispose() {
    _notificationController.close();
  }
}
