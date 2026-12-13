// Cloud backup/restore of the encrypted state snapshot through a small
// Cloudflare Worker (see cloud/worker.js). All payloads are AES-encrypted
// before they leave the device.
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
      final res = await http.put(Uri.parse('$base/backup'), headers: _headers(), body: blob);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        app.markCloud();
        return 'Backed up';
      }
      return 'Failed (${res.statusCode})';
    } catch (e) {
      return 'Error: $e';
    }
  }

  static Future<String> restore() async {
    final base = _base();
    if (base.isEmpty) return 'No cloud URL set';
    try {
      final res = await http.get(Uri.parse('$base/backup'), headers: _headers());
      if (res.statusCode != 200) return 'Failed (${res.statusCode})';
      final ok = await app.restoreEncrypted(res.body);
      return ok ? 'Restored' : 'Could not decrypt backup';
    } catch (e) {
      return 'Error: $e';
    }
  }
}
