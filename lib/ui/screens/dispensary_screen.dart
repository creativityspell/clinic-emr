import 'package:flutter/material.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/constants.dart';
import '../../data/models.dart';
import '../widgets.dart';

class DispensaryScreen extends StatefulWidget {
  const DispensaryScreen({super.key});
  @override
  State<DispensaryScreen> createState() => _DispensaryScreenState();
}

class _DispensaryScreenState extends State<DispensaryScreen> with FormCtls<DispensaryScreen> {
  String rDrug = '', rExp = '';
  bool kInv = false, kReg = false, kAlert = false, kDtl = false;
  bool cExternal = false;
  String dirSort = 'name'; // name | priceA | priceD | stock
  String dirFilter = 'all'; // all | int | ext | low | pending
  bool dirGroup = false; // group brands under their generic name

  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const tabs = [['dir', 'Clinic drugs'], ['stock', 'Stock and batches'], ['alerts', 'Alerts'], ['pur', 'Purchases'], ['add', 'Add medicine']];
    final nq = app.batches.where((b) => b.st != 'ok').length;
    Widget body;
    switch (app.dtab) {
      case 'stock':
        body = _stock();
        break;
      case 'alerts':
        body = _alerts();
        break;
      case 'pur':
        body = _purchases();
        break;
      case 'add':
        body = _add();
        break;
      default:
        body = _dir();
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead('Dispensary', info: 'disp'),
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: 'Medicine list, stock and batch checks. ${app.isDoc ? 'You are signed in as the doctor: you can approve medicines and set running status.' : 'Medicines you add wait for the doctor to approve.'}', style: ts(color: C.mute)),
          if (nq > 0) TextSpan(text: ' $nq batch(es) quarantined.', style: ts(w: w65, color: C.red)),
        ])),
      ),
      Align(alignment: Alignment.centerLeft, child: Seg(items: tabs, value: app.dtab, onChanged: (k) {
        app.dtab = k;
        app.dq = '';
        app.touch();
      })),
      const VGap(16),
      body,
    ]);
  }

  // ---- clinic drug list
  Widget _dir() {
    final q = app.dq.toLowerCase();
    final doc = app.isDoc;
    var list = app.drugs.where((f) {
      if (q.isNotEmpty && !('${f.g}${f.br}${f.st}').toLowerCase().contains(q)) return false;
      switch (dirFilter) {
        case 'int':
          if (f.src != 'int') return false;
          break;
        case 'ext':
          if (f.src != 'ext') return false;
          break;
        case 'low':
          if (f.src != 'int' || f.stock >= 30) return false;
          break;
        case 'pending':
          if (!f.pend) return false;
          break;
      }
      return true;
    }).toList();
    list.sort((a, b) {
      switch (dirSort) {
        case 'priceA':
          return a.price.compareTo(b.price);
        case 'priceD':
          return b.price.compareTo(a.price);
        case 'stock':
          return a.stock.compareTo(b.stock);
        default:
          return a.g.toLowerCase().compareTo(b.g.toLowerCase());
      }
    });

    Widget statusCell(Drug f) => f.pend
        ? (doc ? Btn('Approve', sm: true, pri: true, onTap: () => app.drugApprove(f)) : Row(mainAxisSize: MainAxisSize.min, children: [const St('Waiting for doctor', kind: 'Waiting'), const HGap(6), const InfoIcon('pending')]))
        : Seg(items: const [['on', 'Running'], ['off', 'Not running']], value: f.run ? 'on' : 'off', disabled: doc ? const {} : const {'on', 'off'}, onChanged: (v) => app.drugRun(f, v == 'on'));

    Widget priceCell(Drug f) => doc ? SizedBox(width: 90, child: BNum(key: ValueKey('pr-${f.id}'), value: f.price, dense: true, onChanged: (v) => app.setDrugPrice(f, v ?? 0))) : Text(pkr(f.price));

    Widget stockCell(Drug f) => f.src == 'int' ? (f.stock < 30 ? St('${f.stock} low', kind: 'Waiting') : Text('${f.stock}')) : const Text('-');

    final controls = Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      const H('Clinic drug list', info: 'drugdir'),
      SizedBox(width: 200, child: BField(value: app.dq, hint: 'Search medicine', dense: true, onChanged: (v) {
        app.dq = v;
        app.touch();
      })),
      SizedBox(width: 130, child: Drop(dense: true, value: dirSort, items: const ['name', 'priceA', 'priceD', 'stock'], labels: const ['Name', 'Price ↑', 'Price ↓', 'Stock'], onChanged: (v) => setState(() => dirSort = v))),
      SizedBox(width: 130, child: Drop(dense: true, value: dirFilter, items: const ['all', 'int', 'ext', 'low', 'pending'], labels: const ['All', 'Dispensary', 'External', 'Low stock', 'Pending'], onChanged: (v) => setState(() => dirFilter = v))),
      Seg(items: const [['flat', 'Flat'], ['group', 'Group by generic']], value: dirGroup ? 'group' : 'flat', onChanged: (v) => setState(() => dirGroup = v == 'group')),
    ]);

    if (dirGroup) {
      // Group brands under their generic name, with per-brand stock and a total.
      final grouped = <String, List<Drug>>{};
      for (final f in list) {
        grouped.putIfAbsent(f.g, () => []).add(f);
      }
      final keys = grouped.keys.toList()..sort();
      return AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          controls,
          const VGap(10),
          if (list.isEmpty)
            const Hint('No medicines match.')
          else
            for (final g in keys)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Expanded(child: Text(g, style: ts(size: 15, w: w65))),
                    if (grouped[g]!.where((f) => f.src == 'int').fold(0, (a, f) => a + f.stock) > 0)
                      Pill('${grouped[g]!.where((f) => f.src == 'int').fold(0, (a, f) => a + f.stock)} in stock', bg: C.accl, fg: C.acc),
                  ]),
                ),
                AppTable(
                  dense: true,
                  minWidth: 560,
                  cols: const [TCol('Brand', flex: 2.4), TCol('Strength', flex: 1.4), TCol('Source', flex: 1.2), TCol('Price', flex: 1.2), TCol('Stock', flex: 1), TCol('Status', flex: 2.6)],
                  rows: [
                    for (final f in grouped[g]!)
                      TRow([
                        Text(f.br, style: ts(w: w6)),
                        Text(f.st, style: ts(size: 12, color: C.faint)),
                        SrcTag(f.src),
                        priceCell(f),
                        stockCell(f),
                        statusCell(f),
                      ]),
                  ],
                ),
                const VGap(4),
              ]),
        ]),
      );
    }

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        controls,
        AppTable(
          minWidth: 640,
          cols: const [TCol('Medicine', flex: 3), TCol('Source', flex: 1.2), TCol('Price', flex: 1.2), TCol('Stock', flex: 1), TCol('Status', flex: 2.6)],
          rows: [
            for (final f in list)
              TRow([
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text.rich(TextSpan(children: [TextSpan(text: f.g, style: ts(w: w65)), TextSpan(text: ' ${f.st}')])),
                  Text('${f.br}${f.reg.isNotEmpty ? ' · reg. ${f.reg}' : ''}', style: ts(size: 12, color: C.faint)),
                ]),
                SrcTag(f.src),
                priceCell(f),
                stockCell(f),
                statusCell(f),
              ]),
          ],
        ),
        if (!doc) ...[const VGap(8), const Hint('Only the doctor can change prices or mark a medicine running or not running.')],
      ]),
    );
  }

  // ---- stock and batches
  Widget _stock() {
    final ints = app.drugs.where((f) => f.src == 'int' && !f.pend).toList();
    if (ints.isNotEmpty && !ints.any((f) => f.id == rDrug)) rDrug = ints.first.id;
    Widget lf(String l, Widget f) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Lbl(l, info: 'batch'), f]);
    final form = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Receive stock', info: 'batch'),
        const Lbl('Medicine', info: 'batch', top: 0),
        Drop(value: rDrug, items: [for (final f in ints) f.id], labels: [for (final f in ints) '${f.g} ${f.st}'], onChanged: (v) => setState(() => rDrug = v)),
        Cols.even([lf('Batch no.', Field(ctl('rno'))), lf('Expiry', MonthField(value: rExp, onChanged: (v) => setState(() => rExp = v)))], gap: 10, breakpoint: 0),
        Cols.even([lf('Quantity', Field(ctl('rq'), keyboard: TextInputType.number, formatters: kIntFmt)), lf('Cost each', Field(ctl('rc'), keyboard: kNumKb, formatters: kNumFmt))], gap: 10, breakpoint: 0),
        const Lbl('Checks done', info: 'batch', top: 16),
        CheckRow(value: kInv, label: 'Invoice from a licensed supplier', onChanged: (v) => setState(() => kInv = v)),
        CheckRow(value: kReg, label: 'Product is DRAP-registered', onChanged: (v) => setState(() => kReg = v)),
        CheckRow(value: kAlert, label: 'Batch compared with current alerts', onChanged: (v) => setState(() => kAlert = v)),
        CheckRow(value: kDtl, label: 'DTL or inspector report recorded', onChanged: (v) => setState(() => kDtl = v)),
        const Lbl('Report no. (if any)', info: 'batch'),
        Field(ctl('rref')),
        const VGap(14),
        Btn('Add to stock', pri: true, full: true, onTap: () {
          final ok = app.stockIn(drugId: rDrug, qty: int.tryParse(val('rq')) ?? 0, no: val('rno'), exp: rExp, cost: parseDouble(val('rc')) ?? 0, inv: kInv, reg: kReg, alert: kAlert, dtl: kDtl, ref: val('rref'));
          if (ok) {
            clearCtl(['rno', 'rq', 'rc', 'rref']);
            setState(() {
              rExp = '';
              kInv = kReg = kAlert = kDtl = false;
            });
          }
        }),
      ]),
    );
    String ck(bool b) => b ? '✓' : '○';
    final list = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Batches', info: 'batch'),
        AppTable(
          dense: true,
          minWidth: 560,
          cols: const [TCol('Medicine', flex: 2), TCol('Batch', flex: 1.1), TCol('Expiry', flex: 1.6), TCol('Qty', width: 44), TCol('Checks', flex: 1.8), TCol('Status', flex: 1.4)],
          rows: [
            for (final b in app.batches)
              () {
                final f = app.drugById(b.did);
                final open = 4 - ((b.inv ? 1 : 0) + (b.reg ? 1 : 0) + (b.alert ? 1 : 0) + (b.dtl ? 1 : 0));
                return TRow([
                  Text(f?.g ?? b.did),
                  Text(b.no),
                  Wrap(spacing: 4, children: [Text(b.exp.isEmpty ? '-' : b.exp), if (app.expSoon(b)) const St('soon', kind: 'Waiting')]),
                  Text('${b.qty}'),
                  Text.rich(TextSpan(children: [TextSpan(text: '${ck(b.inv)} ${ck(b.reg)} ${ck(b.alert)} ${ck(b.dtl)}'), if (open > 0) TextSpan(text: '  $open open', style: ts(size: 12, color: C.faint))])),
                  b.st == 'ok' ? const St('In use', kind: 'Billed') : const St('Quarantined', kind: 'Waiting'),
                ]);
              }(),
          ],
        ),
        const VGap(8),
        const Hint('Check order: invoice, registration, alerts, DTL report. A ticked box is a record of what staff did.'),
      ]),
    );
    return Cols([ColW(form, fixed: 330), ColW(list)], breakpoint: 820);
  }

  // ---- alerts
  Widget _alerts() {
    final form = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Enter a recall or DTL notice', info: 'alerts'),
        const Lbl('Medicine name', info: 'alerts', top: 0),
        Field(ctl('an')),
        const Lbl('Batch number', info: 'alerts'),
        Field(ctl('ab'), hint: 'e.g. ${app.batches.isEmpty ? 'B201' : app.batches.first.no}'),
        const Lbl('Notice reference', info: 'alerts'),
        Field(ctl('ar'), hint: 'Public notice no.'),
        const VGap(14),
        Btn('Add alert', pri: true, onTap: () {
          if (app.alertAdd(name: val('an'), batch: val('ab'), ref: val('ar'))) clearCtl(['an', 'ab', 'ar']);
        }),
      ]),
    );
    final board = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Alert board', info: 'alerts'),
        if (app.alerts.isEmpty) const Hint('No alerts entered.'),
        for (var i = 0; i < app.alerts.length; i++)
          LineItem(
            first: i == 0,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(TextSpan(children: [TextSpan(text: app.alerts[i].n.isEmpty ? 'Medicine' : app.alerts[i].n, style: ts(w: w65)), TextSpan(text: ' · batch ${app.alerts[i].b}')])),
              Text('${app.alerts[i].r.isEmpty ? 'no reference' : app.alerts[i].r} · ${app.alerts[i].hit} batch(es) quarantined here', style: ts(size: 12, color: C.faint)),
            ]),
          ),
      ]),
    );
    return Cols.even([form, board], breakpoint: 760);
  }

  // ---- add medicine
  Widget _add() {
    final q = app.dq.toLowerCase();
    final have = app.drugs.map((f) => ('${f.g}${f.st}').toLowerCase()).toSet();
    final res = kCentral.where((c) => !have.contains(('${c.g}${c.st}').toLowerCase()) && (q.isEmpty || ('${c.g}${c.br}').toLowerCase().contains(q))).toList();
    final central = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Central directory', info: 'central'),
        BField(value: app.dq, hint: 'Search generic or brand', onChanged: (v) {
          app.dq = v;
          app.touch();
        }),
        const VGap(6),
        if (res.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Hint('Nothing more to add'))
        else
          for (var i = 0; i < res.length; i++)
            LineItem(
              first: i == 0,
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text.rich(TextSpan(children: [TextSpan(text: res[i].g, style: ts(w: w65)), TextSpan(text: ' ${res[i].st}')])),
                  Text('${res[i].br} · ${res[i].mfr}', style: ts(size: 12, color: C.faint)),
                ])),
                Text(pkr(res[i].mrp)),
                const HGap(10),
                Btn('Add', sm: true, onTap: () => app.centralAdd(res[i])),
              ]),
            ),
        const VGap(8),
        const Hint('Sample entries only. The real directory loads from DRAP\'s public list and is confirmed by you.'),
      ]),
    );
    final custom = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Not in the directory', info: 'central'),
        const Lbl('Generic name', info: 'drugdir', top: 0),
        Field(ctl('cg')),
        const Lbl('Strength and form', info: 'drugdir'),
        Field(ctl('cs')),
        const Lbl('Price', info: 'drugdir'),
        Field(ctl('cp'), keyboard: kNumKb, formatters: kNumFmt),
        const VGap(10),
        Seg(items: const [['int', 'Dispensary'], ['ext', 'External']], value: cExternal ? 'ext' : 'int', onChanged: (v) => setState(() => cExternal = v == 'ext')),
        const VGap(14),
        Btn('Add medicine', pri: true, onTap: () {
          if (app.customAdd(g: val('cg'), st: val('cs'), price: parseDouble(val('cp')) ?? 0, external: cExternal)) clearCtl(['cg', 'cs', 'cp']);
        }),
      ]),
    );
    return Cols.even([central, custom], breakpoint: 760);
  }

  // ---- purchases / cost ledger
  Widget _purchases() {
    final list = app.purchases.take(80).toList();
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 8, children: [
          const H('Purchases and cost', info: 'disp'),
          Btn('Record a purchase', pri: true, onTap: _addPurchase),
        ]),
        const Hint('What you paid for each medicine — for cost tracking and comparing brands. Never shown to patients; internal medicines are covered by the consultation fee.'),
        const VGap(12),
        if (list.isEmpty)
          const Hint('No purchases recorded yet.')
        else
          AppTable(
            minWidth: 620,
            cols: const [TCol('Date', width: 90), TCol('Medicine', flex: 3), TCol('Qty', width: 50), TCol('Unit', width: 75), TCol('Total', width: 85), TCol('Supplier', flex: 1.5)],
            rows: [
              for (final p in list) TRow([Text(p.date), Text(p.brand), Text('${p.qty}'), Text(pkr(p.unit)), Text(pkr(p.total)), Text(p.supplier)]),
            ],
          ),
        const VGap(12),
        Hint('Total spend recorded: ${pkr(app.purchases.fold<double>(0, (a, p) => a + p.total))} across ${app.purchases.length} purchase(s).'),
      ]),
    );
  }

  Future<void> _addPurchase() async {
    if (app.drugs.isEmpty) {
      app.toast('Add a medicine first');
      return;
    }
    var did = app.drugs.first.id;
    final qtyC = TextEditingController();
    final unitC = TextEditingController();
    final supC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Record a purchase', style: ts(size: 16, w: w65)),
                const VGap(12),
                const Lbl('Medicine'),
                Drop(value: did, items: [for (final f in app.drugs) f.id], labels: [for (final f in app.drugs) '${f.g} ${f.st} (${f.br})'], onChanged: (v) => setS(() => did = v)),
                const VGap(8),
                Field(qtyC, hint: 'Quantity (units)', keyboard: TextInputType.number),
                const VGap(8),
                Field(unitC, hint: 'Unit price paid (Rs)', keyboard: TextInputType.number),
                const VGap(8),
                Field(supC, hint: 'Supplier (optional)'),
                const VGap(14),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Btn('Cancel', sm: true, onTap: () => Navigator.of(ctx).pop(false)),
                  const HGap(8),
                  Btn('Save', sm: true, pri: true, onTap: () => Navigator.of(ctx).pop(true)),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
    final qty = int.tryParse(qtyC.text.trim());
    final unit = double.tryParse(unitC.text.trim());
    final supplier = supC.text.trim();
    qtyC.dispose();
    unitC.dispose();
    supC.dispose();
    if (ok == true && qty != null && unit != null) app.addPurchase(did: did, qty: qty, unit: unit, supplier: supplier);
  }
}
