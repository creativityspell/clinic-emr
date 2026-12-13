// Builds a text message (prescription / reminder) from a patient's current
// visit, honouring the toggles in [app.smsComp]. Used by the SMS composer.
import '../core/util.dart';
import 'app_state.dart';
import 'models.dart';

String buildSmsText(Patient p) {
  final c = app.clinic;
  final f = app.smsComp;
  final out = <String>[];
  if (f['greeting'] != false) out.add('Dear ${p.displayName},');
  final head = <String>[];
  if (f['clinic'] != false && c.name.isNotEmpty) head.add(c.name);
  if (f['doctor'] != false && c.doctor.isNotEmpty) head.add(c.doctor);
  if (f['pmdc'] == true && c.pmdc.isNotEmpty) head.add('PMDC ${c.pmdc}');
  if (f['phc'] == true && c.phc.isNotEmpty) head.add('PHC ${c.phc}');
  if (head.isNotEmpty) out.add(head.join(' · '));
  if (f['patient'] != false) out.add('${p.displayName} · ${p.mr}');
  if (f['dx'] != false && (p.dx.isNotEmpty || p.dxCode.isNotEmpty)) {
    out.add('Dx: ${[p.dxCode, p.dx].where((s) => s.isNotEmpty).join('; ')}');
  }
  if (f['rx'] != false && p.rx.isNotEmpty) {
    out.add('Rx:');
    for (var i = 0; i < p.rx.length; i++) {
      final l = p.rx[i];
      final idx = app.drugs.indexWhere((x) => x.id == l.id);
      if (idx < 0) continue;
      final d = app.drugs[idx];
      final parts = <String>['${i + 1}. ${d.g}'];
      if (d.st.isNotEmpty) parts.add(d.st);
      if (d.br.isNotEmpty) parts.add('(${d.br})');
      parts.add(l.pat);
      if (f['dose'] != false && l.ins.isNotEmpty) parts.add(l.ins);
      parts.add('x${l.days}d');
      out.add(parts.join(' '));
    }
  }
  if (f['follow'] != false && p.follow.isNotEmpty) out.add('Follow-up: ${p.follow}');
  if (f['fee'] == true) {
    final amount = app.totals(p).sub;
    if (amount > 0) out.add('Fee: Rs ${pkr(amount)}');
  }
  if (f['contact'] != false && c.phone.isNotEmpty) out.add(c.phone);
  return out.join('\n');
}
