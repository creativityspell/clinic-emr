// Outbound messaging: WhatsApp-first (click-to-chat, free) with an SMS fallback,
// plus automatic send through a configured gateway (see cloud/worker.js).
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../core/util.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'remind.dart';

/// Sends through the configured gateway (Cloudflare Worker → Twilio/SMS).
/// Returns a short status for the UI.
Future<String> sendViaGateway(String to, String text) async {
  final base = app.cloudUrl.trim();
  if (base.isEmpty) return 'No gateway configured';
  final secret = app.cloudSecret.trim();
  try {
    final uri = Uri.parse('${base.replaceAll(RegExp(r'/+$'), '')}/sms');
    final res = await http.post(
      uri,
      headers: {'content-type': 'application/json', if (secret.isNotEmpty) 'x-secret': secret},
      body: jsonEncode({'to': to, 'text': text}),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) return 'sent';
    return 'failed (${res.statusCode}): ${res.body}';
  } catch (e) {
    return 'error: $e';
  }
}

/// Opens WhatsApp if it can handle the link; otherwise falls back to SMS.
Future<void> openWhatsAppThenSms(Patient p, String text) async {
  final n = waNumber(p.phone);
  if (n.isNotEmpty) {
    final uri = Uri.parse('https://wa.me/$n?text=${Uri.encodeComponent(text)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
  }
  await openSms(p, text);
}

Future<void> openSms(Patient p, String text) async {
  final n = digits(p.phone);
  if (n.isEmpty) return;
  final uri = Uri.parse('sms:$n?body=${Uri.encodeComponent(text)}');
  if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
}
