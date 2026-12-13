import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/app_state.dart';
import 'package:gp_clinic_emr/data/models.dart';

void main() {
  test('mergeCloud adds patients that only the cloud has', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final base = a.patients.length;
    final cloud = <String, dynamic>{
      'patients': [
        Patient(id: 999, uid: 'u-new', updated: '2030-01-01T00:00:00', mr: 'MR-999', tok: 1, name: 'Cloud Patient', bill: Bill.initial(0)).toJson(),
      ],
    };
    final r = a.mergeCloud(cloud);
    expect(a.patients.length, base + 1);
    expect(r[0], 1);
  });

  test('mergeCloud keeps the newer version of the same uid', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final p = a.patients.first;
    p.uid = 'u1';
    p.updated = '2020-01-01T00:00:00';
    p.name = 'Old';
    final newer = Map<String, dynamic>.from(p.toJson());
    newer['updated'] = '2030-01-01T00:00:00';
    newer['name'] = 'Newer';
    final r = a.mergeCloud(<String, dynamic>{
      'patients': [newer],
    });
    expect(r[1], 1);
    expect(a.patients.firstWhere((x) => x.uid == 'u1').name, 'Newer');
  });

  test('mergeCloud ignores older versions', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final p = a.patients.first;
    p.uid = 'u2';
    p.updated = '2030-01-01T00:00:00';
    p.name = 'Keep me';
    final older = Map<String, dynamic>.from(p.toJson());
    older['updated'] = '2000-01-01T00:00:00';
    older['name'] = 'Stale';
    a.mergeCloud(<String, dynamic>{
      'patients': [older],
    });
    expect(a.patients.firstWhere((x) => x.uid == 'u2').name, 'Keep me');
  });
}
