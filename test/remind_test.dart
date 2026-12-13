import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/io/remind.dart';

void main() {
  test('waNumber normalises Pakistani mobile numbers to international form', () {
    expect(waNumber('0300 1234567'), '923001234567');
    expect(waNumber('03211234567'), '923211234567');
    expect(waNumber('923001234567'), '923001234567');
    expect(waNumber('3001234567'), '923001234567');
    expect(waNumber(''), '');
  });
}
