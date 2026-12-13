import '../core/util.dart';
import '../data/app_state.dart';
import '../data/models.dart';

// A printable document is a list of simple blocks. The same blocks are drawn on
// screen (preview) and into the PDF that goes to the printer.

class Span {
  final String t;
  final bool b, i, ur;
  const Span(this.t, {this.b = false, this.i = false, this.ur = false});
}

abstract class PB {
  const PB();
}

class PLine extends PB {
  final List<Span> spans;
  final bool center, right;
  final double top;
  const PLine(this.spans, {this.center = false, this.right = false, this.top = 0});
}

class PHr extends PB {
  const PHr();
}

class PSec extends PB {
  final String text;
  const PSec(this.text);
}

class PTable extends PB {
  final List<String> head;
  final List<List<String>> rows;
  final List<double> flex;
  final Set<int> rightCols;
  const PTable(this.head, this.rows, this.flex, {this.rightCols = const {}});
}

class PGap extends PB {
  final double h;
  const PGap(this.h);
}

/// A scannable QR code (rendered from [data] on both preview and PDF).
class PQr extends PB {
  final String data;
  final double size;
  const PQr(this.data, {this.size = 56});
}

class PaperDoc {
  final bool thermal;
  final String title;
  final List<PB> blocks;

  /// Paper size chosen in the preview: 'a4', '80' (80 mm roll) or '58' (58 mm roll).
  String paper;
  PaperDoc(this.thermal, this.title, this.blocks, {this.paper = ''});
}

PLine _t(String s, {bool b = false, bool i = false, bool center = false, bool right = false, double top = 0}) => PLine([Span(s, b: b, i: i)], center: center, right: right, top: top);

String _allergyText(Patient p) => p.allergies.isNotEmpty ? p.allergies.join(', ') : (p.allRec ? 'None known' : 'not recorded');

String _n(num v) => fmtNum(v);

// ---------------------------------------------------------------- header

List<PB> clinicHead(String title, String sub) {
  final c = app.clinic;
  final l = <PB>[];
  if (app.printComp['clinic'] != false) l.add(_t(c.name, b: true, center: true));
  if (app.printComp['doctor'] != false) l.add(_t('${c.doctor}, ${c.quals}', center: true));
  final regs = <String>[];
  if (app.printComp['pmdc'] != false) regs.add('PMDC: ${c.pmdc.isEmpty ? '[____]' : c.pmdc}');
  if (app.printComp['phc'] != false) regs.add('PHC: ${c.phc.isEmpty ? '[____]' : c.phc}');
  if (app.printComp['ntn'] != false && c.ntn.isNotEmpty) regs.add('NTN: ${c.ntn}');
  if (regs.isNotEmpty) l.add(_t(regs.join(' · '), center: true));
  if (app.printComp['address'] != false && (c.addr.isNotEmpty || c.phone.isNotEmpty)) l.add(_t('${c.addr}${c.phone.isNotEmpty ? ' · ${c.phone}' : ''}', center: true));
  if (title.isNotEmpty) l.add(_t('$title${sub.isNotEmpty ? ' · $sub' : ''}', b: true, center: true));
  return l;
}

// ---------------------------------------------------------------- prescription

List<PB> _rxLine(RxLine l, int n) {
  final f = app.drugById(l.id);
  final name = f == null ? l.id : '${f.g} (${f.br}) ${f.st}';
  final spoonEn = l.spoon == 'tbsp' ? 'tablespoon' : (l.spoon == 'tsp' ? 'teaspoon' : '');
  final urdu = '${doseUrdu(l.pat)}${l.spoon.isNotEmpty ? ' · ${spoonUrdu(l.spoon)}' : ''}';
  final head = <String>[
    '$n. $name',
    '   ${l.pat} x ${l.days} days, qty ${l.qty}${spoonEn.isNotEmpty ? ' · $spoonEn' : ''}',
  ];
  if (l.by == 'LHV' && !l.cos) head.add('   [LHV entry, awaiting doctor co-sign]');
  final tail = l.ins.isNotEmpty ? '\n   ${l.ins}' : '';
  return [
    PLine([
      Span('${head.join('\n')}\n   '),
      Span(urdu, ur: true),
      Span(tail),
    ], top: 3),
  ];
}

List<PB> _patientTop(Patient p, {String receiptNo = ''}) {
  final v = p.vitals;
  final vit = StringBuffer();
  if (app.printComp['vitals'] != false) {
    if (v['sys'] != null) vit.write('\nBP ${_n(v['sys']!)}/${_n(v['dia'] ?? 0)}');
    if (v['temp'] != null) vit.write(' · Temp ${_n(v['temp']!)}');
    if (v['wt'] != null) vit.write(' · Wt ${_n(v['wt']!)}kg');
  }
  final top = <String>[];
  if (app.printComp['patient'] != false) top.add(p.displayName);
  if (app.printComp['age'] != false) top.add(p.ageText);
  if (app.printComp['sex'] != false) top.add(p.sex.isEmpty ? '-' : p.sex);
  final bottom = <String>[];
  if (app.printComp['mr'] != false) bottom.add(p.mr);
  bottom.add('Token ${p.tok}');
  bottom.add(todayDmy());
  if (receiptNo.isNotEmpty) bottom.add('Receipt $receiptNo');
  final b = <PB>[];
  if (top.isNotEmpty) b.add(_t('${top.join(' · ')}\n${bottom.join(' · ')}'));
  if (app.printComp['allergies'] != false) b.add(_t('Allergies: ${_allergyText(p)}$vit', top: 2));
  if (app.printComp['dx'] != false && (p.dx.isNotEmpty || p.dxCode.isNotEmpty)) b.add(_t('Dx: ${[p.dxCode, p.dx].where((s) => s.isNotEmpty).join(' · ')}'));
  return b;
}

List<PB> _rxEnd(Patient p) => [
      if (p.inv.isNotEmpty) _t('Tests: ${p.inv}'),
      if (p.advice.isNotEmpty) _t('Advice: ${p.advice}'),
      if (p.follow.isNotEmpty) _t('Follow-up: ${p.follow}'),
      if (app.printComp['signature'] != false) PLine([const Span('Signature: '), Span(p.signed ? 'digitally signed' : '__________', i: p.signed)], top: 12),
      if (app.printComp['qr'] != false) PQr('MR:${p.mr}'),
    ];

PaperDoc rxPaper(Patient p, bool thermal) {
  final I = p.rx.where((l) => l.src == 'int').toList();
  final E = p.rx.where((l) => l.src == 'ext').toList();
  var n = 0;
  final b = <PB>[...clinicHead('', ''), const PHr(), ..._patientTop(p), const PHr(), const PSec('From our dispensary')];
  if (I.isEmpty) {
    b.add(_t('-', top: 3));
  } else {
    for (final l in I) {
      b.addAll(_rxLine(l, ++n));
    }
  }
  b.addAll([const PHr(), const PSec('Buy from external pharmacy')]);
  if (E.isEmpty) {
    b.add(_t('-', top: 3));
  } else {
    for (final l in E) {
      b.addAll(_rxLine(l, ++n));
    }
  }
  b.add(const PHr());
  b.addAll(_rxEnd(p));
  return PaperDoc(thermal, 'Prescription', b);
}

// ---------------------------------------------------------------- bills

class BillTotals {
  final double sub, disc, bal;
  final double? tot, paid, adv;
  const BillTotals({required this.sub, this.disc = 0, required this.bal, this.tot, this.paid, this.adv});
}

PaperDoc billPaper(bool thermal, String title, String sub, String who, List<BillItem> items, BillTotals t) {
  final b = <PB>[...clinicHead(title, sub), const PHr(), _t(who), const PHr()];
  if (thermal) {
    for (final i in items) {
      b.add(_t('${i.t}\n  ${i.q} x ${_n(i.r)} = ${_n(i.q * i.r)}', top: 2));
    }
    b.add(const PHr());
    b.add(_t('Subtotal: ${_n(t.sub)}'));
    if (t.disc != 0) b.add(_t('Discount: -${_n(t.disc)}'));
    if (t.adv != null) b.add(_t('Advance paid: ${_n(t.adv!)}'));
    b.add(_t('${t.adv != null ? 'Balance' : 'Total'}: Rs ${_n(t.adv != null ? t.bal : (t.tot ?? 0))}', b: true));
    if (t.paid != null) {
      b.add(_t('Paid: ${_n(t.paid!)}'));
      b.add(_t('Balance due: ${_n(t.bal)}'));
    }
    b.add(const PHr());
    b.add(_t('Get well soon', center: true));
    return PaperDoc(true, title, b);
  }
  b.add(PTable(['Item', 'Qty', 'Rate', 'Amount'], [for (final i in items) [i.t, '${i.q}', _n(i.r), _n(i.q * i.r)]], [5, 1, 1.4, 1.6], rightCols: const {1, 2, 3}));
  b.add(_t('Subtotal: ${pkr(t.sub)}', right: true, top: 10));
  if (t.disc != 0) b.add(_t('Discount: -${pkr(t.disc)}', right: true));
  if (t.adv != null) b.add(_t('Advance paid: ${pkr(t.adv!)}', right: true));
  b.add(_t('${t.adv != null ? 'Balance' : 'Total'}: ${pkr(t.adv != null ? t.bal : (t.tot ?? 0))}', b: true, right: true));
  if (t.paid != null) {
    b.add(_t('Paid: ${pkr(t.paid!)}', right: true));
    b.add(_t('Balance due: ${pkr(t.bal)}', right: true));
  }
  if (app.printComp['signature'] != false) b.add(_t('Signature: __________', top: 26));
  return PaperDoc(false, title, b);
}

PaperDoc visitBillPaper(Patient p, bool thermal) {
  if (!p.bill.closed) app.syncBill(p);
  final t = app.totals(p);
  final bl = p.bill;
  return billPaper(thermal, 'Receipt ${bl.no.isEmpty ? '(draft)' : bl.no}', todayDmy(), '${p.displayName} · ${p.mr}', bl.items, BillTotals(sub: t.sub, disc: bl.disc, tot: t.tot, paid: t.paid, bal: t.bal));
}

/// Prescription and bill together on one slip with a single list and one total.
PaperDoc slipPaper(Patient p, bool thermal) {
  if (!p.bill.closed) app.syncBill(p);
  final bl = p.bill;
  final t = app.totals(p);
  final E = p.rx.where((l) => l.src == 'ext').toList();
  final rows = <List<String>>[]; // title, sub, qty, rate
  for (final l in p.rx.where((l) => l.src == 'int')) {
    final f = app.drugById(l.id);
    if (f == null) continue;
    rows.add(['${f.g} (${f.br}) ${f.st}', '${l.pat} x ${l.days} days${l.ins.isNotEmpty ? ' · ${l.ins}' : ''}\n${doseUrdu(l.pat)}${l.spoon.isNotEmpty ? ' · ${spoonUrdu(l.spoon)}' : ''}${l.by == 'LHV' && !l.cos ? ' [LHV entry, awaiting co-sign]' : ''}', '${l.qty}', '']);
  }
  for (final i in bl.items.where((i) => i.k != 'rx')) {
    rows.add([i.t, '', '${i.q}', _n(i.r)]);
  }
  final b = <PB>[...clinicHead('', ''), const PHr(), ..._patientTop(p, receiptNo: bl.no), const PHr()];
  if (p.rx.any((l) => l.src == 'int')) b.add(_t('Dispensary medicines are included in the consultation fee.', i: true));
  final ext = <PB>[];
  if (E.isNotEmpty) {
    ext.addAll([const PHr(), const PSec('Buy from external pharmacy')]);
    for (final l in E) {
      final f = app.drugById(l.id);
      ext.add(_t('${f?.g ?? l.id} (${f?.br ?? ''}) ${f?.st ?? ''}\n   ${l.pat} x ${l.days} days, qty ${l.qty}${l.ins.isNotEmpty ? ' · ${l.ins}' : ''}\n   ${doseUrdu(l.pat)}${l.spoon.isNotEmpty ? ' · ${spoonUrdu(l.spoon)}' : ''}', top: 3));
    }
  }
  if (thermal) {
    b.add(const PSec('From our dispensary and clinic'));
    if (rows.isEmpty) b.add(_t('-', top: 3));
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final q = int.tryParse(r[2]) ?? 0;
      final rate = double.tryParse(r[3]) ?? 0;
      b.add(_t('${i + 1}. ${r[0]}${r[1].isNotEmpty ? '\n   ${r[1]}' : ''}\n   ${r[2]} x ${r[3]} = ${_n(q * rate)}', top: 3));
    }
    b.addAll(ext);
    b.add(const PHr());
    b.add(_t('Subtotal: ${_n(t.sub)}'));
    if (bl.disc != 0) b.add(_t('Discount: -${_n(bl.disc)}${bl.reason.isNotEmpty ? ' (${bl.reason})' : ''}'));
    b.add(_t('Total: Rs ${_n(t.tot)}', b: true));
    b.add(_t('Paid: ${_n(t.paid)}'));
    b.add(_t('Balance due: ${_n(t.bal)}'));
    b.add(const PHr());
    b.addAll(_rxEnd(p));
    return PaperDoc(true, 'Prescription and bill', b);
  }
  b.add(PTable(
    ['#', 'Item', 'Qty', 'Rate', 'Amount'],
    [
      for (var i = 0; i < rows.length; i++)
        [
          '${i + 1}',
          rows[i][1].isEmpty ? rows[i][0] : '${rows[i][0]}\n${rows[i][1]}',
          rows[i][2],
          rows[i][3],
          _n((int.tryParse(rows[i][2]) ?? 0) * (double.tryParse(rows[i][3]) ?? 0)),
        ]
    ],
    [.6, 5, 1, 1.3, 1.6],
    rightCols: const {2, 3, 4},
  ));
  b.add(_t('Subtotal: ${pkr(t.sub)}', right: true, top: 10));
  if (bl.disc != 0) b.add(_t('Discount: -${pkr(bl.disc)}${bl.reason.isNotEmpty ? ' (${bl.reason})' : ''}', right: true));
  b.add(_t('Total: ${pkr(t.tot)}', b: true, right: true));
  b.add(_t('Paid: ${pkr(t.paid)}', right: true));
  b.add(_t('Balance due: ${pkr(t.bal)}', right: true));
  b.addAll(ext);
  b.add(const PHr());
  b.addAll(_rxEnd(p));
  return PaperDoc(false, 'Prescription and bill', b);
}

// ---------------------------------------------------------------- ward

PaperDoc wardBillPaper(Admission a, bool thermal) {
  final p = app.patientById(a.pid);
  final w = app.wBill(a);
  return billPaper(thermal, 'Ward bill', '${a.date}${a.end.isNotEmpty ? ' to ${a.end}' : ' (running)'}', '${p?.displayName ?? ''} · ${p?.mr ?? ''} · Bed ${a.bed + 1}', w.items, BillTotals(sub: w.sub, adv: w.adv, bal: w.bal));
}

PaperDoc dischargePaper(Admission a, bool thermal) {
  final p = app.patientById(a.pid);
  final given = a.orders.where((o) => o.given.isNotEmpty).map((o) => '${app.drugById(o.did)?.g ?? o.did} x${o.given.length}').join(', ');
  final b = <PB>[
    ...clinicHead('Discharge summary', '${a.date}${a.end.isNotEmpty ? ' to ${a.end}' : ''}'),
    const PHr(),
    _t(p == null ? '' : '${p.displayName} · ${p.ageText} · ${p.sex.isEmpty ? '-' : p.sex} · ${p.mr}'),
    _t('Allergies: ${p == null ? '-' : _allergyText(p)}'),
    const PHr(),
    PLine([const Span('Diagnosis: ', b: true), Span(a.dx.isEmpty ? 'not recorded' : a.dx)]),
    PLine([const Span('Course: ', b: true), Span(a.course.isEmpty ? '-' : a.course)]),
    PLine([const Span('Medicines given: ', b: true), Span(given.isEmpty ? '-' : given)]),
    PLine([const Span('Condition at discharge: ', b: true), Span(a.cond.isEmpty ? '-' : a.cond)]),
    PLine([const Span('Advice: ', b: true), Span(a.advice.isEmpty ? '-' : a.advice)]),
    PLine([const Span('Follow-up: ', b: true), Span(a.fu.isEmpty ? '-' : a.fu)]),
    if (app.printComp['signature'] != false) _t('Signature: __________', top: 14),
  ];
  return PaperDoc(thermal, 'Discharge summary', b);
}

// ---------------------------------------------------------------- letters

class LetterData {
  String type; // cert | fit | ref
  String dx, from, days, to, note;
  LetterData({required this.type, this.dx = '', this.from = '', this.days = '', this.to = '', this.note = ''});
}

String letterTitle(String type) => type == 'cert' ? 'Medical certificate' : type == 'fit' ? 'Fitness certificate' : 'Referral letter';

PaperDoc letterPaper(Patient p, LetterData d, bool thermal) {
  final dt = todayDmy();
  List<PB> body;
  if (d.type == 'cert') {
    body = [
      PLine([
        const Span('This is to certify that '),
        Span(p.displayName, b: true),
        Span(', ${p.ageText}, was examined by me on $dt and is suffering from ${d.dx.isEmpty ? 'an illness' : d.dx}. Advised rest for '),
        Span('${d.days.isEmpty ? '__' : d.days} day(s)', b: true),
        Span(' from ${d.from.isEmpty ? dt : d.from}.'),
      ], top: 10),
    ];
  } else if (d.type == 'fit') {
    body = [
      PLine([
        const Span('This is to certify that '),
        Span(p.displayName, b: true),
        Span(', ${p.ageText}, was examined by me on $dt and found medically fit${d.dx.isNotEmpty ? ' for ${d.dx}' : ''}.'),
      ], top: 10),
    ];
  } else {
    body = [
      PLine([const Span('To: '), Span(d.to.isEmpty ? 'The Consultant' : d.to, b: true)], top: 10),
      PLine([
        const Span('\nKindly see and advise '),
        Span(p.displayName, b: true),
        Span(', ${p.ageText}, ${p.sex}. Reason for referral: ${d.dx.isEmpty ? '-' : d.dx}.\nSummary: ${d.note.isEmpty ? '-' : d.note}\nAllergies: ${_allergyText(p)}.'),
      ]),
    ];
  }
  return PaperDoc(thermal, letterTitle(d.type), [
    ...clinicHead('', ''),
    const PHr(),
    _t(letterTitle(d.type), b: true, center: true),
    _t('Date: $dt · ${p.mr}', top: 8),
    ...body,
    if (app.printComp['letterDx'] == true && (p.dx.isNotEmpty || p.dxCode.isNotEmpty)) ...[
      const PHr(),
      _t('Diagnosis: ${[p.dxCode, p.dx].where((s) => s.isNotEmpty).join(' · ')}', b: true),
    ],
    if (app.printComp['letterRx'] == true && p.rx.isNotEmpty) ...[
      const PHr(),
      const PSec('Prescription'),
      for (var i = 0; i < p.rx.length; i++) ..._rxLine(p.rx[i], i + 1),
    ],
    if (app.printComp['signature'] != false) _t('Signature: __________', top: 22),
  ]);
}

// ---------------------------------------------------------------- day summary

PaperDoc dayPaper(bool thermal) {
  final m = app.collectionsToday();
  final tot = m.values.fold<double>(0, (a, b) => a + b);
  final ex = app.expensesToday.fold<double>(0, (a, b) => a + b.a);
  final cash = app.cashExpected;
  final dc = app.dayClosed;
  final closed = dc != null && dc.d == today();
  return PaperDoc(thermal, 'Day summary', [
    ...clinicHead('Day summary', todayDmy()),
    const PHr(),
    for (final e in m.entries) _t('${e.key}: ${_n(e.value)}'),
    _t('Total collected: ${_n(tot)}', b: true),
    _t('Expenses: ${_n(ex)}'),
    _t('Cash expected: ${_n(cash)}'),
    if (closed) _t('Cash counted: ${_n(dc!.counted)}'),
    if (closed) _t('Difference: ${_n(dc!.counted - dc.cash)}'),
  ]);
}
