// Storage abstraction: the app persists a single encrypted JSON snapshot.
// Platform implementations live in storage_io.dart (SQLite) and
// storage_web.dart (SharedPreferences / localStorage on the web).
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'crypto.dart';

abstract class StorageService {
  Future<Map<String, dynamic>?> load();
  Future<void> save(Map<String, dynamic> data);
}

/// Decodes an encrypted (or legacy plaintext) stored value.
Future<Map<String, dynamic>?> decodeStored(String raw, CryptoService crypto) async {
  try {
    final plain = await crypto.decryptString(raw);
    final j = jsonDecode(plain);
    if (j is Map) return Map<String, dynamic>.from(j);
  } catch (_) {}
  try {
    final j = jsonDecode(raw);
    if (j is Map) return Map<String, dynamic>.from(j);
  } catch (_) {}
  return null;
}

class JsonStorageService implements StorageService {
  static const String storeKey = 'gp_clinic_emr_state_v1';
  static const String damagedKey = 'gp_clinic_emr_state_v1_damaged';
  final CryptoService crypto;
  JsonStorageService(this.crypto);

  @override
  Future<Map<String, dynamic>?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storeKey);
      if (raw == null || raw.isEmpty) return null;
      final map = await decodeStored(raw, crypto);
      if (map != null) return map;
      await prefs.setString(damagedKey, raw);
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enc = await crypto.encryptString(jsonEncode(data));
      await prefs.setString(storeKey, enc);
    } catch (_) {}
  }
}
