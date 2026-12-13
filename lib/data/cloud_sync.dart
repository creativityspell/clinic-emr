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

  /// Two-way sync: merges records by uid (newer wins), then pushes the result.
  static Future<String> syncNow() async {
    if (app.demoMode) return 'Not available in demo mode';
    if (_base().isEmpty) return 'No cloud URL set';
    try {
      final r = await _fetch();
      if (r == null) return await backup();
      final cloudMap = await app.decryptBlob(r.data);
      if (cloudMap == null) return 'Could not decrypt the cloud copy';
      final res = app.mergeCloud(cloudMap);
      final pushed = await backup();
      if (pushed != 'Backed up') return pushed;
      final added = res[0], changed = res[1];
      return added + changed == 0 ? 'Already up to date' : 'Merged: $added new, $changed updated';
    } catch (e) {
      return 'Error: $e';
    }
  }
}
