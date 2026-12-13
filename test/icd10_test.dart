import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/icd10.dart';

void main() {
  test('ICD-10 data loads and is searchable', () {
    expect(kIcdChapters, isNotEmpty);
    expect(kIcdAllCodes, isNotEmpty);
    expect(kIcdAllCodes.any((c) => c.code == 'J02.0' && c.title.contains('Streptococcal')), isTrue);
    expect(kIcdAllCodes.any((c) => c.code == 'E11' && c.title.contains('diabetes')), isTrue);
  });

  test('codes are unique', () {
    final codes = kIcdAllCodes.where((c) => c.code.isNotEmpty).map((c) => c.code).toList();
    expect(codes.toSet().length, codes.length);
  });
}
