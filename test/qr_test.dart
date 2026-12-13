import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/app_state.dart';
import 'package:gp_clinic_emr/print/paper.dart';

void main() {
  test('prescription includes a QR block by default', () {
    final a = AppState();
    a.loadDemo();
    app = a;
    final doc = rxPaper(a.patients.first, false);
    expect(doc.blocks.any((b) => b is PQr), isTrue);
  });

  test('QR block is omitted when the component is off', () {
    final a = AppState();
    a.loadDemo();
    a.printComp['qr'] = false;
    app = a;
    final doc = rxPaper(a.patients.first, false);
    expect(doc.blocks.any((b) => b is PQr), isFalse);
  });
}
