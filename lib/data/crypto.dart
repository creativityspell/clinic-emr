// Symmetric encryption for the clinic database and backups.
// The 256-bit master key is generated on first use and kept in the platform
// keystore (Windows DPAPI / Android Keystore) via flutter_secure_storage, so
// the key never lives in the JSON blob or in shared_preferences.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto_pkg;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'key_fallback_io.dart' if (dart.library.html) 'key_fallback_web.dart';
import 'build_config.dart';

class CryptoService {
  static const String _keyName = 'gp_clinic_emr_master_key_v1';
  final FlutterSecureStorage _store = const FlutterSecureStorage();
  final AesGcm _algo = AesGcm.with256bits();
  SecretKey? _key;
  SecretKey? _sharedCache;
  String _sharedSecret = kCloudSecret;

  /// Sets the clinic-wide sync secret used to derive the shared data key.
  /// Private builds start with the embedded secret; the web/public build gets it
  /// from Settings, so the secret is never baked into a public bundle.
  void setSharedSecret(String s) {
    _sharedSecret = s.trim();
    _sharedCache = null;
  }

  /// A key shared by every device in this clinic, derived from the sync secret.
  /// This is what makes cloud backups decryptable on the other devices. Null
  /// when no secret is configured.
  SecretKey? get _sharedKey {
    if (_sharedSecret.isEmpty) return null;
    final c = _sharedCache;
    if (c != null) return c;
    final digest = crypto_pkg.sha256.convert(utf8.encode('clinic-sync-key|$_sharedSecret'));
    final k = SecretKey(digest.bytes);
    _sharedCache = k;
    return k;
  }

  /// Whether a master key has already been created on this device.
  Future<bool> get hasKey async {
    final s = await _store.read(key: _keyName);
    return s != null && s.isNotEmpty;
  }

  /// Returns the 256-bit master key, creating and persisting it on first use.
  /// If the stored key can't be read (e.g. the platform keystore was reset after
  /// a reinstall), a fresh key is generated so the app keeps working.
  Future<SecretKey> get _masterKey async {
    final cached = _key;
    if (cached != null) return cached;
    String? stored;
    try {
      stored = await _store.read(key: _keyName);
    } catch (_) {
      stored = null;
    }
    if (stored == null || stored.isEmpty) {
      try {
        stored = await readKeyFallback();
      } catch (_) {}
    }
    if (stored != null && stored.isNotEmpty) {
      try {
        final k = SecretKey(base64Decode(stored));
        _key = k;
        return k;
      } catch (_) {}
    }
    final fresh = await _algo.newSecretKey();
    final bytes = await fresh.extractBytes();
    final encoded = base64Encode(bytes);
    try {
      await _store.write(key: _keyName, value: encoded);
    } catch (_) {
      // Secure storage unavailable (e.g. sandboxed): keep the key in a private file.
      try {
        await writeKeyFallback(encoded);
      } catch (_) {}
    }
    _key = fresh;
    return fresh;
  }

  /// AES-GCM-encrypts [clearBytes] with [key]. Returns nonce|ciphertext|mac.
  Future<Uint8List> encryptWith(SecretKey key, List<int> clearBytes) async {
    final box = await _algo.encrypt(clearBytes, secretKey: key);
    return Uint8List.fromList([...box.nonce, ...box.cipherText, ...box.mac.bytes]);
  }

  /// Reverses [encryptWith] using the same [key].
  Future<Uint8List> decryptWith(SecretKey key, List<int> encrypted) async {
    if (encrypted.length < 28) {
      throw const FormatException('Ciphertext is too short.');
    }
    final nonce = encrypted.sublist(0, 12);
    final cipher = encrypted.sublist(12, encrypted.length - 16);
    final mac = encrypted.sublist(encrypted.length - 16);
    final box = SecretBox(cipher, nonce: nonce, mac: Mac(mac));
    final clear = await _algo.decrypt(box, secretKey: key);
    return Uint8List.fromList(clear);
  }

  /// AES-GCM-encrypts [clearBytes] with the clinic key (shared across devices).
  Future<Uint8List> encryptBytes(List<int> clearBytes) async {
    final key = _sharedKey ?? await _masterKey;
    return encryptWith(key, clearBytes);
  }

  /// Reverses [encryptBytes]. Tries the shared key first, then this device's
  /// original master key (so data written before the shared key still opens).
  Future<Uint8List> decryptBytes(List<int> encrypted) async {
    final shared = _sharedKey;
    if (shared != null) {
      try {
        return await decryptWith(shared, encrypted);
      } catch (_) {}
    }
    try {
      final key = await _masterKey;
      return await decryptWith(key, encrypted);
    } catch (_) {
      throw const FormatException('Cannot decrypt on this device.');
    }
  }

  /// Encrypts a UTF-8 string to a base64 string (safe to put in shared_preferences).
  Future<String> encryptString(String plaintext) async =>
      base64Encode(await encryptBytes(utf8.encode(plaintext)));

  /// Decrypts a value produced by [encryptString].
  Future<String> decryptString(String encoded) async =>
      utf8.decode(await decryptBytes(base64Decode(encoded)));

  /// Removes the key. Used only by "wipe all data" — after this, encrypted
  /// backups can no longer be opened on this device.
  Future<void> wipeKey() async {
    await _store.delete(key: _keyName);
    _key = null;
  }
}

/// Password / PIN hashing. Uses PBKDF2-like repeated SHA-256 with a per-user
/// random salt so a leaked store does not reveal plaintext PINs or passwords.
class PasswordHasher {
  String _digest(String password, String salt) {
    final key = utf8.encode(salt);
    List<int> mac = utf8.encode('$salt:$password');
    // Stretch with HMAC-SHA256 so PINs/passwords are not stored or brute-forced
    // in plaintext. Kept low enough that the hash stays fast on low-end devices
    // (a 4-digit PIN is additionally protected by the 5-attempt lockout).
    for (var i = 0; i < 2000; i++) {
      mac = crypto_pkg.Hmac(crypto_pkg.sha256, key).convert(mac).bytes;
    }
    return base64Encode(mac);
  }

  String hash(String password, String salt) => _digest(password, salt);

  bool verify(String password, String salt, String expected) =>
      _digest(password, salt) == expected;
}

/// Cryptographically random hex string (used for salts). [bytes] bytes of entropy.
String randomHex(int bytes) {
  final r = Random.secure();
  return List.generate(bytes, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}
