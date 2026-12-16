import 'package:flutter/material.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/constants.dart';
import '../../data/models.dart';
import '../../print/paper.dart';
import '../../print/print_service.dart';
import '../icd_picker.dart';
import '../med_picker.dart';
import '../sms_composer.dart';
import '../widgets.dart';
import 'common.dart';

Widget visitScreen(BuildContext context) {
  final p = app.curPatient;
  if (p == null) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const SectionHead('Visit'), needPatient()]);
  final steps = app.visitSteps;
  if (!steps.contains(app.vt)) app.vt = steps.first;
  Widget body;
  switch (app.vt) {
    case 'rx':
      body = RxPanel(key: ValueKey('rx-${p.id}'), p: p);
      break;
    case 'lab':
      body = LabsPanel(p);
      break;
    case 'bill':
      body = BillPanel(key: ValueKey('bill-${p.id}'), p: p);
      break;
    default:
      body = ConsultPanel(key: ValueKey('consult-${p.id}'), p: p);
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    PatientBanner(p),
    Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 10, children: [
        Seg(items: [for (final k in steps) [k, kVisitLabel[k]!]], value: app.vt, onChanged: app.go),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Btn('Message', sm: true, onTap: () => showSmsComposer(context, p)),
          Btn('Print…', sm: true, onTap: () => printVisitMenu(context, p)),
        ]),
      ]),
    ),
    body,
  ]);
}

Future<void> printVisitMenu(BuildContext context, Patient p) {
  return showBox<void>(
    context,
    (c) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Print', style: ts(size: 16, w: w65)),
        const VGap(12),
        Btn('Prescription', full: true, onTap: () {
          Navigator.of(c).pop();
          showPaper(context, (th) => rxPaper(p, th), loc: 'rx');
        }),
        const VGap(8),
        Btn('Bill / receipt', full: true, onTap: () {
          Navigator.of(c).pop();
          showPaper(context, (th) => visitBillPaper(p, th), loc: 'bill');
        }),
        const VGap(8),
        Btn('Prescription and bill together', full: true, onTap: () {
          Navigator.of(c).pop();
          showPaper(context, (th) => slipPaper(p, th), loc: 'slip');
        }),
        const VGap(8),
        Btn('Prescription and bill together', full: true, onTap: () {
          Navigator.of(c).pop();
          showPaper(context, (th) => slipPaper(p, th), loc: 'slip');
        }),
        const VGap(12),
        Text('Send by message', style: ts(size: 13, w: w6, color: C.mute)),
        const VGap(6),
        Btn('Message (SMS / WhatsApp)', full: true, onTap: () {
          Navigator.of(c).pop();
          showSmsComposer(context, p);
        }),
        const VGap(8),
        Btn('Print prescription, then message', full: true, onTap: () async {
          Navigator.of(c).pop();
          await showPaper(context, (th) => rxPaper(p, th), loc: 'rx');
          showSmsComposer(context, p);
        }),
        const VGap(8),
        Btn('Close', full: true, onTap: () => Navigator.of(c).pop()),
      ]),
    ),
    maxWidth: 380,
  );
}

// ------------------------------------------------------------------ consultation

bool _vitalBad(String k, double v) {
  switch (k) {
    case 'sys':
      return v >= 140 || v < 90;
    case 'dia':
      return v >= 90 || v < 60;
    case 'pulse':
      return v < 60 || v > 100;
    case 'temp':
      return v >= 38;
    case 'rr':
      return v > 20;
    case 'spo2':
      return v < 94;
  }
  return false;
}

class ConsultPanel extends StatelessWidget {
  final Patient p;
  const ConsultPanel({super.key, required this.p});
  @override
  Widget build(BuildContext context) {
    final lock = p.signed;
    Future<void> addDx() async {
      await showIcdPicker(context, onPick: (c) {
        p.dxs.add(Diagnosis(code: c.code, text: c.title));
        app.touch();
      });
    }

    Widget dxRow(int i) {
      final d = p.dxs[i];
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (d.code.isEmpty)
            Btn('Add code', sm: true, onTap: lock ? null : () async {
              final c = await showIcdPicker(context);
              if (c != null) {
                d.code = c.code;
                if (d.text.isEmpty) d.text = c.title;
                app.touch();
              }
            })
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: C.accl, borderRadius: BorderRadius.circular(8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(d.code, style: ts(size: 13.5, color: C.acc, w: w6)),
                const HGap(6),
                GestureDetector(onTap: lock ? null : () {
                  d.code = '';
                  app.touch();
                }, child: Icon(Icons.close, size: 14, color: C.acc)),
              ]),
            ),
          const HGap(8),
          Expanded(child: BField(key: ValueKey('dx-${d.hashCode}'), value: d.text, hint: 'Free text, e.g. GERD', enabled: !lock, onChanged: (x) {
            d.text = x;
            app.quiet();
          })),
          const HGap(4),
          InkWell(onTap: lock ? null : () {
            p.dxs.removeAt(i);
            app.touch();
          }, child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.delete_outline, size: 18, color: C.red))),
        ]),
      );
    }

    final v = p.vitals;
    final bmi = (v['wt'] != null && v['ht'] != null && v['ht']! > 0) ? (v['wt']! / ((v['ht']! / 100) * (v['ht']! / 100))).toStringAsFixed(1) : '';
    Widget vit(String k, String label, String unit) {
      final bad = v[k] != null && _vitalBad(k, v[k]!);
      return SizedBox(
        width: 150,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Lbl('$label $unit', top: 8),
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: bad ? C.red : Colors.transparent, width: 1.5)),
            child: BNum(key: ValueKey('v-${p.id}-$k'), value: v[k], enabled: !lock, onChanged: (x) => app.setVital(p, k, x)),
          ),
        ]),
      );
    }

    final vitals = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 8, children: [
          const H('Vitals', info: 'vitals'),
          Hint(p.vitalsAt.isEmpty ? 'Not recorded yet' : 'Last recorded ${p.vitalsAt} by ${p.vby.isEmpty ? '—' : p.vby}'),
        ]),
        Wrap(spacing: 12, runSpacing: 0, children: [
          for (final k in kVitals) vit(k[0], k[1], k[2]),
          SizedBox(width: 150, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('BMI', info: 'bmi', top: 8), Field(TextEditingController(text: bmi), enabled: false)])),
          vit('rbs', 'RBS', 'mg/dL'),
        ]),
      ]),
    );

    final cc = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Diagnoses: quick add (recently used)', info: 'cc'),
        if (app.recentDx(12).isEmpty) const Hint('Your most-used diagnoses appear here after a few visits.'),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final d in app.recentDx(12))
            TagChip(d.text.isEmpty ? d.code : d.text, on: p.dxs.any((x) => (d.code.isNotEmpty && x.code == d.code) || x.text.toLowerCase() == d.text.toLowerCase()), onTap: () {
              if (!lock) app.toggleDxQuick(p, d);
            }),
        ]),
        const Lbl('History of present illness', info: 'hpi'),
        BField(key: ValueKey('hpi-${p.id}'), value: p.hpi, lines: 3, enabled: !lock, onChanged: (x) {
          p.hpi = x;
          app.quiet();
        }),
        const Lbl('Examination', info: 'exam'),
        BField(key: ValueKey('exam-${p.id}'), value: p.exam, lines: 3, enabled: !lock, onChanged: (x) {
          p.exam = x;
          app.quiet();
        }),
      ]),
    );

    final assess = AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Assessment', info: 'dx'),
        const Lbl('Diagnoses', info: 'dx', top: 0),
        if (p.dxs.isEmpty) const Hint('No diagnosis yet. Add an ICD-10 code, or type free text.'),
        for (var i = 0; i < p.dxs.length; i++) dxRow(i),
        const VGap(4),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Btn('Add diagnosis (ICD-10)', sm: true, pri: true, onTap: lock ? null : () => addDx()),
          Btn('Add free text', sm: true, onTap: lock ? null : () {
            p.dxs.add(Diagnosis());
            app.touch();
          }),
        ]),
        const Lbl('Investigations — tap to suggest a test', info: 'inv'),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final t in kLab)
            TagChip('${t[0]} · ${pkr(t[1] as num)}', on: p.labs.any((l) => l.sug && l.t == t[0]), onTap: () {
              if (!lock) app.suggestLab(p, t[0] as String);
            }),
        ]),
        const Hint('Suggested tests appear in Labs and imaging, where you confirm the patient agrees to pay, order them, and record results.'),
        const Lbl('Other investigations (free text)', info: 'inv'),
        BField(key: ValueKey('inv-${p.id}'), value: p.inv, hint: 'e.g. CT scan at an outside centre', enabled: !lock, onChanged: (x) {
          p.inv = x;
          app.quiet();
        }),
        const Lbl('Advice', info: 'advice'),
        BField(key: ValueKey('adv-${p.id}'), value: p.advice, lines: 3, enabled: !lock, onChanged: (x) {
          p.advice = x;
          app.quiet();
        }),
        const Lbl('Follow-up date', info: 'advice'),
        DateField(value: p.follow, enabled: !lock, onChanged: (x) {
          p.follow = x;
          app.touch();
        }),
      ]),
    );

    final sign = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          const InfoIcon('sign'),
          Btn('Write prescription', onTap: () => app.go('rx')),
          if (p.signed) const St('Signed and locked', kind: 'Consulted') else Btn('Sign off', pri: true, onTap: () => app.signOff(p)),
        ]),
        if (p.signed) noteText('Locked. Later changes are saved as addenda with time and author.'),
      ]),
    );

    return Cols([
      ColW(Column(children: [vitals, const VGap(16), cc]), flex: 1.7),
      ColW(Column(children: [assess, sign])),
    ], breakpoint: 860);
  }
}

// ------------------------------------------------------------------ prescription

class RxPanel extends StatelessWidget {
  final Patient p;
  const RxPanel({super.key, required this.p});
  @override
  Widget build(BuildContext context) {
    if (app.role == 'lhv' && app.lhvMode == 'none') {
      return const AppCard(child: EmptyBox('LHV prescribing is switched off in Setup. Ask the doctor to prescribe.'));
    }
    final lst = app.rxList();
    if (lst.isEmpty) return const AppCard(child: EmptyBox('No medicines available to prescribe.'));
    if (!lst.any((x) => x.id == app.rxDrug)) app.rxDrug = lst.first.id;
    final d = app.drugById(app.rxDrug)!;
    final src = app.rxSrc ?? d.src;
    final warnings = app.rxWarnings(p, d);

    final add = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Add medicine', info: 'drug'),
        const Lbl('Medicine', info: 'drug', top: 0),
        Drop(value: app.rxDrug, items: [for (final f in lst) f.id], labels: [for (final f in lst) '${f.g} ${f.st} (${f.br})'], onChanged: (v) {
          app.rxDrug = v;
          app.rxSrc = null;
          app.touch();
        }),
        const VGap(6),
        Row(children: [
          Btn('Browse directory', sm: true, onTap: () async {
            final m = await showMedPicker(context);
            if (m == null) return;
            app.rxDrug = app.addFromDirectory(m);
            app.rxSrc = null;
            app.touch();
          }),
          const HGap(8),
          const Expanded(child: Hint('Search the full medicine list')),
        ]),
        const Lbl('Dose pattern', info: 'dose'),
        Drop(value: app.rxPat, items: kDosePatterns, onChanged: (v) {
          app.rxPat = v;
          app.touch();
        }),
        const Lbl('Days', info: 'dose'),
        BField(key: const ValueKey('rx-days'), value: '${app.rxDays}', keyboard: TextInputType.number, formatters: kIntFmt, onChanged: (v) {
          app.rxDays = int.tryParse(v) ?? 1;
          app.quiet();
        }),
        const Lbl('Instruction', info: 'dose'),
        Chips([for (final x in kInstructions) TagChip(x, on: app.rxIns == x, onTap: () {
              app.rxIns = x;
              app.touch();
            })]),
        if (app.isLiquid(d)) ...[
          const Lbl('Spoon size', info: 'dose'),
          Seg(items: const [['tsp', 'Teaspoon (chaye ka chamach)'], ['tbsp', 'Tablespoon (khanay ka chamach)']], value: app.rxSpoon, onChanged: (v) {
            app.rxSpoon = v;
            app.touch();
          }),
        ],
        const Lbl('Source', info: 'source'),
        Seg(items: const [['int', 'Dispensary'], ['ext', 'External']], value: src, onChanged: (v) {
          app.rxSrc = v;
          app.touch();
        }),
        const VGap(6),
        Hint(d.src == 'int' ? 'In stock ${d.stock} · ${pkr(d.price)} each' : 'Not stocked at the clinic'),
        for (final w in warnings) ...[
          const VGap(8),
          Warn(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(w, style: ts(size: 13, color: C.red))),
            const HGap(6),
            const InfoIcon('safety'),
          ])),
        ],
        const VGap(16),
        Btn('Add', pri: true, full: true, onTap: () => app.rxAdd(p)),
      ]),
    );

    final list = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Prescription', info: 'split'),
        if (p.rx.isEmpty)
          const EmptyBox('No medicines yet.')
        else
          for (var i = 0; i < p.rx.length; i++) _rxRow(p, i),
      ]),
    );

    final rxKind = app.paperFor('rx');
    final thermal = rxKind != 'a4';
    final preview = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 8, children: [
          const H('Preview', info: 'fmt'),
          Seg(items: const [['thermal', '80 mm'], ['a4', 'A4 / PDF']], value: thermal ? 'thermal' : 'a4', onChanged: (v) {
            app.pdef['rx'] = v;
            app.fmt = v;
            app.touch();
          }),
        ]),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topCenter, child: SizedBox(width: thermal ? 300 : 620, child: PaperView(withPrintLoc('rx', () => rxPaper(p, thermal))))),
        const VGap(14),
        Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 8, children: [
          Btn('Print', sm: true, onTap: () => printDoc(withPrintLoc('rx', () => rxPaper(p, thermal)))),
          Btn('Save PDF / Share', sm: true, onTap: () => sharePdf(withPrintLoc('rx', () => rxPaper(p, thermal)))),
        ]),
      ]),
    );

    return LayoutBuilder(builder: (ctx, cons) {
      if (cons.maxWidth >= 1080) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 310, child: add), const HGap(16), Expanded(child: list), const HGap(16), SizedBox(width: 350, child: preview)]);
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [add, const VGap(16), list, const VGap(16), preview]);
    });
  }

  Widget _rxRow(Patient p, int i) {
    final l = p.rx[i];
    final f = app.drugById(l.id);
    return LineItem(
      first: i == 0,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 22, child: Text('${i + 1}', style: ts(color: C.mute))),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [TextSpan(text: f?.g ?? l.id, style: ts(w: w65)), TextSpan(text: ' ${f?.st ?? ''}')])),
            Text('${f?.br ?? ''} · ${l.ins}', style: ts(size: 12, color: C.faint)),
            if (l.by == 'LHV')
              l.cos
                  ? const Hint('LHV, co-signed')
                  : Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      const Inc('Awaiting doctor co-sign'),
                      if (app.role != 'lhv') Btn('Co-sign', sm: true, onTap: () => app.cosign(p, i)),
                      const InfoIcon('cosign'),
                    ]),
          ]),
        ),
        const HGap(8),
        SizedBox(width: 78, child: Text('${l.pat} × ${l.days}d\nqty ${l.qty}', style: ts(size: 12.5))),
        SrcTag(l.src, onTap: () => app.rxToggleSrc(p, i)),
        const HGap(8),
        Btn('Remove', sm: true, onTap: () => app.rxDel(p, i)),
      ]),
    );
  }
}

// ------------------------------------------------------------------ billing

class BillPanel extends StatefulWidget {
  final Patient p;
  const BillPanel({super.key, required this.p});
  @override
  State<BillPanel> createState() => _BillPanelState();
}

class _BillPanelState extends State<BillPanel> {
  String method = 'Cash';
  int proc = 0;
  late final TextEditingController amt = TextEditingController();
  bool amtTouched = false;

  @override
  void dispose() {
    amt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    if (!p.bill.closed) app.syncBill(p);
    final b = p.bill;
    final t = app.totals(p);
    final lock = b.closed;
    if (!amtTouched) amt.text = fmtNum(t.bal > 0 ? t.bal : 0);
    if (proc >= app.procs.length) proc = 0;

    final items = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Bill', info: 'items'),
        AppTable(
          minWidth: 460,
          cols: const [TCol('Item', flex: 3), TCol('Qty', width: 44), TCol('Rate', flex: 1.2), TCol('Amount', flex: 1.2), TCol('', width: 80, right: true)],
          rows: [
            for (var ix = 0; ix < b.items.length; ix++)
              TRow([
                Wrap(spacing: 6, children: [Text(b.items[ix].t), if (b.items[ix].k == 'rx') const SrcTag('int')]),
                Text('${b.items[ix].q}'),
                Text(pkr(b.items[ix].r)),
                Text(pkr(b.items[ix].q * b.items[ix].r)),
                b.items[ix].k == 'proc' && !lock ? Btn('Remove', sm: true, onTap: () => app.billDel(p, ix)) : const SizedBox(),
              ]),
          ],
        ),
        const VGap(14),
        Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 280, child: Drop(enabled: !lock, value: '$proc', items: [for (var i = 0; i < app.procs.length; i++) '$i'], labels: [for (final x in app.procs) '${x.name} · ${pkr(x.price)}'], onChanged: (v) => setState(() => proc = int.parse(v)))),
          Btn('Add procedure', onTap: lock || app.procs.isEmpty ? null : () => app.billAddProc(p, app.procs[proc].name, app.procs[proc].price)),
          Btn('Custom procedure…', onTap: lock ? null : () async {
            final nameC = TextEditingController();
            final priceC = TextEditingController();
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => Dialog(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Custom procedure', style: ts(size: 16, w: w65)),
                      const VGap(12),
                      Field(nameC, hint: 'Name, e.g. Injection Ceftriaxone'),
                      const VGap(8),
                      Field(priceC, hint: 'Price (Rs)', keyboard: TextInputType.number),
                      const VGap(14),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Btn('Cancel', sm: true, onTap: () => Navigator.of(ctx).pop(false)),
                        const HGap(8),
                        Btn('Add', sm: true, pri: true, onTap: () => Navigator.of(ctx).pop(true)),
                      ]),
                    ]),
                  ),
                ),
              ),
            );
            final name = nameC.text.trim();
            final price = double.tryParse(priceC.text.trim());
            nameC.dispose();
            priceC.dispose();
            if (ok == true && name.isNotEmpty && price != null) app.billAddProc(p, name, price);
          }),
        ]),
        if (p.rx.any((l) => l.src == 'ext')) noteText('${p.rx.where((l) => l.src == 'ext').length} medicine(s) are for the external pharmacy and are not billed here.'),
        if (p.rx.isEmpty) noteText('No prescription yet. Dispensary medicines appear here once prescribed.'),
        Cols([
          ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Lbl('Discount (Rs)', info: 'disc'),
            BNum(key: ValueKey('disc-${p.id}'), value: b.disc == 0 ? null : b.disc, enabled: !lock, onChanged: (v) {
              b.disc = v ?? 0;
              app.touch();
            }),
          ])),
          ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Lbl('Reason', info: 'disc'),
            BField(key: ValueKey('dr-${p.id}'), value: b.reason, enabled: !lock, onChanged: (v) {
              b.reason = v;
              app.quiet();
            }),
          ])),
        ], gap: 16, breakpoint: 0),
      ]),
    );

    final pay = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Payment', info: 'pay'),
        Tot('Subtotal', pkr(t.sub)),
        Tot('Discount', '- ${pkr(b.disc)}'),
        Tot('Total', pkr(t.tot), big: true),
        Tot('Paid', pkr(t.paid)),
        Tot('Balance', pkr(t.bal), boldValue: true, color: t.bal > 0 ? C.red : C.acc, labelWidget: Row(mainAxisSize: MainAxisSize.min, children: [Text('Balance', style: ts(w: w6, color: t.bal > 0 ? C.red : C.acc)), if (t.bal > 0) ...[const HGap(6), const InfoIcon('due')]])),
        for (final x in b.pay) Hint('${x.m}: ${pkr(x.a)}'),
        if (b.closed)
          Padding(padding: const EdgeInsets.only(top: 14), child: Btn('View receipt', pri: true, full: true, onTap: () => showPaper(context, (th) => visitBillPaper(p, th), loc: 'bill')))
        else ...[
          Cols([
            ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('Method', info: 'pay'), Drop(value: method, items: kPayMethods, onChanged: (v) => setState(() => method = v))])),
            ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('Amount', info: 'pay'), Field(amt, keyboard: kNumKb, formatters: kNumFmt, onChanged: (_) => amtTouched = true)])),
          ], gap: 10, breakpoint: 0),
          const VGap(12),
          Btn('Record payment', full: true, onTap: () {
            final a = parseDouble(amt.text) ?? 0;
            amtTouched = false;
            app.payAdd(p, method, a);
          }),
          const VGap(8),
          Btn('Dispense and close bill', pri: true, full: true, onTap: () {
            amtTouched = false;
            final note = app.billClose(p);
            showPaper(context, (th) => slipPaper(p, th), loc: 'slip');
            if (note.isNotEmpty) app.toast(note);
          }),
        ],
      ]),
    );
    return Cols([ColW(items, flex: 1.7), ColW(pay)], breakpoint: 860);
  }
}
