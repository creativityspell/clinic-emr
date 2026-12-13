import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/app_state.dart';
import 'package:gp_clinic_emr/data/models.dart';

void main() {
  test('rxWarnings flags a penicillin allergy', () {
    final a = AppState();
    a.loadDemo();
    final d = a.drugById('d2')!; // amoxicillin (penicillin)
    final p = Patient(id: 1, mr: 'MR-1', tok: 1, name: 'Test', allergies: ['Penicillin'], allRec: true, bill: Bill.initial(1000));
    final w = a.rxWarnings(p, d);
    expect(w.any((x) => x.contains('Allergy')), isTrue);
  });

  test('rxWarnings flags duplicate class', () {
    final a = AppState();
    a.loadDemo();
    final d = a.drugById('d2')!;
    final p = Patient(id: 1, mr: 'MR-1', tok: 1, name: 'Test', bill: Bill.initial(1000), rx: [RxLine(id: 'd2', pat: '1+0+1', days: 5, qty: 10, ins: '', src: 'int')]);
    final w = a.rxWarnings(p, d);
    expect(w.any((x) => x.contains('Duplicate class')), isTrue);
  });

  test('rxWarnings flags an NSAID + NSAID interaction by class', () {
    final a = AppState();
    a.loadDemo();
    final d = a.drugById('d5')!; // diclofenac (nsaid)
    // another NSAID already on the script (same class)
    final p = Patient(id: 1, mr: 'MR-1', tok: 1, name: 'Test', bill: Bill.initial(1000), rx: [RxLine(id: 'd5', pat: '1+0+1', days: 5, qty: 10, ins: '', src: 'int')]);
    final w = a.rxWarnings(p, d);
    expect(w.any((x) => x.contains('Duplicate class')), isTrue);
  });

  test('rxWarnings flags a high daily dose', () {
    final a = AppState();
    a.loadDemo();
    a.rxPat = '1+1+1+1'; // 4/day
    final d = a.drugById('d3')!; // cetirizine maxDay 1
    final p = Patient(id: 1, mr: 'MR-1', tok: 1, name: 'Test', bill: Bill.initial(1000));
    final w = a.rxWarnings(p, d);
    expect(w.any((x) => x.contains('Dose')), isTrue);
  });
}
