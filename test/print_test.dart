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

  test('each print location keeps its own components and paper size', () {
    final a = AppState();
    a.loadDemo();
    a.seedPrintLocations();
    a.applyPrintLocation('rx');
    a.printComp['pmdc'] = false;
    a.rememberPrintLocation('rx');
    a.pdef['letter'] = 'a4';
    a.applyPrintLocation('letter');
    expect(a.printComp['pmdc'], isTrue);
    expect(a.paperFor('rx'), 'thermal');
    expect(a.paperFor('letter'), 'a4');
    a.beginPrint('rx');
    expect(a.printOn('pmdc'), isFalse);
    a.endPrint();
    a.beginPrint('letter');
    expect(a.printOn('pmdc'), isTrue);
    a.endPrint();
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
