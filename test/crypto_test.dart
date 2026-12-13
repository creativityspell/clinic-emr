import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/crypto.dart';

void main() {
  group('PasswordHasher', () {
    final h = PasswordHasher();
    test('hashes and verifies', () {
      final salt = randomHex(16);
      final hash = h.hash('secret123', salt);
      expect(h.verify('secret123', salt, hash), isTrue);
      expect(h.verify('wrong', salt, hash), isFalse);
    });

    test('is deterministic for the same salt', () {
      final salt = randomHex(16);
      expect(h.hash('abcd', salt), h.hash('abcd', salt));
    });

    test('differs across salts', () {
      expect(h.hash('1234', randomHex(16)), isNot(h.hash('1234', randomHex(16))));
    });
  });

  group('randomHex', () {
    test('has the requested length and is random', () {
      expect(randomHex(16).length, 32);
      expect(randomHex(16), isNot(randomHex(16)));
    });
  });

  group('CryptoService', () {
    test('AES-GCM round-trips bytes', () async {
      final algo = AesGcm.with256bits();
      final key = await algo.newSecretKey();
      final svc = CryptoService();
      final plain = utf8.encode('patient data: Muhammad Ali, CNIC 12345-6789012-3');
      final enc = await svc.encryptWith(key, plain);
      final dec = await svc.decryptWith(key, enc);
      expect(dec, isA<Uint8List>());
      expect(utf8.decode(dec), utf8.decode(plain));
      expect(base64Encode(enc), isNot(base64Encode(plain)));
    });

    test('tampered ciphertext is rejected', () async {
      final algo = AesGcm.with256bits();
      final key = await algo.newSecretKey();
      final svc = CryptoService();
      final enc = await svc.encryptWith(key, utf8.encode('hello'));
      final bad = Uint8List.fromList(enc);
      bad[bad.length - 1] ^= 0xFF; // flip a bit in the MAC
      expect(() => svc.decryptWith(key, bad), throwsA(anything));
    });
  });
}
