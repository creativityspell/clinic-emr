import 'package:flutter_test/flutter_test.dart';

import 'package:gp_clinic_emr/data/app_state.dart';

void main() {
  test('print presets save and apply', () {
    final a = AppState();
    a.loadDemo();
    a.printComp['pmdc'] = false;
    a.printComp['doctor'] = false;
    a.savePrintPreset('Minimal');
    a.resetPrintComp();
    expect(a.printComp['pmdc'], true);
    expect(a.printComp['doctor'], true);
    a.applyPrintPreset('Minimal');
    expect(a.printComp['pmdc'], false);
    expect(a.printComp['doctor'], false);
    expect(a.printComp['clinic'], true);
  });

  test('deletePrintPreset removes a preset', () {
    final a = AppState();
    a.loadDemo();
    a.savePrintPreset('X');
    expect(a.printPresets.containsKey('X'), isTrue);
    a.deletePrintPreset('X');
    expect(a.printPresets.containsKey('X'), isFalse);
  });
}
