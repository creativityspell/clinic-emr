// Cloud backup/restore + two-way sync of the encrypted state snapshot through a
// small Cloudflare Worker (see cloud/worker.js). All payloads are AES-encrypted
// before they leave the device.
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_state.dart';
import 'auth.dart';
import 'models.dart';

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
      final gen = app.syncGen;
      var blob = await app.exportEncrypted();
      // A wipe may have cleared the clinic while the snapshot was encrypting.
      if (app.syncGen != gen) blob = await app.exportEncrypted();
      String? accounts;
      try {
        // Accounts are synced too (so a user created on one device can sign in
        // on the others). Encrypted with the same shared key.
        accounts = await app.crypto.encryptString(jsonEncode(auth.accounts.map((a) => a.toJson()).toList()));
      } catch (_) {}
      final payload = jsonEncode({
        'at': DateTime.now().toIso8601String(),
        'data': blob,
        if (accounts != null) 'accounts': accounts,
      });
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

  /// Fetches the stored payload, its timestamp and the encrypted account list.
  /// Handles the legacy raw blob.
  static Future<({String at, String data, String? accounts})?> _fetch() async {
    final base = _base();
    if (base.isEmpty) return null;
    final res = await http.get(Uri.parse('$base/backup'), headers: _headers());
    if (res.statusCode != 200) return null;
    final body = res.body.trim();
    try {
      final j = jsonDecode(body);
      if (j is Map && j['data'] is String) {
        return (at: (j['at'] ?? '').toString(), data: j['data'] as String, accounts: j['accounts'] is String ? j['accounts'] as String : null);
      }
    } catch (_) {}
    return (at: '', data: body, accounts: null);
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

  /// Adds accounts from the cloud copy that this device does not have yet.
  static Future<int> _mergeAccounts(String? enc) async {
    if (enc == null || enc.isEmpty) return 0;
    try {
      final plain = await app.crypto.decryptString(enc);
      final list = (jsonDecode(plain) as List).map((e) => Account.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      return await auth.importAccounts(list);
    } catch (_) {
      return 0;
    }
  }

  /// Two-way sync: merges records (newer wins / union), accounts, then pushes.
  static Future<String> syncNow() async {
    if (app.demoMode) return 'Not available in demo mode';
    if (_base().isEmpty) return 'No cloud URL set';
    final gen = app.syncGen;
    try {
      final r = await _fetch();
      if (app.syncGen != gen) return backup();
      if (r == null) return await backup();
      final cloudMap = await app.decryptBlob(r.data);
      if (cloudMap == null) return 'Could not decrypt the cloud copy';
      if (app.syncGen != gen) return backup();
      final cloudAt = DateTime.tryParse(r.at);
      final localAt = DateTime.tryParse(app.savedAt);
      final preferCloud = cloudAt != null && (localAt == null || cloudAt.isAfter(localAt));
      final res = app.mergeCloud(cloudMap, preferCloud: preferCloud, snapshotAt: r.at);
      if (app.syncGen != gen) return backup();
      final accountsAdded = await _mergeAccounts(r.accounts);
      final pushed = await backup();
      if (pushed != 'Backed up') return pushed;
      final added = res[0], changed = res[1];
      if (added + changed == 0 && accountsAdded == 0) return 'Already up to date';
      return 'Merged: $added new, $changed updated${accountsAdded > 0 ? ', $accountsAdded account(s)' : ''}';
    } catch (e) {
      return 'Error: $e';
    }
  }
}
