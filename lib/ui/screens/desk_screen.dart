import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/attachments.dart';
import '../../data/auth.dart';
import '../../data/cloud_sync.dart';
import '../../data/constants.dart';
import '../../data/models.dart';
import '../../data/reports.dart';
import '../../data/version.dart';
import '../../io/export.dart';
import '../../print/paper.dart';
import '../../print/print_service.dart';
import '../file_image.dart';
import '../widgets.dart';
import 'reports_screen.dart';

Widget deskScreen(BuildContext context) {
  const tabs = [['ov', 'Overview'], ['rep', 'Reports'], ['day', 'Day close'], ['svc', 'Services'], ['clinic', 'Clinic and tariff'], ['staff', 'Staff and access'], ['sys', 'Data and backup']];
  Widget b;
  switch (app.dt) {
    case 'rep':
      b = ReportsPanel();
      break;
    case 'day':
      b = DayPanel();
      break;
    case 'svc':
      b = ServicesPanel();
      break;
    case 'clinic':
      b = ClinicPanel();
      break;
    case 'staff':
      b = StaffPanel();
      break;
    case 'sys':
      b = SysPanel();
      break;
    default:
      b = OverviewPanel();
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const SectionHead("Doctor's desk", sub: 'Practice overview, reports and settings. Visible to the doctor only.'),
    Align(alignment: Alignment.centerLeft, child: Seg(items: tabs, value: app.dt, onChanged: (k) {
      app.dt = k;
      app.touch();
    })),
    const VGap(18),
    KeyedSubtree(key: ValueKey('desk-${app.dt}'), child: b),
  ]);
}

// ------------------------------------------------------------------ overview

class OverviewPanel extends StatelessWidget {
  const OverviewPanel({super.key});

  static String _d(DateTime x) => '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final P = app.patients;

    // Visits per day (last 30 days) from real visit history.
    final dayCount = <String, int>{};
    for (final p in P) {
      for (final h in p.hist) {
        if (h.d.isNotEmpty) dayCount[h.d] = (dayCount[h.d] ?? 0) + 1;
      }
      if (p.qDate.isNotEmpty) dayCount[p.qDate] = (dayCount[p.qDate] ?? 0) + 1;
    }
    final now = DateTime.now();
    final hist = <int>[for (var i = 29; i >= 0; i--) dayCount[_d(now.subtract(Duration(days: i)))] ?? 0];
    final V = hist.fold<int>(0, (a, b) => a + b);
    final mx = hist.fold<int>(1, (a, b) => b > a ? b : a);

    final live = P.fold<double>(0, (a, p) => a + p.bill.pay.fold<double>(0, (x, y) => x + y.a)) +
        app.adms.fold<double>(0, (a, x) => a + x.adv.fold<double>(0, (s, y) => s + y.a));

    // Income by service from real bill lines.
    double fee = 0, proc = 0, ward = 0, labs = 0, meds = 0, other = 0;
    void addItem(BillItem it) {
      final amt = it.q * it.r;
      switch (it.k) {
        case 'fee':
          fee += amt;
          break;
        case 'proc':
          if (it.t.toLowerCase().startsWith('lab')) {
            labs += amt;
          } else {
            proc += amt;
          }
          break;
        case 'bed':
        case 'nur':
          ward += amt;
          break;
        case 'rx':
        case 'med':
          meds += amt;
          break;
        default:
          other += amt;
      }
    }

    for (final p in P) {
      for (final it in p.bill.items) {
        addItem(it);
      }
    }
    for (final a in app.adms) {
      for (final it in a.charges) {
        addItem(it);
      }
    }
    final inc = <List<Object>>[
      ['OPD fees', fee.round()],
      ['Procedures', proc.round()],
      ['Labs / imaging', labs.round()],
      ['Ward', ward.round()],
      if (meds > 0) ['Dispensary', meds.round()],
      if (other > 0) ['Other', other.round()],
    ];

    // Prescribing from real prescription lines.
    final dm = <String, int>{};
    for (final p in P) {
      for (final l in p.rx) {
        final n = app.drugById(l.id)?.g ?? l.id;
        dm[n] = (dm[n] ?? 0) + 1;
      }
    }
    final mTop = dm.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final rxTotal = dm.values.fold<int>(0, (a, b) => a + b);

    // Complaints and diagnoses from real records.
    final cc = <String, int>{};
    final dd = <String, int>{};
    for (final p in P) {
      for (final c in p.cc) {
        cc[c] = (cc[c] ?? 0) + 1;
      }
      for (final d in p.dxs) {
        final k = d.text.isEmpty ? d.code : d.text;
        if (k.isNotEmpty) dd[k] = (dd[k] ?? 0) + 1;
      }
    }
    final cTop = cc.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final dTop = dd.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final stockVal = app.drugs.where((f) => f.src == 'int').fold<double>(0, (a, f) => a + f.stock * f.price);
    final low = app.drugs.where((f) => f.src == 'int' && f.run && !f.pend && f.stock < 30).length;
    final expN = app.batches.where((b) => b.st == 'ok' && app.expSoon(b)).length;
    Widget tile(String l, String v, String s) => AppCard(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Hint(l), Text(v, style: ts(size: 24, w: w65, ls: -.4)), Hint(s)]));
    Widget bars(List<MapEntry<String, int>> e) => e.isEmpty ? const Hint('No data yet — this fills in as you see patients.') : BarRows([for (final x in e.take(6)) [x.key, x.value]]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [Text('Insights', style: ts(size: 17, w: w65)), const HGap(8), const InfoIcon('insights')]),
      const VGap(2),
      Text('Doctor only. Every chart is computed live from your own records — no sample data.', style: ts(color: C.mute)),
      const VGap(14),
      TileRow([
        tile('Patients in queue', '${app.todayQueue.length}', 'live'),
        tile('Collected so far', pkr(live), 'live, consultation and ward'),
        tile('Dispensary stock value', pkr(stockVal), '$low low · $expN expiring soon'),
        tile('Admitted now', '${app.beds.where((b) => b.pid != null).length} of ${app.beds.length}', 'live'),
      ]),
      const VGap(16),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('Visits per day, last 30 days', info: 'insights'),
          SizedBox(
            height: 140,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final v in hist)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: Container(
                      height: v == 0 ? 2 : 130 * v / mx,
                      decoration: BoxDecoration(color: v == 0 ? C.line : C.acc.withValues(alpha: .85), borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                ),
            ]),
          ),
          const VGap(6),
          Hint('$V visits in the last 30 days, about ${(V / 30).toStringAsFixed(1)} a day.'),
        ]),
      ),
      const VGap(16),
      Cols.even([
        AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const H('Income by service', info: 'insights'), BarRows(inc, fmt: (v) => pkr(v))])),
        AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const H('Prescribing', info: 'insights'), bars(mTop), if (rxTotal > 0) ...[const VGap(8), Hint('$rxTotal prescription lines in total.')]])),
      ], breakpoint: 760),
      const VGap(16),
      Cols.even([
        AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const H('Common complaints', info: 'insights'), bars(cTop)])),
        AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const H('Common diagnoses', info: 'insights'), bars(dTop)])),
      ], breakpoint: 760),
      const VGap(16),
      ResearchExport(),
    ]);
  }
}

class ResearchExport extends StatefulWidget {
  const ResearchExport({super.key});
  @override
  State<ResearchExport> createState() => _ResearchExportState();
}

class _ResearchExportState extends State<ResearchExport> with FormCtls<ResearchExport> {
  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = exportRows(app, app.xid);
    final keys = rows.isEmpty ? <String>[] : rows.first.keys.toList();
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Research export', info: 'export'),
        Wrap(spacing: 14, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 280, child: CheckRow(value: app.xid, label: 'Include names and phone numbers', onChanged: (v) {
            app.xid = v;
            app.touch();
          })),
          if (app.xid) SizedBox(width: 280, child: Field(ctl('xp'), hint: 'Purpose (recorded in the log)')),
          Btn('Download CSV', pri: true, onTap: () async {
            if (rows.isEmpty) {
              app.toast('No records to export');
              return;
            }
            app.addAudit('Research export${app.xid ? ' with identifiers, purpose: ${val('xp').isEmpty ? 'not stated' : val('xp')}' : ' (de-identified)'}');
            final msg = await saveTextFile('research-export.csv', rowsToCsv(keys, rows), 'text/csv');
            app.toast(msg);
            app.touch();
          }),
        ]),
        const VGap(8),
        const Hint('Default export removes names, phones and CNIC and shows age in bands. Preview of what will be exported:'),
        const VGap(8),
        if (rows.isNotEmpty)
          AppTable(dense: true, minWidth: keys.length * 100.0, cols: [for (final k in keys) TCol(k)], rows: [for (final r in rows.take(4)) TRow([for (final k in keys) Text('${r[k] ?? ''}')])]),
        if (app.audit.isNotEmpty) ...[
          const VGap(14),
          const H('Activity log', info: 'insights'),
          for (final x in app.audit.take(6)) Hint(x),
        ],
      ]),
    );
  }
}

// ------------------------------------------------------------------ day close

class DayPanel extends StatefulWidget {
  const DayPanel({super.key});
  @override
  State<DayPanel> createState() => _DayPanelState();
}

class _DayPanelState extends State<DayPanel> with FormCtls<DayPanel> {
  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = app.collectionsToday();
    final tot = m.values.fold<double>(0, (a, b) => a + b);
    final ex = app.expensesToday;
    final cash = app.cashExpected;
    final dc = app.dayClosed;
    final closedToday = dc != null && dc.d == today();
    final counted = parseDouble(ctl('cc', closedToday ? fmtNum(dc!.counted) : '').text);
    final left = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Collections today', info: 'dayclose'),
        if (m.isEmpty) const Hint('Nothing collected yet.'),
        for (final e in m.entries) Tot(e.key, pkr(e.value)),
        Tot('Total', pkr(tot), big: true),
        const VGap(14),
        const H('Expenses', info: 'dayclose'),
        for (final x in ex) Tot(x.t, '- ${pkr(x.a)}'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          SizedBox(width: 220, child: Field(ctl('et'), hint: 'e.g. Cleaning, electricity')),
          SizedBox(width: 90, child: Field(ctl('ea'), hint: 'Rs', keyboard: kNumKb, formatters: kNumFmt)),
          Btn('Add', onTap: () {
            final a = parseDouble(val('ea')) ?? 0;
            app.exAdd(val('et'), a);
            if (a > 0 && val('et').isNotEmpty) clearCtl(['et', 'ea']);
          }),
        ]),
      ]),
    );
    final right = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Count the cash', info: 'dayclose'),
        Tot('Cash expected', pkr(cash)),
        const Lbl('Cash counted', info: 'dayclose'),
        Field(ctl('cc'), keyboard: kNumKb, formatters: kNumFmt, onChanged: (_) => setState(() {})),
        Tot('Difference', counted == null ? '-' : pkr(counted - cash)),
        const VGap(12),
        Wrap(spacing: 10, runSpacing: 8, children: [
          Btn('Close the day', pri: true, onTap: () => app.dayClose(counted ?? 0)),
          Btn('Print summary', onTap: () => showPaper(context, (th) => dayPaper(th), loc: 'day')),
        ]),
        if (closedToday) ...[const VGap(8), Hint('Closed at ${dc!.at}. Counted ${pkr(dc.counted)}.')],
      ]),
    );
    return Cols.even([left, right], breakpoint: 760);
  }
}

// ------------------------------------------------------------------ services (setup)

class ServicesPanel extends StatelessWidget {
  const ServicesPanel({super.key});

  Widget _stage(String k, String label, bool on) {
    final it = kReady[k]!;
    final n = [for (var i = 0; i < it.length; i++) if (app.ready['$k$i'] == true) 1].length;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [H(label, info: 'ready'), St(on ? 'Active' : 'Not active', kind: on ? 'Billed' : '')]),
        ProgressBar(n / it.length),
        Hint('$n of ${it.length} ticked'),
        const VGap(6),
        for (var i = 0; i < it.length; i++)
          CheckRow(value: app.ready['$k$i'] == true, label: it[i], onChanged: (v) {
            app.ready['$k$i'] = v;
            app.touch();
          }),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preset = app.modSurg ? 2 : app.modMat ? 1 : 0;
    final kept = app.patients.fold<int>(0, (a, p) => a + p.mat.recordCount);
    final services = AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Services', info: 'setup'),
        Seg(items: const [['0', 'OPD only'], ['1', 'OPD + Maternity'], ['2', 'OPD + Maternity + Surgery']], value: '$preset', onChanged: (v) => app.setPreset(int.parse(v))),
        const VGap(14),
        CheckRow(value: true, label: 'OPD, dispensary and billing (always on)'),
        CheckRow(value: app.modMat, label: 'Maternity: ward, labour room, ultrasound, LHV workspace, antenatal, delivery, postnatal, family planning', onChanged: (v) => app.setMod('mat', v)),
        CheckRow(value: app.modSurg, label: 'Surgery: operation list, anaesthesia, consent, caesarean (needs Maternity)', onChanged: (v) => app.setMod('surg', v)),
        noteText('${kept > 0 ? '$kept maternity record(s) are saved and stay safe even if you switch Maternity off.' : 'Records created under each service stay saved when you switch it off.'} With Maternity on, info icons show extra maternity guidance.'),
      ]),
    );
    final stages = Cols.even([_stage('opd', 'Stage 1: OPD', true), _stage('mat', 'Stage 2: Maternity', app.modMat), _stage('surg', 'Stage 3: Surgery', app.modSurg)], breakpoint: 900);

    final creds = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Credentials and expiry', info: 'creds'),
        for (var i = 0; i < app.creds.length; i++) _credRow(i),
      ]),
    );
    final lhv = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('LHV prescribing', info: 'lhvmode'),
        Seg(items: const [['protocol', 'Protocol list only'], ['draft', 'Draft for co-sign'], ['none', 'Off']], value: app.lhvMode, onChanged: (v) {
          app.lhvMode = v;
          app.touch();
        }),
        const VGap(10),
        const Hint('The doctor co-signs LHV entries in every mode. Protocol list: iron and folic acid, calcium, tetanus toxoid, oxytocin (after birth), contraceptives. Confirm with PNMC what LHVs may prescribe.'),
      ]),
    );

    Widget pdefRow(String k, String l) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 6, children: [
            Text(l),
            Seg(items: const [['thermal', '80 mm'], ['58', '58 mm'], ['a4', 'A4']], value: (app.pdef[k] == '58' || app.pdef[k] == 'a4') ? app.pdef[k]! : 'thermal', onChanged: (v) {
              app.pdef[k] = v;
              if (k == 'rx') app.fmt = v;
              app.touch();
            }),
          ]),
        );
    final prints = AppCard(
      margin: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Print defaults', info: 'pfmt'),
        pdefRow('rx', 'Prescription'),
        pdefRow('bill', 'Receipts and bills'),
        pdefRow('ward', 'Ward bill and discharge summary'),
        pdefRow('letter', 'Letters'),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 6, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [const Text('After closing a bill, print '), const InfoIcon('printchoice')]),
            Seg(items: const [['rx', 'Prescription'], ['bill', 'Bill'], ['both', 'Both']], value: app.pdef['after'] ?? 'both', onChanged: (v) {
              app.pdef['after'] = v;
              app.touch();
            }),
          ]),
        ),
      ]),
    );
    final appearance = AppCard(
      margin: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Appearance'),
        CheckRow(value: app.dark, label: 'Dark mode', onChanged: (v) {
          app.dark = v;
          app.touch();
        }),
        const Hint('Changes apply across the whole app.'),
      ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      services,
      stages,
      const VGap(16),
      Cols.even([creds, lhv], breakpoint: 760),
      prints,
      appearance,
    ]);
  }

  Widget _credRow(int i) {
    final c = app.creds[i];
    final d = c.exp.isEmpty ? null : dayDiff(today(), c.exp);
    Widget st;
    if (d == null) {
      st = const St('Not recorded');
    } else if (d < 0) {
      st = const St('Expired', kind: 'Waiting');
    } else if (d <= 60) {
      st = St('In $d days', kind: 'Waiting');
    } else {
      st = const St('Valid', kind: 'Billed');
    }
    return LineItem(
      first: i == 0,
      child: Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(width: 170, child: Text(c.k)),
        SizedBox(width: 150, child: DateField(dense: true, value: c.exp, onChanged: (v) {
          c.exp = v;
          app.touch();
        })),
        st,
      ]),
    );
  }
}

// ------------------------------------------------------------------ clinic and tariff

class ClinicPanel extends StatelessWidget {
  const ClinicPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final c = app.clinic;
    Widget f(String l, String v, void Function(String) set, {String hint = ''}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Lbl(l, info: 'clinicprof'),
          BField(key: ValueKey('cl-$l'), value: v, hint: hint, onChanged: (x) {
            set(x);
            app.touch();
          }),
        ]);
    Widget n(String l, double v, void Function(double) set) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Lbl(l, info: 'clinicprof'),
          BNum(key: ValueKey('tf-$l'), value: v, onChanged: (x) {
            set(x ?? 0);
            app.touch();
          }),
        ]);
    final details = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Clinic details', info: 'clinicprof'),
        Cols.even([f('Clinic name', c.name, (v) => c.name = v), f('Doctor', c.doctor, (v) => c.doctor = v)], gap: 14, breakpoint: 0),
        Cols.even([f('Qualifications', c.quals, (v) => c.quals = v), f('PMDC no.', c.pmdc, (v) => c.pmdc = v)], gap: 14, breakpoint: 0),
        Cols.even([f('PHC licence no.', c.phc, (v) => c.phc = v), f('NTN (FBR)', c.ntn, (v) => c.ntn = v)], gap: 14, breakpoint: 0),
        Cols.even([f('Address', c.addr, (v) => c.addr = v), f('Phone', c.phone, (v) => c.phone = v)], gap: 14, breakpoint: 0),
        const VGap(8),
        const Hint('These appear on every prescription, receipt, letter and discharge summary.'),
      ]),
    );
    final tariff = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Tariff', info: 'clinicprof'),
        Cols.even([n('Consultation fee', app.fee, (v) => app.fee = v), n('Bed per day', app.bedRate, (v) => app.bedRate = v)], gap: 14, breakpoint: 0),
        Cols.even([n('Nursing per day', app.nurseRate, (v) => app.nurseRate = v), const SizedBox()], gap: 14, breakpoint: 0),
        const Hint('A new consultation fee applies to new patients.'),
        const VGap(12),
        for (var i = 0; i < app.procs.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text(app.procs[i].name)),
              SizedBox(width: 110, child: BNum(key: ValueKey('pp-$i'), value: app.procs[i].price, dense: true, onChanged: (x) {
                app.procs[i].price = x ?? 0;
                app.touch();
              })),
            ]),
          ),
      ]),
    );
    final payQr = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Payment QR / screenshot', info: 'pay'),
        const VGap(4),
        if (c.payQr.isEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: Btn('Attach payment QR image', sm: true, onTap: () async {
              final f = await AttachmentStore.i.pick();
              if (f == null) return;
              final rel = await AttachmentStore.i.import(f, 0);
              c.payQr = rel;
              app.touch();
            }),
          )
        else
          Row(children: [
            FutureBuilder<String>(
              future: AttachmentStore.i.absPath(c.payQr),
              builder: (ctx, s) => s.hasData ? ClipRRect(borderRadius: BorderRadius.circular(8), child: fileImage(s.data!, width: 110, height: 110)) : const SizedBox(width: 110, height: 110),
            ),
            const HGap(12),
            Wrap(spacing: 8, children: [
              Btn('Change', sm: true, onTap: () async {
                final f = await AttachmentStore.i.pick();
                if (f == null) return;
                final rel = await AttachmentStore.i.import(f, 0);
                c.payQr = rel;
                app.touch();
              }),
              Btn('Remove', sm: true, onTap: () {
                c.payQr = '';
                app.touch();
              }),
            ]),
          ]),
        const VGap(6),
        const Hint('Attach a screenshot of your JazzCash / Easypaisa QR or payment link. Leave it empty until you have one.'),
      ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Cols.even([details, tariff], breakpoint: 760),
      const VGap(16),
      payQr,
    ]);
  }
}

// ------------------------------------------------------------------ staff

class StaffPanel extends StatefulWidget {
  const StaffPanel({super.key});
  @override
  State<StaffPanel> createState() => _StaffPanelState();
}

class _StaffPanelState extends State<StaffPanel> {
  @override
  Widget build(BuildContext context) {
    const roles = ['doctor', 'reception', 'nurse', 'lhv'];
    const areas = ['queue', 'appts', 'reg', 'visit', 'maternity', 'ward', 'surgery', 'dispensary', 'desk'];
    final accs = auth.accounts;
    final people = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('People', info: 'staff'),
        for (var i = 0; i < accs.length; i++)
          LineItem(
            first: i == 0,
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(accs[i].name, style: ts(w: w6)),
                    if (auth.current?.id == accs[i].id) Pill('You'),
                    if (accs[i].admin) Pill('Admin', bg: C.accl, fg: C.acc),
                  ]),
                  Text('@${accs[i].username} · ${kAuthRoleLabel[accs[i].role] ?? accs[i].role}', style: ts(size: 12, color: C.faint)),
                ]),
              ),
              SizedBox(
                width: 104,
                child: CheckRow(
                  value: accs[i].active,
                  label: 'Active',
                  onChanged: auth.current?.id == accs[i].id ? null : (v) => auth.setActive(accs[i].id, v),
                ),
              ),
              Btn('Edit', sm: true, onTap: () => _UserDialog(account: accs[i]).show(context)),
            ]),
          ),
        const VGap(12),
        Btn('Add user', pri: true, onTap: () => _UserDialog().show(context)),
        const VGap(8),
        const Hint('Each person signs in with their own username and password, then unlocks with a 4-digit PIN. The doctor controls roles and can disable accounts.'),
      ]),
    );
    final access = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('What each role can open', info: 'staff'),
        AppTable(
          dense: true,
          minWidth: 420,
          cols: [const TCol('', flex: 1.6), for (final r in roles) TCol(kRoleName[r]!.split(' ').first, flex: 1)],
          rows: [for (final a in areas) TRow([Text(kScreenName[a]!), for (final r in roles) kRoleScreens[r]!.contains(a) ? const Text('✓') : const Hint('-')])],
        ),
        const VGap(8),
        const Hint('Prescribing: doctor, and LHV within the protocol list with co-sign. Approving medicines and reports: doctor only.'),
      ]),
    );
    return Cols([ColW(people), ColW(access, flex: 1.3)], breakpoint: 860);
  }
}

/// Add a new user or edit an existing one. [account] == null means "add new".
class _UserDialog extends StatefulWidget {
  final Account? account;
  const _UserDialog({this.account});

  Future<void> show(BuildContext context) => showDialog<void>(context: context, builder: (_) => this);

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.account?.name ?? '');
  late final TextEditingController _username = TextEditingController(text: widget.account?.username ?? '');
  final _password = TextEditingController();
  final _pin = TextEditingController();
  late String _role = widget.account?.role ?? 'reception';
  late bool _admin = widget.account?.admin ?? false;
  late bool _active = widget.account?.active ?? true;
  String? _err;

  bool get _isEdit => widget.account != null;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final a = widget.account;
    if (a == null) {
      final e = await auth.addUser(name: _name.text, username: _username.text, password: _password.text, pin: _pin.text, role: _role);
      if (e != null) {
        setState(() => _err = e);
        return;
      }
    } else {
      final pw = _password.text;
      final pin = _pin.text;
      if (pw.isNotEmpty && pw.length < 6) {
        setState(() => _err = 'Password must be at least 6 characters. Leave it blank to keep the current one.');
        return;
      }
      if (pin.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(pin)) {
        setState(() => _err = 'PIN must be exactly 4 digits. Leave it blank to keep the current one.');
        return;
      }
      await auth.rename(a.id, _name.text);
      await auth.setRole(a.id, _role);
      await auth.setAdmin(a.id, _admin);
      await auth.setActive(a.id, _active);
      if (pw.isNotEmpty) await auth.resetPassword(a.id, pw);
      if (pin.isNotEmpty) await auth.resetPin(a.id, pin);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    app.toast(_isEdit ? 'Saved' : 'User added');
  }

  Future<void> _delete() async {
    final a = widget.account;
    if (a == null) return;
    final ok = await confirmBox(context, 'Delete this account?', '${a.name} will no longer be able to sign in.', yes: 'Delete');
    if (!ok) return;
    await auth.deleteUser(a.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    app.toast('Account removed');
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_isEdit ? 'Edit user' : 'Add user', style: ts(size: 16, w: w65)),
              const VGap(14),
              Lbl('Full name', top: 0),
              Field(_name, hint: 'e.g. Ali Khan'),
              if (!_isEdit) ...[
                Lbl('Username'),
                Field(_username, hint: 'lowercase, e.g. reception'),
              ],
              Lbl('Role'),
              Drop(value: _role, items: kAuthRoles, labels: kAuthRoles.map((r) => kAuthRoleLabel[r]!).toList(), onChanged: (v) => setState(() => _role = v)),
              if (_isEdit) ...[
                const VGap(8),
                CheckRow(value: _admin, label: 'Administrator (can manage users)', onChanged: (v) => setState(() => _admin = v)),
                CheckRow(value: _active, label: 'Active (can sign in)', onChanged: auth.current?.id == widget.account?.id ? null : (v) => setState(() => _active = v)),
              ],
              Lbl(_isEdit ? 'New password (leave blank to keep)' : 'Password'),
              Field(_password, hint: 'At least 6 characters'),
              Lbl(_isEdit ? 'New PIN (leave blank to keep)' : '4-digit PIN (optional)'),
              Field(_pin, hint: '1234', keyboard: TextInputType.number, formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)]),
              if (_err != null) ...[
                const VGap(10),
                Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: C.redl, borderRadius: BorderRadius.circular(8)), child: Text(_err!, style: ts(size: 12.5, color: C.red))),
              ],
              const VGap(16),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (_isEdit && auth.current?.id != widget.account?.id) Btn('Delete', sm: true, onTap: _delete),
                const HGap(8),
                Btn('Cancel', sm: true, onTap: () => Navigator.of(context).pop()),
                const HGap(8),
                Btn(_isEdit ? 'Save' : 'Add user', pri: true, sm: true, onTap: _save),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ data and backup

class SysPanel extends StatefulWidget {
  const SysPanel({super.key});
  @override
  State<SysPanel> createState() => _SysPanelState();
}

class _SysPanelState extends State<SysPanel> with FormCtls<SysPanel> {
  List<Map<String, String>> backups = [];
  bool showRestore = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await app.listBackups();
    if (mounted) setState(() => backups = l);
  }

  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Data and backup', info: 'backup'),
        Tot('Storage', 'On this device'),
        Tot('Cloud sync', app.cloudUrl.isEmpty ? 'Not configured' : 'Configured'),
        Tot('Last backup', app.lastBk.isEmpty ? 'Not yet' : app.lastBk),
        const VGap(10),
        Wrap(spacing: 10, runSpacing: 8, children: [
          Btn('Back up now', pri: true, onTap: () async {
            await app.backupNow();
            _load();
          }),
          Btn('Export all data', onTap: () async {
            app.addAudit('Exported all data');
            final msg = await saveTextFile('clinic-data.json', app.exportAllJson(), 'application/json');
            app.toast(msg);
            app.touch();
          }),
          Btn('Export FHIR (structured)', onTap: () async {
            app.addAudit('Exported FHIR data');
            final msg = await saveTextFile('clinic-fhir.json', app.exportFhir(), 'application/json');
            app.toast(msg);
            app.touch();
          }),
          Btn(showRestore ? 'Hide restore' : 'Restore from a backup', onTap: () => setState(() => showRestore = !showRestore)),
        ]),
        const VGap(8),
        const Hint('Everything is saved on this device automatically. Cloud sync is optional — it keeps an encrypted copy in your own free storage so you can restore on another device.'),
        const VGap(14),
        const H('Cloud sync', info: 'backup'),
        const VGap(6),
        BField(key: const ValueKey('cloud-url'), value: app.cloudUrl, hint: 'Worker URL, e.g. https://clinic-sync.name.workers.dev', onChanged: (v) {
          app.cloudUrl = v;
          app.touch();
        }),
        const VGap(8),
        BField(key: const ValueKey('cloud-secret'), value: app.cloudSecret, hint: 'Shared secret', onChanged: (v) {
          app.cloudSecret = v;
          app.crypto.setSharedSecret(v);
          app.touch();
        }),
        CheckRow(value: app.cloudAuto, label: 'Auto-sync after changes', onChanged: (v) {
          app.cloudAuto = v;
          app.touch();
        }),
        const VGap(8),
        Wrap(spacing: 10, runSpacing: 8, children: [
          Btn('Back up to cloud', onTap: () async {
            final r = await CloudSync.backup();
            app.toast(r);
          }),
          Btn('Sync with cloud', onTap: () async {
            final r = await CloudSync.syncNow();
            app.toast(r);
            _load();
          }),
          Btn('Restore from cloud', onTap: () async {
            final ok = await confirmBox(context, 'Restore from cloud?', 'This replaces everything on this device with the latest cloud backup.', yes: 'Restore');
            if (!ok) return;
            final r = await CloudSync.restore();
            app.toast(r);
            _load();
          }),
        ]),
        const Hint('Deploy the free Worker in cloud/worker.js on Cloudflare, then paste its URL and secret here. The data is AES-encrypted before it leaves the device.'),
        if (showRestore) ...[
          const Lbl('Paste the exported backup text here', top: 16),
          Field(ctl('rs'), lines: 4, hint: '{ "patients": [ ... ] }'),
          const VGap(10),
          Btn('Restore', onTap: () async {
            final ok = await confirmBox(context, 'Replace all data?', 'This replaces everything on this device with the pasted backup. Back up first if you are unsure.', yes: 'Restore');
            if (!ok) return;
            final err = await app.restoreFromText(val('rs'));
            app.toast(err ?? 'Backup restored');
          }),
        ],
        if (backups.isNotEmpty) ...[
          const VGap(14),
          const H('Backups kept on this device', info: 'backup'),
          for (final b in backups)
            LineItem(
              child: Row(children: [
                Expanded(child: Text(b['at'] ?? '')),
                Btn('Restore', sm: true, onTap: () async {
                  final ok = await confirmBox(context, 'Restore this backup?', 'This replaces the current data with the backup from ${b['at']}.', yes: 'Restore');
                  if (!ok) return;
                  final err = await app.restoreFromText(b['json'] ?? '');
                  app.toast(err ?? 'Backup restored');
                }),
              ]),
            ),
        ],
        const VGap(18),
        const H('Version', info: 'backup'),
        LineItem(
          first: true,
          child: Row(children: [
            Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: 'Clinic EMR', style: ts(w: w65)), TextSpan(text: '  v$kAppVersion')]))),
            Pill('Latest', bg: C.accl, fg: C.acc),
          ]),
        ),
        const VGap(8),
        Btn('Change log', sm: true, onTap: () => _showChangelog(context)),
        const Hint('Updates apply automatically when you install a new version.'),
        const VGap(18),
        const H('Demo data'),
        Wrap(spacing: 10, runSpacing: 8, children: [
          Btn('Load demo clinic', onTap: () async {
            final ok = await confirmBox(context, 'Load the demo clinic?', 'This replaces the current records with the sample clinic.', yes: 'Load demo');
            if (ok) app.loadDemo();
          }),
          Btn('Start a fresh clinic', onTap: () async {
            final ok = await confirmBox(context, 'Start fresh?', 'This removes all patients, appointments, admissions, bills and saved reports on this device. Medicines, stock and settings are kept. Export your data first if you may need it.', yes: 'Clear everything');
            if (ok) app.startFresh();
          }),
          Btn('Wipe everything (incl. stock)', onTap: () async {
            final ok = await confirmBox(context, 'Wipe ALL data?', 'This removes every patient, appointment, admission, bill, report and all dispensary stock on this device, and replaces the cloud backup so the old records are not synced back. The clinic profile, tariff, accounts and settings are kept. Export a backup first if you may need the records.', yes: 'Wipe everything');
            if (ok) await app.wipeAll();
          }),
        ]),
      ]),
    );
    final log = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Activity log', info: 'backup'),
        if (app.audit.isEmpty) const Hint('Nothing recorded yet. Approve a medicine, run a merge or export a report to see entries.'),
        for (final x in app.audit.take(14)) LineItem(child: Hint(x)),
      ]),
    );
    return Cols.even([left, log], breakpoint: 760);
  }
}

Future<void> _showChangelog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Change log', style: ts(size: 16, w: w65))),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(ctx).pop()),
            ]),
            const VGap(6),
            Flexible(
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final e in kChangelog) ...[
                    Text('v${e.version}', style: ts(size: 14, w: w65)),
                    Text(e.date, style: ts(size: 12, color: C.mute)),
                    const VGap(6),
                    for (final n in e.notes) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $n', style: ts(size: 13, height: 1.4))),
                    const VGap(12),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      ),
    ),
  );
}
