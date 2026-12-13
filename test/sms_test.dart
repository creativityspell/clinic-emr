import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/app_state.dart';
import 'package:gp_clinic_emr/data/models.dart';
import 'package:gp_clinic_emr/data/sms_content.dart';

void main() {
  test('sms text includes greeting and diagnoses, omits PMDC by default', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final p = a.patients.first;
    p.dxs.add(Diagnosis(code: 'J30', text: 'Allergic rhinitis'));
    final t = buildSmsText(p);
    expect(t.contains('Dear'), isTrue);
    expect(t.contains('Allergic rhinitis'), isTrue);
    expect(t.contains('PMDC'), isFalse);
  });

  test('sms text respects PMDC toggle', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    a.clinic.pmdc = '12345';
    a.smsComp['pmdc'] = true;
    final t = buildSmsText(a.patients.first);
    expect(t.contains('PMDC 12345'), isTrue);
  });
}
