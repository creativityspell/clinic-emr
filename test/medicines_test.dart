import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/medicines.dart';

void main() {
  test('medicine directory loads with a broad set', () {
    expect(kMedDirectory, isNotEmpty);
    expect(kMedAllEntries.length, greaterThan(50));
  });

  test('common medicines are present', () {
    expect(kMedAllEntries.any((m) => m.g == 'Paracetamol'), isTrue);
    expect(kMedAllEntries.any((m) => m.g == 'Amoxicillin' && m.cls == 'penicillin'), isTrue);
    expect(kMedAllEntries.any((m) => m.g == 'Metformin' && m.cls == 'biguanide'), isTrue);
    expect(kMedAllEntries.any((m) => m.form == 'syrup'), isTrue);
  });
}
