import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/app_state.dart';
import 'package:gp_clinic_emr/data/crypto.dart';
import 'package:gp_clinic_emr/data/models.dart';

void main() {
  test('mergeCloud unions appointments, drugs and batches', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final beforeAppts = a.appts.length;
    final beforeDrugs = a.drugs.length;
    final beforeBatches = a.batches.length;
    a.mergeCloud(<String, dynamic>{
      'appts': [Appt(id: 99, date: '2026-12-20', time: '10:00', name: 'Walk-in', phone: '03001234567').toJson()],
      'drugs': [Drug(id: 'd900', g: 'TestDrug', br: 'TestBrand', st: '500mg', price: 10, src: 'int').toJson()],
      'batches': [Batch(id: 99, did: 'd900', no: 'B1', exp: '2027-01-01', qty: 10, cost: 5).toJson()],
    });
    expect(a.appts.length, beforeAppts + 1);
    expect(a.drugs.length, beforeDrugs + 1);
    expect(a.batches.length, beforeBatches + 1);
    expect(a.drugs.last.id, 'd900');
  });

  test('merging the same snapshot twice does not duplicate records', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final incoming = <String, dynamic>{
      'appts': [Appt(id: 99, date: '2026-12-20', time: '10:00', name: 'Walk-in', phone: '03001234567').toJson()],
      'drugs': [Drug(id: 'd900', g: 'TestDrug', br: 'TestBrand', st: '500mg', price: 10, src: 'int').toJson()],
    };
    a.mergeCloud(incoming);
    final appts = a.appts.length;
    final drugs = a.drugs.length;
    a.mergeCloud(incoming);
    expect(a.appts.length, appts);
    expect(a.drugs.length, drugs);
  });

  test('mergeCloud renumbers a colliding patient id and MR', () {
    final a = AppState();
    a.startFresh();
    app = a;
    a.patients.add(Patient(id: 1, uid: 'u-local', updated: '2026-12-15T00:00:00', mr: 'MR-1001', tok: 1, name: 'Local', bill: Bill.initial(0)));
    final cloud = Patient(id: 1, uid: 'u-cloud', updated: '2026-12-15T00:00:00', mr: 'MR-1001', tok: 1, name: 'Cloud', bill: Bill.initial(0));
    a.mergeCloud(<String, dynamic>{
      'patients': [cloud.toJson()],
    });
    expect(a.patients.length, 2);
    final c = a.patients.firstWhere((p) => p.uid == 'u-cloud');
    expect(c.id, isNot(1));
    expect(a.patients.where((p) => p.mr == 'MR-1001').length, 1);
    expect(a.patients.where((p) => p.name == 'Cloud').length, 1);
  });

  test('preferCloud takes the cloud version of a conflicting record', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final key = a.appts.first;
    final before = key.st;
    final cloud = key.toJson();
    cloud['st'] = 'Cancelled';
    a.mergeCloud(<String, dynamic>{
      'appts': [cloud],
    }, preferCloud: true);
    expect(a.appts.firstWhere((x) => x.date == key.date && x.time == key.time).st, 'Cancelled');
    expect(before, isNot('Cancelled'));
  });

  test('two devices with the same shared secret can decrypt each other', () async {
    final c1 = CryptoService()..setSharedSecret('same-secret');
    final c2 = CryptoService()..setSharedSecret('same-secret');
    final enc = await c1.encryptString('hello clinic');
    expect(await c2.decryptString(enc), 'hello clinic');
    final wrong = CryptoService()..setSharedSecret('other-secret');
    await expectLater(() async => wrong.decryptString(enc), throwsA(anything));
  });

  test('a patient saved on one device appears on the other via encrypted sync', () async {
    final a = AppState();
    a.startFresh();
    app = a;
    a.patients.add(Patient(id: 1, uid: 'u1', updated: '2026-12-15T00:00:00', mr: 'MR-1001', tok: 1, name: 'Ayesha', bill: Bill.initial(0)));
    final c1 = CryptoService()..setSharedSecret('sync-secret');
    final c2 = CryptoService()..setSharedSecret('sync-secret');
    final blob = await c1.encryptString(jsonEncode(a.toJson()));
    final plain = await c2.decryptString(blob);
    final b = AppState();
    b.startFresh();
    app = b;
    b.mergeCloud(jsonDecode(plain) as Map<String, dynamic>);
    expect(b.patients.any((p) => p.name == 'Ayesha'), isTrue);
  });

  test('an older cloud snapshot does not restore a wiped clinic', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final old = a.toJson();
    final drugs = a.drugs.length;
    expect(drugs, greaterThan(0));
    a.patients = [];
    a.appts = [];
    a.drugs = [];
    a.batches = [];
    a.nextMR = 1001;
    a.wipedAt = '2026-12-16T10:00:00.000Z';
    a.savedAt = '2026-12-16T10:00:01.000Z';
    a.mergeCloud(old, snapshotAt: '2026-12-16T09:00:00.000Z');
    expect(a.patients, isEmpty);
    expect(a.drugs, isEmpty);
    expect(a.appts, isEmpty);
    expect(a.nextMR, 1001);
  });

  test('a newer cloud wipe clears this device', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    expect(a.patients, isNotEmpty);
    a.mergeCloud(<String, dynamic>{
      'wipedAt': '2026-12-16T12:00:00.000Z',
      'savedAt': '2026-12-16T12:00:01.000Z',
      'patients': <dynamic>[],
      'drugs': <dynamic>[],
      'appts': <dynamic>[],
    }, snapshotAt: '2026-12-16T12:00:01.000Z');
    expect(a.patients, isEmpty);
    expect(a.drugs, isEmpty);
    expect(a.wipedAt, '2026-12-16T12:00:00.000Z');
    expect(a.nextMR, 1001);
  });

  test('a patient created after the wipe is kept and MR numbers stay unique', () {
    final a = AppState();
    a.startFresh();
    app = a;
    a.wipedAt = '2026-12-16T10:00:00.000Z';
    a.nextMR = 1001;
    final old = Patient(id: 1, uid: 'old', updated: '2026-12-15T08:00:00.000Z', mr: 'MR-1001', tok: 1, name: 'Old', bill: Bill.initial(0));
    final born = Patient(id: 2, uid: 'new', updated: '2026-12-16T11:00:00.000Z', mr: 'MR-1001', tok: 1, name: 'New', bill: Bill.initial(0));
    a.mergeCloud(<String, dynamic>{
      'wipedAt': '2026-12-16T10:00:00.000Z',
      'savedAt': '2026-12-16T11:00:00.000Z',
      'patients': [old.toJson(), born.toJson()],
    });
    expect(a.patients.map((p) => p.uid).toList(), ['new']);
    expect(a.patients.single.mr, 'MR-1001');
    expect(a.nextMR, 1002);
  });

  test('adopting a wipe drops local extras and keeps the wiped clinic', () {
    final a = AppState();
    a.startFresh();
    app = a;
    a.patients.add(Patient(id: 8, uid: 'extra', updated: '2026-12-16T15:00:00.000Z', mr: 'MR-1009', tok: 1, name: 'Extra', bill: Bill.initial(0)));
    a.patients.add(Patient(id: 9, uid: 'old-fu', updated: '2026-12-01T08:00:00.000Z', mr: 'MR-1040', tok: 1, name: 'Ayesha', follow: '2026-12-10', bill: Bill.initial(0)));
    final kept = [
      Patient(id: 1, uid: 'win1', updated: '2026-12-16T16:00:00.000Z', mr: 'MR-1001', tok: 1, name: 'Mujahid', bill: Bill.initial(0)),
      Patient(id: 2, uid: 'win2', updated: '2026-12-16T16:05:00.000Z', mr: 'MR-1002', tok: 2, name: 'Mansoor', bill: Bill.initial(0)),
    ];
    a.mergeCloud(<String, dynamic>{
      'wipedAt': '2026-12-16T12:00:00.000Z',
      'savedAt': '2026-12-16T16:05:00.000Z',
      'patients': kept.map((p) => p.toJson()).toList(),
    });
    expect(a.patients.map((p) => p.name).toList(), ['Mujahid', 'Mansoor']);
    expect(a.patients.map((p) => p.mr).toList(), ['MR-1001', 'MR-1002']);
  });

  test('duplicate MR numbers are renumbered', () {
    final a = AppState();
    a.startFresh();
    app = a;
    a.patients.add(Patient(id: 1, uid: 'a', updated: '2026-12-16T11:00:00.000Z', mr: 'MR-1001', tok: 1, name: 'A', bill: Bill.initial(0)));
    a.patients.add(Patient(id: 2, uid: 'b', updated: '2026-12-16T11:00:00.000Z', mr: 'MR-1001', tok: 2, name: 'B', bill: Bill.initial(0)));
    a.nextMR = 1001;
    a.mergeCloud(<String, dynamic>{'patients': <dynamic>[]});
    final mrs = a.patients.map((p) => p.mr).toSet();
    expect(mrs.length, 2);
    expect(a.nextMR, greaterThan(1001));
  });
}
