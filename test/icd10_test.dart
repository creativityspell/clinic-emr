import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/icd10.dart';

void main() {
  test('ICD-10 data loads and is searchable', () {
    expect(kIcdChapters, isNotEmpty);
    expect(kIcdAllCodes, isNotEmpty);
    expect(kIcdAllCodes.any((c) => c.code == 'J02.0' && c.title.contains('Streptococcal')), isTrue);
    expect(kIcdAllCodes.any((c) => c.code == 'J03.0' && c.title.contains('Streptococcal')), isTrue);
    expect(kIcdAllCodes.any((c) => c.code == 'M54.2' && c.title.contains('Cervicalgia')), isTrue);
    final tonsil = kIcdChapters.expand((ch) => ch.codes).firstWhere((c) => c.code == 'J03');
    expect(tonsil.children.map((c) => c.code), containsAll(['J03.0', 'J03.9']));
  });

  test('codes are unique', () {
    final codes = kIcdAllCodes.where((c) => c.code.isNotEmpty).map((c) => c.code).toList();
    expect(codes.toSet().length, codes.length);
  });
}
