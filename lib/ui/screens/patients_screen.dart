import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/constants.dart';
import '../../data/models.dart';
import '../../print/paper.dart';
import '../../print/print_service.dart';
import '../attachment_panel.dart';
import '../widgets.dart';
import 'common.dart';

Widget patientsScreen(BuildContext context) {
  final tabs = <List<String>>[
    ['new', app.edit != null ? 'Edit record' : 'New patient'],
    ['list', 'All patients'],
    if (app.cur != null) ['profile', 'Profile'],
    ['merge', 'Merge duplicates'],
  ];
  if (app.pt == 'profile' && app.curPatient == null) app.pt = 'list';
  Widget body;
  switch (app.pt) {
    case 'new':
      body = RegForm_(key: ValueKey('reg-${app.edit}'));
      break;
    case 'merge':
      body = MergePanel();
      break;
    case 'profile':
      body = ProfilePanel(key: ValueKey('prof-${app.cur}'));
      break;
    default:
      body = PatientList();
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const SectionHead('Patients'),
    Align(
      alignment: Alignment.centerLeft,
      child: Seg(items: tabs, value: app.pt, onChanged: (k) {
        app.pt = k;
        if (k != 'merge') app.mg = null;
        app.touch();
      }),
    ),
    const VGap(16),
    body,
  ]);
}

// ------------------------------------------------------------------ list

class PatientList extends StatelessWidget {
  const PatientList({super.key});
  @override
  Widget build(BuildContext context) {
    final q = app.lq.toLowerCase();
    final list = app.patients.where((p) => q.isEmpty || ('${p.displayName}${p.mr}${p.phone}${p.phones2.join(' ')}${p.cnic}').toLowerCase().contains(q)).toList();
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          const H('Records', info: 'find'),
          SizedBox(width: 340, child: BField(value: app.lq, hint: 'Search name, phone, CNIC or MR number', onChanged: (v) {
            app.lq = v;
            app.touch();
          })),
        ]),
        if (list.isEmpty)
          const Hint('No match')
        else
          AppTable(
            minWidth: 600,
            cols: const [TCol('Patient', flex: 3), TCol('MR no.', flex: 1.4), TCol('Age', width: 60), TCol('Phone', flex: 1.8), TCol('Visits', width: 52), TCol('', width: 110, right: true)],
            rows: [
              for (final p in list)
                TRow([
                  Text(p.displayName),
                  Text(p.mr),
                  Text(p.ageText),
                  Text('${p.phone.isEmpty ? '-' : p.phone}${p.phones2.isNotEmpty ? '  +${p.phones2.length}' : ''}'),
                  Text('${1 + p.hist.length}'),
                  Btn('Start visit', sm: true, onTap: () => app.startVisit(p.id, 'consult')),
                ], onTap: () => app.openProfile(p.id)),
            ],
          ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ registration

class RegForm_ extends StatefulWidget {
  const RegForm_({super.key});
  @override
  State<RegForm_> createState() => _RegFormState();
}

class _RegFormState extends State<RegForm_> with FormCtls<RegForm_> {
  String sex = '', city = 'Multan', visit = 'New';
  bool consent = false;
  bool dobMode = false;
  bool _saved = false;
  String find = '';
  Patient? get ep => app.patientById(app.edit);

  @override
  void initState() {
    super.initState();
    final p = ep;
    if (p != null) {
      ctl('name', p.name);
      ctl('father', p.father);
      ctl('age', p.age?.toString() ?? '');
      ctl('dob', p.dob);
      dobMode = p.dob.isNotEmpty;
      ctl('cnic', p.cnic);
      ctl('guard', p.guard);
      ctl('phone', p.phone);
      ctl('all', p.allergies.isNotEmpty ? p.allergies.join(', ') : (p.allRec ? 'None known' : ''));
      ctl('chr', p.chronic.join(', '));
      ctl('emg', p.emg);
      sex = p.sex;
      city = p.city;
      visit = p.visit.isEmpty ? 'New' : p.visit;
      consent = p.consent;
    } else {
      // Restore a draft typed before the screen locked.
      final d = regDraft;
      if (d != null) {
        ctl('name', d.name);
        ctl('father', d.father);
        ctl('age', d.age?.toString() ?? '');
        ctl('dob', d.dob);
        dobMode = d.dob.isNotEmpty;
        ctl('cnic', d.cnic);
        ctl('guard', d.guard);
        ctl('phone', d.phone);
        ctl('all', d.allergies);
        ctl('chr', d.chronic);
        ctl('emg', d.emg);
        sex = d.sex;
        if (d.city.isNotEmpty) city = d.city;
        visit = d.visit;
        consent = d.consent;
      }
    }
  }

  @override
  void dispose() {
    if (!_saved) regDraft = _form();
    disposeCtls();
    super.dispose();
  }

  void _cnic(String v) {
    final f = cnicFmt(v);
    final c = ctl('cnic');
    if (f != c.text) c.value = TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
    setState(() {});
  }

  RegForm _form() => RegForm(
        name: val('name'),
        father: val('father'),
        sex: sex,
        age: dobMode ? ageFromDob(val('dob')) : int.tryParse(val('age')),
        dob: dobMode ? val('dob') : '',
        cnic: val('cnic'),
        guard: val('guard'),
        phone: val('phone'),
        city: city,
        visit: visit,
        allergies: val('all'),
        chronic: val('chr'),
        emg: val('emg'),
        consent: consent,
      );

  @override
  Widget build(BuildContext context) {
    final edit = ep;
    if (!_saved) regDraft = _form(); // keep the draft current across lock/unlock
    final age = dobMode ? ageFromDob(val('dob')) : int.tryParse(val('age'));
    final f = _form();
    final ex = app.expectedList(name: f.name, father: f.father, sex: f.sex, age: f.age, cnic: f.cnic, guard: f.guard, phone: f.phone, city: f.city, allRec: f.allergies.isNotEmpty, consent: f.consent);
    final ok = ex.where((x) => x.ok).length;
    final dup = app.findDuplicate(excludeId: app.edit, cnic: f.cnic, phone: f.phone);
    final ph = digits(val('phone'));
    final family = ph.length >= 11 ? app.patients.where((p) => digits(p.phone) == ph || p.phones2.any((x) => digits(x) == ph)).toList() : <Patient>[];
    final personExists = val('cnic').length >= 15 && app.patients.any((p) => p.cnic == val('cnic'));
    // Decide new vs follow-up automatically (no asking).
    final statusLabel = personExists ? 'Existing patient · follow-up' : (family.isNotEmpty ? 'New person · family on file' : 'New patient');
    visit = personExists ? 'Follow-up' : 'New';
    final q = find.trim().toLowerCase();
    final hit = q.isEmpty ? <Patient>[] : app.patients.where((p) => ('${p.name}${p.mr}${p.cnic}${p.phone}').toLowerCase().contains(q)).toList();

    final left = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(edit != null ? 'Complete record' : 'Register patient', style: ts(size: 17, w: w65)),
      const VGap(2),
      Text('Add as much as you have. Nothing here is required to save; the checklist shows what PHC expects.', style: ts(color: C.mute)),
      const VGap(14),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Cols([
            ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const H('Identity', info: 'name'),
              const Lbl('Full name', info: 'name', top: 0),
              Field(ctl('name'), onChanged: (_) => setState(() {})),
              const Lbl('Father or husband name', info: 'father'),
              Field(ctl('father'), onChanged: (_) => setState(() {})),
              Cols([
                ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('Gender', info: 'sex'), Drop(value: sex, items: const ['', 'Male', 'Female', 'Other'], onChanged: (v) => setState(() => sex = v))])),
                ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Lbl('Age or date of birth', info: 'age'),
                  Seg(items: const [['age', 'Age'], ['dob', 'DOB']], value: dobMode ? 'dob' : 'age', onChanged: (v) => setState(() => dobMode = v == 'dob')),
                  const VGap(6),
                  if (!dobMode)
                    Field(ctl('age'), keyboard: TextInputType.number, formatters: kIntFmt, onChanged: (_) => setState(() {}))
                  else ...[
                    Field(ctl('dob'), hint: 'YYYY-MM-DD', onChanged: (_) => setState(() {})),
                    if (ageFromDob(val('dob')) != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Age: ${ageFromDob(val('dob'))} years', style: ts(size: 12, color: C.mute))),
                  ],
                ])),
              ], gap: 12, breakpoint: 0),
              const Lbl('CNIC', info: 'cnic'),
              Field(ctl('cnic'), hint: '12345-1234567-1', keyboard: TextInputType.number, onChanged: _cnic),
              if (age != null && age < 18) ...[const Lbl('Guardian name and CNIC', info: 'guard'), Field(ctl('guard'), onChanged: (_) => setState(() {}))],
            ])),
            ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const H('Contact and medical alerts', info: 'allergies'),
              const Lbl('Mobile', info: 'phone', top: 0),
              Field(ctl('phone'), hint: '03XX XXXXXXX', keyboard: TextInputType.phone, onChanged: (_) => setState(() {})),
              if (family.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(8), border: Border.all(color: C.line)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Already on this number (${family.length})', style: ts(size: 12, w: w6, color: C.mute)),
                      const VGap(4),
                      for (final m in family.take(6))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Row(children: [
                            Expanded(child: Text('${m.displayName} · ${m.mr} · ${m.ageText} · ${m.sex}', style: ts(size: 12.5))),
                            Btn('Open', sm: true, onTap: () => app.startVisit(m.id, 'visit')),
                          ]),
                        ),
                    ]),
                  ),
                ),
              Cols([
                ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('City', info: 'city'), Drop(value: city, items: ['', ...kCities], onChanged: (v) => setState(() => city = v))])),
                ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Lbl('Visit', info: 'visit'),
                  Padding(padding: const EdgeInsets.only(top: 8), child: Pill(statusLabel, bg: personExists ? C.ambl : C.accl, fg: personExists ? C.amb : C.acc)),
                ])),
              ], gap: 12, breakpoint: 0),
              const Lbl('Known allergies', info: 'allergies'),
              Field(ctl('all'), hint: 'e.g. Penicillin, or type: None known', onChanged: (_) => setState(() {})),
              const Lbl('Chronic conditions', info: 'chronic'),
              Field(ctl('chr'), hint: 'e.g. Diabetes, Hypertension'),
              const Lbl('Emergency contact', info: 'emg'),
              Field(ctl('emg'), hint: 'Name and phone'),
            ])),
          ], gap: 28, breakpoint: 620),
          const VGap(18),
          CheckRow(value: consent, label: 'Patient consents to treatment and to keeping their record', onChanged: (v) => setState(() => consent = v), trailing: const InfoIcon('consent')),
          if (dup != null)
            Warn(Wrap(children: [
              Text('This CNIC or number matches ${dup.displayName} (${dup.mr}). '),
              GestureDetector(onTap: () => app.startVisit(dup.id, 'queue'), child: Text('Open that patient', style: ts(size: 13, color: C.red, w: w6, deco: TextDecoration.underline))),
              const Text(' or save anyway.'),
            ])),
          const VGap(18),
          Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 10, spacing: 12, children: [
            Hint('Consultation fee: ${pkr(app.fee)}'),
            Wrap(spacing: 10, runSpacing: 8, children: [
              Btn('Save', onTap: () {
                _saved = true;
                regDraft = null;
                app.saveRegistration(_form(), editId: app.edit);
              }),
              if (edit == null)
                Btn('Save and collect fee', pri: true, onTap: () {
                  _saved = true;
                  regDraft = null;
                  app.saveRegistration(_form(), collectFee: true);
                }),
            ]),
          ]),
        ]),
      ),
    ]);

    final right = Column(children: [
      AppCard(
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('Find first', info: 'find'),
          Field(ctl('q'), hint: 'Name, phone, CNIC, MR no.', onChanged: (v) => setState(() => find = v)),
          if (q.isNotEmpty) const VGap(8),
          if (q.isNotEmpty && hit.isEmpty) const Hint('No match.'),
          for (var i = 0; i < hit.length; i++)
            LineItem(first: i == 0, child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(hit[i].displayName), Text(hit[i].mr, style: ts(size: 12, color: C.faint))])),
              Btn('Open', sm: true, onTap: () => app.startVisit(hit[i].id, 'queue')),
            ])),
        ]),
      ),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('PHC checklist', info: 'check'),
          Hint('$ok of ${ex.length} recorded'),
          ProgressBar(ok / ex.length),
          for (final x in ex) TickRow(x.label, x.ok),
        ]),
      ),
    ]);
    return Cols([ColW(left), ColW(right, fixed: 280)], breakpoint: 860);
  }
}

// ------------------------------------------------------------------ profile

class ProfilePanel extends StatefulWidget {
  const ProfilePanel({super.key});
  @override
  State<ProfilePanel> createState() => _ProfilePanelState();
}

class _ProfilePanelState extends State<ProfilePanel> with FormCtls<ProfilePanel> {
  String fileType = 'Report';
  String from = today();
  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = app.curPatient;
    if (p == null) return const EmptyBox('Choose a patient.');
    final tabs = const [['hist', 'History'], ['labs', 'Labs and imaging'], ['files', 'Files'], ['letters', 'Letters']];
    Widget b;
    if (app.pr == 'hist') {
      final cur = (p.dx.isNotEmpty || p.rx.isNotEmpty) ? [HistEntry(d: today(), dx: p.dx.isEmpty ? 'Visit in progress' : p.dx, note: p.rx.isEmpty ? '-' : p.rx.map((l) => app.drugById(l.id)?.g ?? l.id).join(', '), total: app.totals(p).tot)] : <HistEntry>[];
      final all = [...cur, ...p.hist];
      b = AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('Visit history', info: 'profile'),
          if (all.isEmpty) const Hint('No earlier visits.'),
          for (var i = 0; i < all.length; i++)
            LineItem(
              first: i == 0,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 8, children: [Text(all[i].d, style: ts(w: w6)), if (cur.isNotEmpty && i == 0) const St('today', kind: 'Consulted')]),
                  Text(all[i].dx),
                  Text(all[i].note, style: ts(size: 12, color: C.faint)),
                ])),
                Text(pkr(all[i].total)),
              ]),
            ),
          if (p.letters.isNotEmpty) ...[const VGap(12), for (final l in p.letters) Hint('${l.d} · ${l.t} issued')],
        ]),
      );
    } else if (app.pr == 'labs') {
      b = LabsPanel(p);
    } else if (app.pr == 'files') {
      b = AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('Attachments', info: 'files'),
          AttachmentPanel(patient: p),
        ]),
      );
    } else {
      final ref = app.ltt == 'ref';
      b = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const H('New letter', info: 'letters'),
            const Lbl('Type', info: 'letters', top: 0),
            Drop(value: app.ltt, items: const ['cert', 'fit', 'ref'], labels: const ['Medical certificate (rest)', 'Fitness certificate', 'Referral letter'], onChanged: (v) {
              app.ltt = v;
              app.touch();
            }),
            if (ref) ...[
              const Lbl('Refer to', info: 'letters'),
              Field(ctl('to'), hint: 'Dr / department / hospital'),
              const Lbl('Reason', info: 'letters'),
              Field(ctl('dx', p.dx)),
              const Lbl('Summary', info: 'letters'),
              Field(ctl('note'), lines: 3),
            ] else ...[
              const Lbl('Diagnosis (optional)', info: 'letters'),
              Field(ctl('dx', p.dx)),
              if (app.ltt == 'cert')
                Cols([
                  ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('From', info: 'letters'), DateField(value: from, onChanged: (v) => setState(() => from = v))])),
                  ColW(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Lbl('Days of rest', info: 'letters'), Field(ctl('days', '2'), keyboard: TextInputType.number, formatters: kIntFmt)])),
                ], gap: 10, breakpoint: 0),
            ],
            const VGap(14),
            Btn('Preview and print', pri: true, onTap: () {
              final d = LetterData(type: app.ltt, dx: val('dx'), from: app.ltt == 'cert' ? from : '', days: val('days'), to: val('to'), note: val('note'));
              app.letterIssued(p, letterTitle(app.ltt));
              showPaper(context, (th) => letterPaper(p, d, th), loc: 'letter');
            }),
          ]),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        margin: const EdgeInsets.only(bottom: 16),
        child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 10, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(p.displayName, style: ts(size: 18, w: w65)),
            Text('${p.mr} · ${p.ageText} · ${p.sex.isEmpty ? 'gender not recorded' : p.sex} · ${p.phone.isEmpty ? 'no phone' : p.phone}${p.phones2.isNotEmpty ? ' · ${p.phones2.join(', ')}' : ''}${p.city.isNotEmpty ? ' · ${p.city}' : ''}', style: ts(size: 12.5, color: C.mute)),
          ]),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (p.allergies.isNotEmpty) AlgPill('Allergy: ${p.allergies.join(', ')}'),
            Btn('Edit', sm: true, onTap: () => app.editRec(p.id)),
            Btn('Start visit', sm: true, pri: true, onTap: () => app.startVisit(p.id, 'consult')),
          ]),
        ]),
      ),
      Align(alignment: Alignment.centerLeft, child: Seg(items: tabs, value: app.pr, onChanged: (k) {
        app.pr = k;
        app.touch();
      })),
      const VGap(16),
      KeyedSubtree(key: ValueKey('pr-${p.id}-${app.pr}'), child: b),
    ]);
  }
}

// ------------------------------------------------------------------ merge

class MergePanel extends StatefulWidget {
  const MergePanel({super.key});
  @override
  State<MergePanel> createState() => _MergePanelState();
}

class _MergePanelState extends State<MergePanel> {
  int a = 0, b = 0;
  @override
  Widget build(BuildContext context) {
    final m = app.mg;
    if (m != null) return _form(m);
    final pairs = app.dupPairs();
    final P = app.patients;
    if (a == 0 && P.isNotEmpty) a = P.first.id;
    if (b == 0 && P.length > 1) b = P[1].id;
    final ids = [for (final p in P) '${p.id}'];
    final labels = [for (final p in P) '${p.displayName} · ${p.mr} · ${p.phone.isEmpty ? 'no phone' : p.phone}'];
    int firstOpen = app.arch.indexWhere((z) => !z.undone);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [Text('Merge records', style: ts(size: 17, w: w65)), const HGap(8), const InfoIcon('merge')]),
      const VGap(2),
      Text('Combine two records of the same person. Nothing is deleted: the merge can be undone.', style: ts(color: C.mute)),
      const VGap(14),
      AppCard(
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('Suggested duplicates', info: 'merge'),
          if (pairs.isEmpty) const Hint('No likely duplicates found.') else
            AppTable(
              dense: true,
              minWidth: 560,
              cols: const [TCol('Record A', flex: 2), TCol('Record B', flex: 2), TCol('Why', flex: 1.6), TCol('', width: 80, right: true)],
              rows: [
                for (final x in pairs)
                  TRow([
                    _who(app.patientById(x[0] as int)),
                    _who(app.patientById(x[1] as int)),
                    Text(x[2] as String),
                    Btn('Review', sm: true, pri: true, onTap: () => app.mgOpen(x[0] as int, x[1] as int)),
                  ]),
              ],
            ),
        ]),
      ),
      AppCard(
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const H('Pick two records yourself', info: 'merge'),
          Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(width: 280, child: Drop(value: '$a', items: ids, labels: labels, onChanged: (v) => setState(() => a = int.parse(v)))),
            SizedBox(width: 280, child: Drop(value: '$b', items: ids, labels: labels, onChanged: (v) => setState(() => b = int.parse(v)))),
            Btn('Compare', onTap: () => app.mgManual(a, b)),
          ]),
        ]),
      ),
      if (app.arch.isNotEmpty)
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const H('Merge history', info: 'merge'),
            AppTable(
              dense: true,
              noHeader: true,
              minWidth: 560,
              cols: const [TCol('', flex: 1.4), TCol('', flex: 3), TCol('', flex: 1), TCol('', flex: 2, right: true)],
              rows: [
                for (var i = 0; i < app.arch.length; i++)
                  TRow([
                    Text(app.arch[i].at),
                    Text('${app.arch[i].ot.name.isEmpty ? app.arch[i].ot.mr : app.arch[i].ot.name} merged into ${app.arch[i].sv.name.isEmpty ? app.arch[i].sv.mr : app.arch[i].sv.name}'),
                    Text(app.arch[i].by),
                    app.arch[i].undone ? const Hint('Undone') : (i == firstOpen ? Btn('Undo', sm: true, onTap: () => app.mgUndo(i)) : const Hint('Undo the newer merge first')),
                  ]),
              ],
            ),
          ]),
        ),
    ]);
  }

  Widget _who(Patient? p) => p == null ? const Text('-') : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.displayName), Text('${p.mr} · ${p.phone.isEmpty ? 'no phone' : p.phone}', style: ts(size: 12, color: C.faint))]);

  Widget _radio(bool on, bool disabled, String label, VoidCallback tap) => GestureDetector(
        onTap: disabled ? null : tap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: disabled ? C.line : (on ? C.ink : const Color(0xFFC9C9C5)), width: 1.5)), child: on ? Center(child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: C.ink))) : null),
            const HGap(7),
            Flexible(child: Text(label.isEmpty ? 'empty' : label, style: ts(size: 13, color: label.isEmpty ? C.faint : C.ink))),
          ]),
        ),
      );

  Widget _form(MergeSession m) {
    final A = app.patientById(m.a), B = app.patientById(m.b);
    if (A == null || B == null) {
      app.mg = null;
      return const SizedBox();
    }
    final rows = <TRow>[];
    for (final f in AppState.mgFields) {
      final k = f[0];
      final x = app.fieldVal(A, k), y = app.fieldVal(B, k);
      Widget cell(String s, String v) => _radio(m.pick[k] == s, v.isEmpty, v, () {
            m.pick[k] = s;
            app.touch();
          });
      if (x == y) {
        rows.add(TRow([Text(f[1]), x.isEmpty ? const Hint('empty in both') : Text('$x   same'), const SizedBox()]));
      } else {
        rows.add(TRow([Text(f[1]), cell('a', x), cell('b', y)]));
      }
    }
    final phoneCard = AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Phone numbers', info: 'merge'),
        if (m.disp.isEmpty) const Hint('No numbers'),
        for (final k in m.disp.keys)
          Row(children: [
            Expanded(child: CheckRow(value: m.ph[k] ?? false, label: m.disp[k]!, onChanged: (v) {
              m.ph[k] = v;
              app.touch();
            })),
            _radio(m.prim == k, false, 'primary', () {
              m.prim = k;
              app.touch();
            }),
          ]),
      ]),
    );
    final keepCard = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Keep record number', info: 'merge'),
        Seg(items: [['a', A.mr], ['b', B.mr]], value: m.keep, onChanged: (v) {
          m.keep = v;
          app.touch();
        }),
        const VGap(10),
        const Hint('Allergies, chronic conditions, consent, visits, prescriptions, maternity records and admissions are all combined. The other record is archived.'),
        const VGap(10),
        Btn('Merge records', pri: true, full: true, onTap: app.mgDo),
      ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(alignment: Alignment.centerLeft, child: Btn('← Back', sm: true, onTap: () {
        app.mg = null;
        app.touch();
      })),
      const VGap(12),
      Row(children: [Text('Compare and merge', style: ts(size: 17, w: w65)), const HGap(8), const InfoIcon('mgfield')]),
      const VGap(2),
      Text('Choose which value to keep for each field. Phone numbers are all kept by default.', style: ts(color: C.mute)),
      const VGap(14),
      Cols([
        ColW(AppCard(child: AppTable(minWidth: 460, cols: [const TCol('Field', flex: 1.2), TCol('A · ${A.mr}', flex: 2), TCol('B · ${B.mr}', flex: 2)], rows: rows)), flex: 1.5),
        ColW(Column(children: [phoneCard, keepCard])),
      ], breakpoint: 820),
    ]);
  }
}
