// Follow-up reminders via WhatsApp "click-to-chat" and SMS. Free, no API needed —
// the app just opens WhatsApp/SMS with a pre-filled message; staff taps send.
import 'package:url_launcher/url_launcher.dart';

import '../core/util.dart';
import '../data/models.dart';

/// Normalises a Pakistani mobile number to international WhatsApp form (92…).
String waNumber(String phone) {
  var d = digits(phone);
  if (d.startsWith('0')) d = '92${d.substring(1)}';
  if (d.length == 10) d = '92$d';
  return d;
}

String _remindText(Patient p, String clinicName) =>
    'Dear ${p.displayName}, a friendly reminder from $clinicName for your follow-up. Please contact us if you cannot attend.';

Future<void> remindWhatsApp(Patient p, String clinicName) async {
  final n = waNumber(p.phone);
  if (n.isEmpty) return;
  final uri = Uri.parse('https://wa.me/$n?text=${Uri.encodeComponent(_remindText(p, clinicName))}');
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<void> remindSms(Patient p, String clinicName) async {
  final n = digits(p.phone);
  if (n.isEmpty) return;
  final uri = Uri.parse('sms:$n?body=${Uri.encodeComponent(_remindText(p, clinicName))}');
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
