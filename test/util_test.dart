import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/core/util.dart';

void main() {
  group('doseUrdu', () {
    test('1+0+1 -> morning + evening', () {
      expect(doseUrdu('1+0+1'), 'ایک صبح، ایک شام');
    });
    test('1+1+1 -> three slots', () {
      expect(doseUrdu('1+1+1'), 'ایک صبح، ایک دوپہر، ایک شام');
    });
    test('1+1+1+1 -> four slots', () {
      expect(doseUrdu('1+1+1+1'), 'ایک صبح، ایک دوپہر، ایک شام، ایک رات');
    });
    test('2+0+2 -> two morning + two evening', () {
      expect(doseUrdu('2+0+2'), 'دو صبح، دو شام');
    });
    test('0+0+1 -> evening only', () {
      expect(doseUrdu('0+0+1'), 'ایک شام');
    });
    test('stat -> immediately', () {
      expect(doseUrdu('1+0+0 (stat)'), 'ایک صبح، فوراً');
    });
  });

  group('spoonUrdu', () {
    test('teaspoon', () {
      expect(spoonUrdu('tsp'), 'ایک چائے کا چمچ');
    });
    test('tablespoon', () {
      expect(spoonUrdu('tbsp'), 'ایک کھانے کا چمچ');
    });
  });

  group('insUrdu', () {
    test('meal timing chips', () {
      expect(insUrdu('After meals'), 'کھانے کے بعد');
      expect(insUrdu('Before meals'), 'کھانے سے پہلے');
      expect(insUrdu('Before breakfast'), 'ناشتے سے پہلے');
      expect(insUrdu('At night'), 'رات کو');
      expect(insUrdu('If needed'), 'حسب ضرورت');
    });
  });
}
