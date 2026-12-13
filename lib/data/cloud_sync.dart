// Cloud backup/restore + two-way sync of the encrypted state snapshot through a
// small Cloudflare Worker (see cloud/worker.js). All payloads are AES-encrypted
// before they leave the device.
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_state.dart';

class CloudSync {
  static String _base() => app.cloudUrl.trim().replaceAll(RegExp(r'/+$'), '');
  static Map<String, String> _headers() {
    final s = app.cloudSecret.trim();
    return {'content-type': 'application/json', if (s.isNotEmpty) 'x-secret': s};
  }

  static Future<String> backup() async {
    if (app.demoMode) return 'Not available in demo mode';
    final base = _base();
    if (base.isEmpty) return 'No cloud URL set';
    try {
      final blob = await app.exportEncrypted();
      final payload = jsonEncode({'at': DateTime.now().toIso8601String(), 'data': blob});
      final res = await http.put(Uri.parse('$base/backup'), headers: _headers(), body: payload);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        app.markCloud();
        return 'Backed up';
      }
      return 'Failed (${res.statusCode})';
    } catch (e) {
      return 'Error: $e';
    }
  }

  /// Fetches the stored payload and its timestamp. Handles the legacy raw blob.
  static Future<({String at, String data})?> _fetch() async {
    final base = _base();
    if (base.isEmpty) return null;
    final res = await http.get(Uri.parse('$base/backup'), headers: _headers());
    if (res.statusCode != 200) return null;
    final body = res.body.trim();
    try {
      final j = jsonDecode(body);
      if (j is Map && j['data'] is String) {
        return (at: (j['at'] ?? '').toString(), data: j['data'] as String);
      }
    } catch (_) {}
    return (at: '', data: body);
  }

  static Future<String> restore() async {
    if (app.demoMode) return 'Not available in demo mode';
    try {
      final r = await _fetch();
      if (r == null) return 'Nothing to restore';
      final ok = await app.restoreEncrypted(r.data);
      return ok ? 'Restored' : 'Could not decrypt backup';
    } catch (e) {
      return 'Error: $e';
    }
  }

  /// Two-way sync: whichever side is newer wins. Returns a short status.
  static Future<String> syncNow() async {
    if (app.demoMode) return 'Not available in demo mode';
    if (_base().isEmpty) return 'No cloud URL set';
    try {
      final r = await _fetch();
      if (r == null) return await backup();
      final cloudAt = DateTime.tryParse(r.at);
      final local = DateTime.tryParse(app.savedAt);
      if (cloudAt != null && (local == null || cloudAt.isAfter(local))) {
        final ok = await app.restoreEncrypted(r.data);
        if (!ok) return 'Could not decrypt the cloud copy';
        app.markCloud();
        return 'Pulled the newer cloud copy';
      }
      return await backup();
    } catch (e) {
      return 'Error: $e';
    }
  }
}
