// Storage abstraction: the app persists a single encrypted JSON snapshot.
// `SqliteStorageService` is the default (a SQLite database), and
// `JsonStorageService` (SharedPreferences) is kept for migration/fallback.
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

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

/// SQLite-backed storage. The encrypted snapshot lives in a single `kv` row.
/// A future per-entity SQLite backend can replace this behind the same interface.
class SqliteStorageService implements StorageService {
  final CryptoService crypto;
  Database? _db;
  SqliteStorageService(this.crypto);

  /// Finds the first writable data directory: app-support (production),
  /// the working directory (sandboxed/test), then the temp dir.
  Future<Directory> _dataDir() async {
    final candidates = <Future<Directory> Function()>[
      () async => await getApplicationSupportDirectory(),
      () async => Directory('${Directory.current.path}${Platform.pathSeparator}clinic_data'),
      () async => Directory('${Directory.systemTemp.path}${Platform.pathSeparator}gp_clinic_emr'),
    ];
    for (final c in candidates) {
      try {
        final d = await c();
        await d.create(recursive: true);
        final probe = File('${d.path}${Platform.pathSeparator}.probe');
        await probe.writeAsString('ok');
        await probe.delete();
        return d;
      } catch (_) {}
    }
    return Directory.systemTemp;
  }

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final dir = await _dataDir();
    final path = '${dir.path}${Platform.pathSeparator}clinic_state.db';
    final db = sqlite3.open(path);
    db.execute('CREATE TABLE IF NOT EXISTS kv (k TEXT PRIMARY KEY, v TEXT NOT NULL)');
    _db = db;
    return db;
  }

  @override
  Future<Map<String, dynamic>?> load() async {
    try {
      final db = await _open();
      final rows = db.select('SELECT v FROM kv WHERE k = ?', ['state']);
      if (rows.isNotEmpty) {
        final raw = rows.first['v'] as String;
        final map = await decodeStored(raw, crypto);
        if (map != null) return map;
      }
    } catch (_) {}
    // Migrate from the legacy SharedPreferences snapshot, if present.
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString(JsonStorageService.storeKey);
      if (legacy != null && legacy.isNotEmpty) {
        final map = await decodeStored(legacy, crypto);
        if (map != null) {
          await save(map); // copy into SQLite
          return map;
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> save(Map<String, dynamic> data) async {
    try {
      final db = await _open();
      final enc = await crypto.encryptString(jsonEncode(data));
      db.execute('INSERT OR REPLACE INTO kv (k, v) VALUES (?, ?)', ['state', enc]);
    } catch (_) {}
  }
}
