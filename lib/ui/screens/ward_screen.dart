import 'package:flutter/material.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/constants.dart';
import '../../data/models.dart';
import '../../print/paper.dart';
import '../../print/print_service.dart';
import '../widgets.dart';

Widget wardScreen(BuildContext context) {
  final a = app.curAdm;
  if (app.wv != null && a != null && a.end.isEmpty) return ChartPanel(key: ValueKey('chart-${a.id}'), a: a);
  if (app.wv != null) app.wv = null;
  return WardBoard();
}

class WardBoard extends StatefulWidget {
  const WardBoard({super.key});
  @override
  State<WardBoard> createState() => _WardBoardState();
}

class _WardBoardState extends State<WardBoard> with FormCtls<WardBoard> {
  final Map<int, String> pick = {};
  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final free = app.patients.where((p) => !app.beds.any((b) => b.pid == p.id)).toList();
    final past = app.adms.where((a) => a.end.isNotEmpty).toList();
    Widget bed(int i) {
      final b = app.beds[i];
      final a = app.admById(b.adm);
      final p = a == null ? null : app.patientById(a.pid);
      if (a != null && p != null) {
        final w = app.wBill(a);
        return AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Bed ${b.n}', style: ts(size: 16, w: w65)), St('Since ${a.date} ${a.at}', kind: 'Consulted')]),
            const VGap(8),
            Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(p.displayName, style: ts(w: w65)),
              Hint('${p.mr} · ${p.ageText}'),
              if (p.allergies.isNotEmpty) AlgPill('Allergy: ${p.allergies.join(', ')}', size: 12),
            ]),
            const VGap(6),
            Hint('${a.orders.where((o) => !o.stop).length} active order(s) · running bill ${pkr(w.sub)} · balance ${pkr(w.bal)}'),
            const VGap(12),
            Btn('Open chart', pri: true, onTap: () {
              app.wv = a.id;
              app.wt = 'ord';
              app.touch();
            }),
          ]),
        );
      }
      final sel = pick[i] ?? '';
      return AppCard(
        color: const Color(0xFFFCFCFB),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bed ${b.n}', style: ts(size: 16, w: w65)),
          const VGap(2),
          const Hint('Empty'),
          const VGap(12),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(width: 200, child: Drop(value: sel, items: ['', ...free.map((x) => '${x.id}')], labels: ['Choose patient', ...free.map((x) => x.displayName)], onChanged: (v) => setState(() => pick[i] = v))),
            SizedBox(width: 120, child: Field(ctl('adv$i'), hint: 'Advance Rs', keyboard: kNumKb, formatters: kNumFmt)),
            Btn('Admit', onTap: () {
              final id = int.tryParse(sel);
              if (id == null) {
                app.toast('Choose a patient first');
                return;
              }
              final adv = parseDouble(val('adv$i')) ?? 0;
              clearCtl(['adv$i']);
              pick.remove(i);
              app.bedIn(i, id, adv);
            }),
          ]),
        ]),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead('Ward', sub: '${app.beds.length} beds. Open a chart to order medicines, record doses and observations, and follow the running bill.', info: 'ward'),
      Cols.even([for (var i = 0; i < app.beds.length; i++) bed(i)], breakpoint: 700),
      if (past.isNotEmpty) ...[
        const VGap(16),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const H('Past admissions', info: 'wardchart'),
            AppTable(
              dense: true,
              minWidth: 560,
              cols: const [TCol('Patient', flex: 2), TCol('Admitted', flex: 1.3), TCol('Discharged', flex: 1.3), TCol('Balance', flex: 1.3), TCol('', flex: 1.8, right: true)],
              rows: [
                for (final a in past)
                  TRow([
                    Text(app.patientById(a.pid)?.displayName ?? '-'),
                    Text(a.date),
                    Text(a.end),
                    app.wBill(a).bal > 0 ? St('${pkr(app.wBill(a).bal)} due', kind: 'Waiting') : const Text('Settled'),
                    Wrap(spacing: 6, alignment: WrapAlignment.end, children: [
                      Btn('Bill', sm: true, onTap: () => showPaper(context, (th) => wardBillPaper(a, th), loc: 'ward')),
                      Btn('Summary', sm: true, onTap: () => showPaper(context, (th) => dischargePaper(a, th), loc: 'discharge')),
                    ]),
                  ]),
              ],
            ),
          ]),
        ),
      ],
    ]);
  }
}

// ------------------------------------------------------------------ chart

class ChartPanel extends StatefulWidget {
  final Admission a;
  const ChartPanel({super.key, required this.a});
  @override
  State<ChartPanel> createState() => _ChartPanelState();
}

class _ChartPanelState extends State<ChartPanel> with FormCtls<ChartPanel> {
  String drug = '', rt = 'Oral', fq = 'Stat', chProc = '0', payM = 'Cash', outM = 'Cash';
  bool _outInit = false;
  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  Widget _vc(String txt, bool bad) => Text(txt, style: ts(size: 13, w: bad ? w65 : FontWeight.w400, color: bad ? C.red : C.ink));

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final p = app.patientById(a.pid);
    if (p == null) return const EmptyBox('Patient record not found.');
    final w = app.wBill(a);
    const tabs = [['ord', 'Orders and doses'], ['obs', 'Observations'], ['bill', 'Bill'], ['dis', 'Discharge']];
    Widget body;
    switch (app.wt) {
      case 'obs':
        body = _obs(a);
        break;
      case 'bill':
        body = _bill(a, w, context);
        break;
      case 'dis':
        body = _dis(a, w, context);
        break;
      default:
        body = _ord(a, p);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(alignment: Alignment.centerLeft, child: Btn('← Ward', sm: true, onTap: () {
        app.wv = null;
        app.touch();
      })),
      const VGap(12),
      Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(p.displayName, style: ts(size: 20, w: w65)),
        Hint('Bed ${a.bed + 1} · ${p.mr} · ${p.ageText} · since ${a.date}'),
        const InfoIcon('wardchart'),
      ]),
      const VGap(6),
      Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (p.allergies.isNotEmpty) AlgPill('Allergy: ${p.allergies.join(', ')}'),
        Text('Running bill ${pkr(w.sub)} · balance ${pkr(w.bal)}', style: ts(color: C.mute)),
      ]),
      const VGap(16),
      Align(alignment: Alignment.centerLeft, child: Seg(items: tabs, value: app.wt, onChanged: (k) {
        app.wt = k;
        app.touch();
      })),
      const VGap(16),
      body,
    ]);
  }

  Widget _ord(Admission a, Patient p) {
    final lst = app.rxList();
    if (lst.isNotEmpty && !lst.any((x) => x.id == drug)) drug = lst.first.id;
    final form = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('New order', info: 'mar'),
        const Lbl('Medicine', info: 'mar', top: 0),
        Drop(value: drug, items: [for (final f in lst) f.id], labels: [for (final f in lst) '${f.g} ${f.st}'], onChanged: (v) => setState(() => drug = v)),
        const Lbl('Dose', info: 'mar'),
        Field(ctl('dose', '1 tablet')),
        const Lbl('Route', info: 'mar'),
        Drop(value: rt, items: kRoutes, onChanged: (v) => setState(() => rt = v)),
        const Lbl('Frequency', info: 'mar'),
        Drop(value: fq, items: kFreqs, onChanged: (v) => setState(() => fq = v)),
        const VGap(14),
        Btn('Add order', pri: true, full: true, onTap: () {
          final f = app.drugById(drug);
          if (f == null) {
            app.toast('Choose a medicine');
            return;
          }
          app.ordAdd(a, f, val('dose'), rt, fq);
        }),
        if (app.role == 'lhv') ...[const VGap(8), const Hint('LHV orders are limited to the protocol list and need doctor co-sign.')],
      ]),
    );
    final orders = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Orders', info: 'mar'),
        if (a.orders.isEmpty) const Hint('No orders yet.'),
        for (var i = 0; i < a.orders.length; i++) _orderRow(a, i),
      ]),
    );
    return Cols([ColW(form, fixed: 300), ColW(orders)], breakpoint: 780);
  }

  Widget _orderRow(Admission a, int i) {
    final o = a.orders[i];
    final f = app.drugById(o.did);
    return LineItem(
      first: i == 0,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 8, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text.rich(TextSpan(children: [TextSpan(text: f?.g ?? o.did, style: ts(w: w65)), TextSpan(text: ' ${f?.st ?? ''}')])),
              SrcTag(o.src, label: o.src == 'int' ? 'Dispensary' : 'Family to buy'),
              if (o.warn) const AlgPill('Allergy check', size: 11),
              if (o.stop) Pill('Stopped'),
            ]),
            Text('${o.dose} · ${o.rt} · ${o.fq}${o.by == 'LHV' && !o.cos ? ' · awaiting doctor co-sign' : ''}', style: ts(size: 12, color: C.faint)),
          ]),
          Wrap(spacing: 6, children: [
            if (!o.stop) ...[Btn('Give dose now', sm: true, pri: true, onTap: () => app.doseGive(a, i)), Btn('Stop', sm: true, onTap: () => app.ordStop(a, i))],
            if (o.by == 'LHV' && !o.cos && app.isDoc)
              Btn('Co-sign', sm: true, onTap: () {
                o.cos = true;
                app.touch();
              }),
          ]),
        ]),
        const VGap(4),
        Hint(o.given.isNotEmpty ? 'Given: ${o.given.join(' · ')}' : 'No dose given yet'),
      ]),
    );
  }

  Widget _obs(Admission a) {
    Widget sz(double w, Widget c) => SizedBox(width: w, child: c);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Observations and nursing notes', info: 'wardchart'),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          sz(110, Field(ctl('wbp'), hint: 'BP 120/80')),
          sz(90, Field(ctl('wpu'), hint: 'Pulse', keyboard: kNumKb, formatters: kNumFmt)),
          sz(100, Field(ctl('wtp'), hint: 'Temp °C', keyboard: kNumKb, formatters: kNumFmt)),
          sz(90, Field(ctl('wsp'), hint: 'SpO2 %', keyboard: kNumKb, formatters: kNumFmt)),
          sz(220, Field(ctl('wnt'), hint: 'Note')),
          Btn('Add', onTap: () {
            final o = WardObs(t: nowT(), bp: val('wbp'), pu: parseDouble(val('wpu')), tp: parseDouble(val('wtp')), sp: parseDouble(val('wsp')), nt: val('wnt'), by: app.who);
            final before = a.obs.length;
            app.wardObsAdd(a, o);
            if (a.obs.length > before) clearCtl(['wbp', 'wpu', 'wtp', 'wsp', 'wnt']);
          }),
        ]),
        const VGap(12),
        if (a.obs.isEmpty)
          const Hint('Nothing recorded yet.')
        else
          AppTable(
            dense: true,
            minWidth: 520,
            cols: const [TCol('Time', width: 56), TCol('BP', flex: 1.2), TCol('Pulse'), TCol('Temp'), TCol('SpO2'), TCol('Note', flex: 2), TCol('By')],
            rows: [
              for (final o in a.obs)
                TRow([
                  Text(o.t),
                  Text(o.bp.isEmpty ? '-' : o.bp),
                  _vc(o.pu == null ? '-' : fmtNum(o.pu), o.pu != null && (o.pu! < 60 || o.pu! > 100)),
                  _vc(o.tp == null ? '-' : fmtNum(o.tp), o.tp != null && o.tp! >= 38),
                  _vc(o.sp == null ? '-' : fmtNum(o.sp), o.sp != null && o.sp! < 94),
                  Text(o.nt),
                  Text(o.by),
                ]),
            ],
          ),
      ]),
    );
  }

  Widget _bill(Admission a, WardBillResult w, BuildContext context) {
    final items = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Running bill', info: 'wardbill'),
        AppTable(
          minWidth: 460,
          cols: const [TCol('Item', flex: 3), TCol('Qty', width: 44), TCol('Rate', flex: 1.2), TCol('Amount', flex: 1.2), TCol('', width: 80, right: true)],
          rows: [
            for (final i in w.items)
              TRow([
                Text(i.t),
                Text('${i.q}'),
                Text(pkr(i.r)),
                Text(pkr(i.q * i.r)),
                a.charges.contains(i) && a.end.isEmpty
                    ? Btn('Remove', sm: true, onTap: () {
                        a.charges.remove(i);
                        app.touch();
                      })
                    : const SizedBox(),
              ]),
          ],
        ),
        const VGap(14),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 260, child: Drop(value: app.procs.isEmpty ? '' : chProc, items: [for (var i = 0; i < app.procs.length; i++) '$i'], labels: [for (final x in app.procs) '${x.name} · ${pkr(x.price)}'], onChanged: (v) => setState(() => chProc = v))),
          Btn('Add', onTap: () {
            final i = int.tryParse(chProc) ?? 0;
            if (i < app.procs.length) app.chAdd(a, app.procs[i].name, app.procs[i].price);
          }),
          SizedBox(width: 150, child: Field(ctl('chn'), hint: 'Other charge')),
          SizedBox(width: 90, child: Field(ctl('cha'), hint: 'Rs', keyboard: kNumKb, formatters: kNumFmt)),
          Btn('Add', onTap: () {
            final before = a.charges.length;
            app.chAdd(a, val('chn'), parseDouble(val('cha')) ?? -1);
            if (a.charges.length > before) clearCtl(['chn', 'cha']);
          }),
        ]),
        const VGap(8),
        const Hint('Bed and nursing rates are set in the Doctor\'s desk. Medicines are added as each dose is given.'),
      ]),
    );
    final pay = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Payment', info: 'wardbill'),
        Tot('Total so far', pkr(w.sub)),
        Tot('Advances paid', pkr(w.adv)),
        Tot('Balance', pkr(w.bal), big: true, color: w.bal > 0 ? C.red : C.acc),
        for (final x in a.adv) Hint('${x.m}: ${pkr(x.a)}'),
        Cols.even([
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('Method', info: 'wardbill'), Drop(value: payM, items: kWardPayMethods, onChanged: (v) => setState(() => payM = v))]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('Amount', info: 'wardbill'), Field(ctl('wpa'), keyboard: kNumKb, formatters: kNumFmt)]),
        ], gap: 10, breakpoint: 0),
        const VGap(10),
        Btn('Record payment', full: true, onTap: () {
          final v = parseDouble(val('wpa')) ?? 0;
          app.advAdd(a, payM, v);
          if (v > 0) clearCtl(['wpa']);
        }),
        const VGap(8),
        Btn('Preview and print bill', pri: true, full: true, onTap: () => showPaper(context, (th) => wardBillPaper(a, th), loc: 'ward')),
      ]),
    );
    return Cols([ColW(items, flex: 1.6), ColW(pay)], breakpoint: 860);
  }

  Widget _dis(Admission a, WardBillResult w, BuildContext context) {
    if (!_outInit) {
      _outInit = true;
      ctl('dpa', fmtNum(w.bal > 0 ? w.bal : 0));
    }
    final sum = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Discharge summary', info: 'discharge'),
        const Lbl('Diagnosis', info: 'discharge', top: 0),
        BField(key: ValueKey('adx-${a.id}'), value: a.dx, onChanged: (v) {
          a.dx = v;
          app.quiet();
        }),
        const Lbl('Course in ward', info: 'discharge'),
        BField(key: ValueKey('acourse-${a.id}'), value: a.course, lines: 3, onChanged: (v) {
          a.course = v;
          app.quiet();
        }),
        const Lbl('Condition at discharge', info: 'discharge'),
        Drop(value: a.cond, items: const ['', 'Improved', 'Stable', 'Referred', 'Left against advice'], onChanged: (v) {
          a.cond = v;
          app.touch();
        }),
        const Lbl('Advice', info: 'discharge'),
        BField(key: ValueKey('aadv-${a.id}'), value: a.advice, lines: 2, onChanged: (v) {
          a.advice = v;
          app.quiet();
        }),
        const Lbl('Follow-up', info: 'discharge'),
        BField(key: ValueKey('afu-${a.id}'), value: a.fu, onChanged: (v) {
          a.fu = v;
          app.quiet();
        }),
      ]),
    );
    final settle = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Settle and discharge', info: 'wardbill'),
        Tot('Balance', pkr(w.bal), big: true),
        Cols.even([
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('Payment now', info: 'wardbill'), Field(ctl('dpa'), keyboard: kNumKb, formatters: kNumFmt)]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('Method', info: 'wardbill'), Drop(value: outM, items: kWardPayMethods, onChanged: (v) => setState(() => outM = v))]),
        ], gap: 10, breakpoint: 0),
        const VGap(8),
        const Hint('Discharging with a balance is allowed; it is recorded as due.'),
        const VGap(10),
        Btn('Preview summary', full: true, onTap: () => showPaper(context, (th) => dischargePaper(a, th), loc: 'discharge')),
        const VGap(8),
        Btn('Discharge patient', pri: true, full: true, onTap: () async {
          final bal = app.wardOut(a, parseDouble(val('dpa')) ?? 0, outM);
          if (bal > 0) app.toast('Discharged; ${pkr(bal)} still due');
          if (context.mounted) await showPaper(context, (th) => wardBillPaper(a, th), loc: 'ward');
        }),
      ]),
    );
    return Cols.even([sum, settle], breakpoint: 860);
  }
}
