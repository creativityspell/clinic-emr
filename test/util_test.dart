import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/core/util.dart';

void main() {
  group('doseUrdu', () {
    test('1+0+1 → aik subha, aik sham', () {
      expect(doseUrdu('1+0+1'), 'aik subha, aik sham');
    });
    test('1+1+1 → three slots', () {
      expect(doseUrdu('1+1+1'), 'aik subha, aik dopahar, aik sham');
    });
    test('1+1+1+1 → four slots', () {
      expect(doseUrdu('1+1+1+1'), 'aik subha, aik dopahar, aik sham, aik raat');
    });
    test('2+0+2 → do subha, do sham', () {
      expect(doseUrdu('2+0+2'), 'do subha, do sham');
    });
    test('0+0+1 → aik sham', () {
      expect(doseUrdu('0+0+1'), 'aik sham');
    });
    test('stat → foran', () {
      expect(doseUrdu('1+0+0 (stat)'), 'aik subha, foran');
    });
  });

  group('spoonUrdu', () {
    test('teaspoon', () {
      expect(spoonUrdu('tsp'), 'aik chaye ka chamach');
    });
    test('tablespoon', () {
      expect(spoonUrdu('tbsp'), 'aik khanay ka chamach');
    });
  });
}
