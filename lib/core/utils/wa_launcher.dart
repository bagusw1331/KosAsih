import 'package:flutter/services.dart';

import 'wa_launcher_stub.dart'
    if (dart.library.js_interop) 'wa_launcher_web.dart';

class WaLauncher {
  const WaLauncher._();

  static String normalizePhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('0')) {
      return '62${digits.substring(1)}';
    }
    if (digits.startsWith('8')) {
      return '62$digits';
    }
    return digits;
  }

  static Future<String> openChat({
    required String rawPhone,
    required String namaPenghuni,
    String? kodeKamar,
    String? customMessage,
  }) async {
    final phone = normalizePhone(rawPhone);
    if (phone.isEmpty) {
      return 'Nomor WhatsApp penghuni tidak valid.';
    }
    final kamarInfo = (kodeKamar != null && kodeKamar.trim().isNotEmpty)
        ? ' (Kamar $kodeKamar)'
        : '';
    final text = (customMessage != null && customMessage.trim().isNotEmpty)
        ? customMessage.trim()
        : 'Halo $namaPenghuni$kamarInfo, kami dari pengelola KosAsih Residence.';
    final url = 'https://wa.me/$phone?text=${Uri.encodeComponent(text)}';

    await Clipboard.setData(ClipboardData(text: rawPhone));
    final opened = await openExternalUrl(url);
    if (opened) {
      return 'Membuka WhatsApp $namaPenghuni ($rawPhone)...';
    }
    return 'Nomor WA $rawPhone disalin. Buka: $url';
  }
}