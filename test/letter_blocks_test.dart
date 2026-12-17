import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/app_state.dart';
import 'package:gp_clinic_emr/data/models.dart';
import 'package:gp_clinic_emr/print/paper.dart';

void main() {
  test('letter includes diagnosis when letterDx is on', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final p = a.patients.first;
    p.dxs.add(Diagnosis(code: 'J30', text: 'Allergic rhinitis'));
    a.printComp['letterDx'] = true;
    final doc = letterPaper(p, LetterData(type: 'cert'), false);
    final hasDx = doc.blocks.any((b) => b is PLine && b.spans.any((s) => s.t.contains('Diagnosis')));
    expect(hasDx, isTrue);
  });

  test('letter omits diagnosis by default', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final p = a.patients.first;
    p.dxs.add(Diagnosis(code: 'J30', text: 'Allergic rhinitis'));
    final doc = letterPaper(p, LetterData(type: 'cert'), false);
    final hasDx = doc.blocks.any((b) => b is PLine && b.spans.any((s) => s.t.contains('Diagnosis')));
    expect(hasDx, isFalse);
  });

  test('letter includes prescription when letterRx is on', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final p = a.patients.first;
    p.rx.add(RxLine(id: 'd1', pat: '1+0+1', days: 5, qty: 10, ins: 'After meals', src: 'int'));
    a.printComp['letterRx'] = true;
    final doc = letterPaper(p, LetterData(type: 'cert'), false);
    final hasRx = doc.blocks.any((b) => b is PSec && b.text == 'Prescription');
    expect(hasRx, isTrue);
  });

  test('prescription prints the instruction in Urdu after the dose', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final p = a.patients.first;
    p.rx.add(RxLine(id: 'd1', pat: '1+0+1', days: 5, qty: 10, ins: 'After meals', spoon: 'tsp', src: 'int'));
    final text = rxPaper(p, true).blocks.whereType<PLine>().expand((b) => b.spans).map((s) => s.t).join('\n');
    expect(text, contains('ایک صبح، ایک شام، ایک چائے کا چمچ، کھانے کے بعد'));
    expect(text.contains('After meals'), isFalse);
  });
}
