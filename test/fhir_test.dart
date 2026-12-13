import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/app_state.dart';
import 'package:gp_clinic_emr/data/models.dart';

void main() {
  test('exportFhir produces a Bundle with Patient resources', () {
    final a = AppState();
    a.loadDemo();
    final j = jsonDecode(a.exportFhir()) as Map<String, dynamic>;
    expect(j['resourceType'], 'Bundle');
    final entry = (j['entry'] as List).cast<Map<String, dynamic>>();
    expect(entry.any((e) => e['resource']['resourceType'] == 'Patient'), isTrue);
  });

  test('exportFhir includes a Condition for a coded diagnosis', () {
    final a = AppState();
    a.loadDemo();
    // add a coded diagnosis to the first patient
    a.patients.first.dxs.add(Diagnosis(code: 'K21', text: 'GERD'));
    final j = jsonDecode(a.exportFhir()) as Map<String, dynamic>;
    final entry = (j['entry'] as List).cast<Map<String, dynamic>>();
    final cond = entry.where((e) => e['resource']['resourceType'] == 'Condition');
    expect(cond.any((e) => e['resource']['code']['text'] == 'GERD'), isTrue);
  });
}
