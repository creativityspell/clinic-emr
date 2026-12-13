import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/models.dart';

void main() {
  test('multiple diagnoses serialize and join', () {
    final p = Patient(id: 1, mr: 'MR-1', tok: 1, name: 'Test', bill: Bill.initial(1000), dxs: [
      Diagnosis(code: 'K21', text: 'GERD'),
      Diagnosis(code: 'J30', text: 'Allergic rhinitis'),
    ]);
    expect(p.dx, 'GERD, Allergic rhinitis');
    expect(p.dxCode, 'K21, J30');
    final p2 = Patient.fromJson(p.toJson());
    expect(p2.dxs.length, 2);
    expect(p2.dxs[0].code, 'K21');
    expect(p2.dxs[1].text, 'Allergic rhinitis');
  });

  test('migrates old single dx/dxCode into a list', () {
    final j = <String, dynamic>{
      'id': 1,
      'mr': 'MR-1',
      'tok': 1,
      'name': 'Test',
      'dx': 'Gastritis',
      'dxCode': 'K29',
      'bill': Bill.initial(1000).toJson(),
    };
    final p = Patient.fromJson(j);
    expect(p.dxs.length, 1);
    expect(p.dxs[0].code, 'K29');
    expect(p.dxs[0].text, 'Gastritis');
  });
}
