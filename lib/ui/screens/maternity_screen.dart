import 'package:flutter/material.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/constants.dart';
import '../../data/models.dart';
import '../widgets.dart';
import 'common.dart';

Widget _lf(String label, Widget f, {String? info}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Lbl(label, info: info), f]);

Widget maternityScreen(BuildContext context) {
  final p = app.curPatient;
  if (p == null) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const SectionHead('Maternity'), needPatient()]);
  return MaternityPanel(key: ValueKey('mat-${p.id}'), p: p);
}

class MaternityPanel extends StatefulWidget {
  final Patient p;
  const MaternityPanel({super.key, required this.p});
  @override
  State<MaternityPanel> createState() => _MaternityPanelState();
}

class _MaternityPanelState extends State<MaternityPanel> with FormCtls<MaternityPanel> {
  final Set<int> danger = {};
  String lmp = '';
  String aPr = '-', dMode = 'Spontaneous vaginal delivery', dTear = 'None', dSex = '-', dTime = nowT();
  String nWhen = 'Within 24 hours', nBl = 'Normal', nFd = 'Exclusive';
  bool aTt = false, aIfa = false, dOx = false, dPl = false;
  late String fpMethod = widget.p.mat.fp.method;
  late bool fpCn = widget.p.mat.fp.cn;
  late String fpFu = widget.p.mat.fp.fu;

  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  List<String> _dangerList() => [for (final i in danger.toList()..sort()) kDanger[i]];
  Widget _dangerBoxes() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Lbl('Danger signs', info: 'danger'),
        for (var i = 0; i < kDanger.length; i++) CheckRow(value: danger.contains(i), label: kDanger[i], onChanged: (v) => setState(() => v ? danger.add(i) : danger.remove(i))),
      ]);

  double? _n(String k) => parseDouble(val(k));

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    const tabs = [['anc', 'Antenatal'], ['del', 'Delivery'], ['pnc', 'Postnatal'], ['fp', 'Family planning'], ['chk', 'General checkup']];
    Widget body;
    switch (app.mt) {
      case 'del':
        body = _del(p);
        break;
      case 'pnc':
        body = _pnc(p);
        break;
      case 'fp':
        body = _fp(p);
        break;
      case 'chk':
        body = _chk(p);
        break;
      default:
        body = _anc(p);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PatientBanner(p),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 8, children: [
          Seg(items: tabs, value: app.mt, onChanged: (k) {
            app.mt = k;
            app.touch();
          }),
          Row(mainAxisSize: MainAxisSize.min, children: [Hint('${app.role == 'lhv' ? 'LHV workspace' : 'Maternity'} · access rules '), const InfoIcon('lhvAccess')]),
        ]),
      ),
      body,
    ]);
  }

  // ---- antenatal
  Widget _anc(Patient p) {
    final m = p.mat;
    if (m.lmp.isEmpty) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const H('Antenatal booking', info: 'booking'),
            const Lbl('First day of last menstrual period', info: 'edd', top: 0),
            DateField(value: lmp, onChanged: (v) => setState(() => lmp = v)),
            const VGap(6),
            const Hint('The expected delivery date is calculated for you.'),
            const VGap(14),
            Btn('Start booking', pri: true, onTap: () => app.ancBook(p, lmp)),
          ]),
        ),
      );
    }
    final edd = addDays(m.lmp, 280);
    final wk = (dayDiff(m.lmp, today()) / 7).floor();
    final risky = m.anc.any((a) => (a.sys ?? 0) >= 140 || (a.dia ?? 0) >= 90 || a.danger.isNotEmpty);
    final left = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Pregnancy', info: 'anc'),
        Tot('LMP', m.lmp),
        Tot('', edd, boldValue: true, labelWidget: Row(mainAxisSize: MainAxisSize.min, children: [Text('Expected delivery ', style: ts()), const InfoIcon('edd')])),
        Tot('Gestation today', '$wk weeks', boldValue: true),
        if (risky) Warn(Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [Text('Danger sign or high BP recorded. Call the doctor and consider referral. ', style: ts(size: 13, color: C.red)), const InfoIcon('danger')])),
        const VGap(20),
        Text('Visits', style: ts(size: 15, w: w65)),
        const VGap(6),
        if (m.anc.isEmpty)
          const Hint('No visits yet.')
        else
          AppTable(
            dense: true,
            minWidth: 420,
            cols: const [TCol('Date', flex: 1.6), TCol('Wk', width: 36), TCol('BP', flex: 1.2), TCol('Wt', width: 44), TCol('FHR', width: 44), TCol('By', flex: 1)],
            rows: [for (final a in m.anc) TRow([Text(a.date), Text('${a.wk}'), Text('${a.sys == null ? '-' : fmtNum(a.sys)}/${a.dia == null ? '-' : fmtNum(a.dia)}'), Text(a.wt == null ? '-' : fmtNum(a.wt)), Text(a.fhr == null ? '-' : fmtNum(a.fhr)), Text(a.by)])],
          ),
      ]),
    );
    Widget nf(String k, String label, {bool dec = true}) => _lf(label, Field(ctl(k), keyboard: dec ? kNumKb : TextInputType.number, formatters: dec ? kNumFmt : kIntFmt), info: 'anc');
    final form = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('New antenatal visit', info: 'anc'),
        Cols.even([nf('sys', 'BP systolic', dec: false), nf('dia', 'BP diastolic', dec: false)], gap: 14, breakpoint: 0),
        Cols.even([nf('wt', 'Weight (kg)'), nf('fh', 'Fundal height (cm)')], gap: 14, breakpoint: 0),
        Cols.even([nf('fhr', 'Fetal heart (/min)', dec: false), nf('hb', 'Haemoglobin (g/dL)')], gap: 14, breakpoint: 0),
        Cols.even([_lf('Urine protein', Drop(value: aPr, items: const ['-', 'Negative', 'Trace', '1+', '2+ or more'], onChanged: (v) => setState(() => aPr = v)), info: 'anc'), const SizedBox()], gap: 14, breakpoint: 0),
        const VGap(8),
        CheckRow(value: aTt, label: 'Tetanus toxoid given', onChanged: (v) => setState(() => aTt = v)),
        CheckRow(value: aIfa, label: 'Iron and folic acid given', onChanged: (v) => setState(() => aIfa = v)),
        const VGap(6),
        _dangerBoxes(),
        const Lbl('Notes', info: 'anc'),
        Field(ctl('note'), lines: 3),
        const VGap(14),
        Btn('Save visit', pri: true, onTap: () {
          app.ancSave(p, AncVisit(date: today(), wk: wk, sys: _n('sys'), dia: _n('dia'), wt: _n('wt'), fh: _n('fh'), fhr: _n('fhr'), hb: _n('hb'), pr: aPr, tt: aTt, ifa: aIfa, danger: _dangerList(), note: val('note'), by: app.who));
          clearCtl(['sys', 'dia', 'wt', 'fh', 'fhr', 'hb', 'note']);
          setState(() {
            danger.clear();
            aTt = false;
            aIfa = false;
            aPr = '-';
          });
        }),
      ]),
    );
    return Cols([ColW(left, flex: 1), ColW(form, flex: 1.2)], breakpoint: 860);
  }

  // ---- delivery
  Widget _del(Patient p) {
    final m = p.mat;
    final d = m.del;
    final badFhr = m.obs.any((o) => o.fhr != null && (o.fhr! < 110 || o.fhr! > 160));
    final obs = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Labour observations', info: 'partograph'),
        Cols.even([
          _lf('Cervix (cm)', Field(ctl('cx'), keyboard: kNumKb, formatters: kNumFmt), info: 'partograph'),
          _lf('FHR', Field(ctl('ofhr'), keyboard: TextInputType.number, formatters: kIntFmt), info: 'partograph'),
          _lf('Contractions /10 min', Field(ctl('ctx'), keyboard: TextInputType.number, formatters: kIntFmt), info: 'partograph'),
          _lf('BP', Field(ctl('obp'), hint: '120/80'), info: 'partograph'),
        ], gap: 10, breakpoint: 520),
        const VGap(12),
        Btn('Add observation', onTap: () {
          app.obsAdd(p, LabourObs(t: nowT(), cx: val('cx').isEmpty ? '-' : val('cx'), fhr: int.tryParse(val('ofhr')), ctx: val('ctx').isEmpty ? '-' : val('ctx'), bp: val('obp').isEmpty ? '-' : val('obp')));
          clearCtl(['cx', 'ofhr', 'ctx', 'obp']);
        }),
        if (m.obs.isNotEmpty) ...[
          const VGap(12),
          AppTable(dense: true, minWidth: 360, cols: const [TCol('Time'), TCol('Cx'), TCol('FHR'), TCol('Ctx'), TCol('BP')], rows: [for (final o in m.obs) TRow([Text(o.t), Text(o.cx), Text(o.fhr?.toString() ?? ''), Text(o.ctx), Text(o.bp)])]),
        ],
        if (badFhr) warnText('Abnormal fetal heart rate recorded. Call the doctor.'),
      ]),
    );
    final rec = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Delivery record', info: 'delrec'),
        if (d.saved) ...[
          noteText('Delivery recorded at ${d.time} by ${d.by}: ${d.mode}, baby ${d.sex.isEmpty ? '-' : d.sex} ${d.bw.isEmpty ? '-' : d.bw} kg, Apgar ${d.a1.isEmpty ? '-' : d.a1}/${d.a5.isEmpty ? '-' : d.a5}. Birth notification is prepared from this record.'),
          if (d.bl > 500) warnText('Blood loss over 500 mL. Call the doctor.'),
        ],
        Cols.even([
          _lf('Mode', Drop(value: dMode, items: const ['Spontaneous vaginal delivery', 'Assisted vaginal delivery', 'Transferred for caesarean'], onChanged: (v) => setState(() => dMode = v)), info: 'delrec'),
          _lf('Time', TimeField(value: dTime, onChanged: (v) => setState(() => dTime = v)), info: 'delrec'),
        ], gap: 14, breakpoint: 0),
        Cols.even([
          _lf('Blood loss (mL)', Field(ctl('bl'), keyboard: kNumKb, formatters: kNumFmt), info: 'delrec'),
          _lf('Perineal tear', Drop(value: dTear, items: const ['None', '1st degree', '2nd degree', '3rd or 4th degree'], onChanged: (v) => setState(() => dTear = v)), info: 'delrec'),
        ], gap: 14, breakpoint: 0),
        Cols.even([
          _lf('Baby sex', Drop(value: dSex, items: const ['-', 'Girl', 'Boy'], onChanged: (v) => setState(() => dSex = v)), info: 'newborn'),
          _lf('Birth weight (kg)', Field(ctl('bw'), keyboard: kNumKb, formatters: kNumFmt), info: 'newborn'),
        ], gap: 14, breakpoint: 0),
        Cols.even([
          _lf('Apgar 1 min', Field(ctl('a1'), keyboard: TextInputType.number, formatters: kIntFmt), info: 'newborn'),
          _lf('Apgar 5 min', Field(ctl('a5'), keyboard: TextInputType.number, formatters: kIntFmt), info: 'newborn'),
        ], gap: 14, breakpoint: 0),
        const VGap(8),
        CheckRow(value: dOx, label: 'Oxytocin given after birth', onChanged: (v) => setState(() => dOx = v), trailing: const InfoIcon('third')),
        CheckRow(value: dPl, label: 'Placenta complete', onChanged: (v) => setState(() => dPl = v)),
        const Lbl('Notes', info: 'delrec'),
        Field(ctl('dnote'), lines: 3),
        const VGap(14),
        Btn('Save delivery', pri: true, onTap: () => app.delSave(p, DeliveryRec(saved: true, mode: dMode, time: dTime, bl: _n('bl') ?? 0, tear: dTear, sex: dSex, bw: val('bw'), a1: val('a1'), a5: val('a5'), ox: dOx, pl: dPl, note: val('dnote'), by: app.who))),
      ]),
    );
    return Cols.even([obs, rec], breakpoint: 860);
  }

  // ---- postnatal
  Widget _pnc(Patient p) {
    final m = p.mat;
    final list = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Postnatal visits', info: 'pnc'),
        if (m.pnc.isEmpty)
          const Hint('No visits yet.')
        else
          AppTable(
            dense: true,
            minWidth: 440,
            cols: const [TCol('Date', flex: 1.5), TCol('Timing', flex: 1.6), TCol('BP'), TCol('Bleeding', flex: 1.2), TCol('Feeding', flex: 1.2), TCol('By')],
            rows: [for (final a in m.pnc) TRow([Text(a.date), Text(a.when), Text(a.bp.isEmpty ? '-' : a.bp), Text(a.bl), Text(a.fd), Text(a.by)])],
          ),
      ]),
    );
    final form = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('New postnatal visit', info: 'pnc'),
        Cols.even([
          _lf('Timing', Drop(value: nWhen, items: const ['Within 24 hours', 'Day 3', 'Day 7 to 14', '6 weeks'], onChanged: (v) => setState(() => nWhen = v)), info: 'pnc'),
          _lf('BP', Field(ctl('nbp'), hint: '120/80'), info: 'pnc'),
        ], gap: 14, breakpoint: 0),
        Cols.even([
          _lf('Bleeding', Drop(value: nBl, items: const ['Normal', 'Heavy', 'Foul smelling'], onChanged: (v) => setState(() => nBl = v)), info: 'pnc'),
          _lf('Breastfeeding', Drop(value: nFd, items: const ['Exclusive', 'Mixed', 'Not feeding'], onChanged: (v) => setState(() => nFd = v)), info: 'pnc'),
        ], gap: 14, breakpoint: 0),
        Cols.even([_lf('Baby weight (kg)', Field(ctl('nbw'), keyboard: kNumKb, formatters: kNumFmt), info: 'pnc'), const SizedBox()], gap: 14, breakpoint: 0),
        const VGap(8),
        _dangerBoxes(),
        const VGap(14),
        Btn('Save visit', pri: true, onTap: () {
          app.pncSave(p, PncVisit(date: today(), when: nWhen, bp: val('nbp'), bl: nBl, fd: nFd, bw: val('nbw'), danger: _dangerList(), by: app.who));
          clearCtl(['nbp', 'nbw']);
          setState(danger.clear);
        }),
      ]),
    );
    return Cols.even([list, form], breakpoint: 860);
  }

  // ---- family planning
  Widget _fp(Patient p) {
    final f = p.mat.fp;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('Family planning', info: 'fp'),
          Chips([for (final x in kFpMethods) TagChip(x, on: fpMethod == x, onTap: () => setState(() => fpMethod = x))]),
          const VGap(8),
          CheckRow(value: fpCn, label: 'Counselled on options, side effects and return signs', onChanged: (v) => setState(() => fpCn = v)),
          Cols.even([
            _lf('Batch number (if given)', Field(ctl('fbatch', f.batch)), info: 'fp'),
            _lf('Follow-up date', DateField(value: fpFu, onChanged: (v) => setState(() => fpFu = v)), info: 'fp'),
          ], gap: 14, breakpoint: 0),
          const VGap(14),
          Btn('Save', pri: true, onTap: () => app.fpSave(p, FpRec(saved: true, cn: fpCn, method: fpMethod, batch: val('fbatch'), fu: fpFu, by: app.who))),
          if (f.saved) noteText('Saved: ${f.method.isEmpty ? '-' : f.method}${f.fu.isNotEmpty ? ', follow-up ${f.fu}' : ''} (${f.by}).'),
        ]),
      ),
    );
  }

  // ---- general checkup
  Widget _chk(Patient p) {
    final c = p.mat.chk;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('General checkup', info: 'chk'),
          const Lbl('Complaint', info: 'chk', top: 0),
          Field(ctl('ccc', c.cc)),
          Cols.even([
            _lf('BP', Field(ctl('cbp', c.bp)), info: 'chk'),
            _lf('Pulse', Field(ctl('cpu', c.pu)), info: 'chk'),
            _lf('Temp (°C)', Field(ctl('ctp', c.tp)), info: 'chk'),
          ], gap: 12, breakpoint: 0),
          const Lbl('Findings', info: 'chk'),
          Field(ctl('cfd', c.fd), lines: 3),
          const VGap(14),
          Wrap(spacing: 10, runSpacing: 8, children: [
            Btn('Save', onTap: () => app.chkSave(p, ChkRec(cc: val('ccc'), bp: val('cbp'), pu: val('cpu'), tp: val('ctp'), fd: val('cfd'), sent: false, by: app.who))),
            Btn('Send to doctor', pri: true, onTap: () => app.chkSave(p, ChkRec(cc: val('ccc'), bp: val('cbp'), pu: val('cpu'), tp: val('ctp'), fd: val('cfd'), sent: true, by: app.who))),
          ]),
          if (c.sent) noteText('Sent to the doctor by ${c.by}. The doctor reviews and prescribes.'),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ surgery

class SurgeryScreen extends StatefulWidget {
  const SurgeryScreen({super.key});
  @override
  State<SurgeryScreen> createState() => _SurgeryScreenState();
}

class _SurgeryScreenState extends State<SurgeryScreen> with FormCtls<SurgeryScreen> {
  String pid = '';
  String proc = 'Caesarean section (lower segment)';
  bool cn = false, bl = false;
  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final P = app.patients;
    if (pid.isEmpty && P.isNotEmpty) pid = '${app.cur ?? P.first.id}';
    final book = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Book operation', info: 'ops'),
        const Lbl('Patient', info: 'ops', top: 0),
        Drop(value: pid, items: [for (final p in P) '${p.id}'], labels: [for (final p in P) p.displayName], onChanged: (v) => setState(() => pid = v)),
        const Lbl('Procedure', info: 'ops'),
        Drop(value: proc, items: const ['Caesarean section (lower segment)', 'Other gynaecological surgery'], onChanged: (v) => setState(() => proc = v)),
        const Lbl('Surgeon', info: 'ops'),
        Field(ctl('su'), hint: 'Name'),
        const Lbl('Anaesthetist', info: 'ops'),
        Field(ctl('an'), hint: 'Name'),
        const VGap(12),
        CheckRow(value: cn, label: 'Written consent taken', onChanged: (v) => setState(() => cn = v), trailing: const InfoIcon('consentOp')),
        CheckRow(value: bl, label: 'Blood group known and blood arrangement confirmed', onChanged: (v) => setState(() => bl = v)),
        const VGap(14),
        Btn('Add to list', pri: true, onTap: () {
          final p = app.patientById(int.tryParse(pid));
          if (p == null) {
            app.toast('Choose a patient');
            return;
          }
          app.opAdd(Op(pn: p.displayName, pr: proc, su: val('su'), an: val('an'), cn: cn, bl: bl));
          clearCtl(['su', 'an']);
          setState(() {
            cn = false;
            bl = false;
          });
        }),
      ]),
    );
    final list = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Today', info: 'safesurg'),
        if (app.ops.isEmpty)
          const EmptyBox('No operations listed.')
        else
          for (var i = 0; i < app.ops.length; i++)
            LineItem(
              first: i == 0,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(app.ops[i].pn, style: ts(w: w65)),
                  Text(app.ops[i].pr),
                  Hint('${app.ops[i].su.isEmpty ? '-' : app.ops[i].su} / ${app.ops[i].an.isEmpty ? '-' : app.ops[i].an}'),
                  if (app.ops[i].cn) Pill('Consent: Yes', bg: C.accl, fg: C.acc) else const Inc('Consent not recorded'),
                ]),
                const VGap(4),
                Wrap(spacing: 16, children: [
                  for (var j = 0; j < 3; j++)
                    SizedBox(
                      width: 120,
                      child: CheckRow(value: app.ops[i].ck[j], label: const ['Sign in', 'Time out', 'Sign out'][j], onChanged: (v) {
                        app.ops[i].ck[j] = v;
                        app.touch();
                      }),
                    ),
                ]),
              ]),
            ),
      ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionHead('Surgery', sub: 'Operation list for the gynaecologist and anaesthetist', info: 'ops'),
      Cols([ColW(book), ColW(list, flex: 1.2)], breakpoint: 860),
    ]);
  }
}
