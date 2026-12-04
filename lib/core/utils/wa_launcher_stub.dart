import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;

/// Opens external URLs and falls back from WhatsApp to browser/WhatsApp Web.
Future<bool> openExternalUrl(String url) async {
  final target = Uri.parse(url);
  final candidates = <Uri>[
    if (target.host == 'wa.me')
      Uri(
        scheme: 'whatsapp',
        host: 'send',
        queryParameters: <String, String>{
          'phone': target.pathSegments.isNotEmpty
              ? target.pathSegments.last
              : '',
          ...target.queryParameters,
        },
      ),
    target,
  ];

  for (final uri in candidates) {
    try {
      final opened = await launcher.launchUrl(
        uri,
        mode: launcher.LaunchMode.externalApplication,
      );
      if (opened) return true;
    } on PlatformException {
      continue;
    }
  }
  return false;
}