import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/util.dart';
import 'attachments.dart';
import 'build_config.dart';
import 'constants.dart';
import 'crypto.dart';
import 'medicines.dart';
import 'models.dart';
import 'reports.dart';
import 'seed.dart';
import 'storage_factory.dart';
import 'storage_service.dart';

/// The one app-wide state object. Screens read it and call its methods.
late AppState app;

const String kStoreKey = 'gp_clinic_emr_state_v1';
const String kBackupKey = 'gp_clinic_emr_backups_v1';

const Map<String, List<String>> kRoleScreens = {
  'all': ['queue', 'appts', 'reg', 'visit', 'maternity', 'ward', 'surgery', 'dispensary', 'desk'],
  'doctor': ['queue', 'appts', 'reg', 'visit', 'maternity', 'ward', 'surgery', 'dispensary', 'desk'],
  'reception': ['queue', 'appts', 'reg', 'visit', 'dispensary'],
  'nurse': ['queue', 'appts', 'visit', 'ward'],
  'lhv': ['queue', 'appts', 'visit', 'maternity', 'ward'],
};
const Map<String, List<String>> kVisitSteps = {
  'all': ['consult', 'rx', 'lab', 'bill'],
  'doctor': ['consult', 'rx', 'lab', 'bill'],
  'reception': ['bill'],
  'nurse': ['consult', 'lab'],
  'lhv': ['rx'],
};
const Map<String, String> kVisitLabel = {'consult': 'Notes and vitals', 'rx': 'Prescription', 'lab': 'Labs and imaging', 'bill': 'Bill and print'};
const Map<String, String> kRoleName = {'all': 'Demo: all areas', 'doctor': 'Doctor', 'reception': 'Receptionist / Dispenser', 'nurse': 'Nurse', 'lhv': 'LHV'};
const Map<String, String> kScreenName = {
  'queue': 'Today',
  'appts': 'Appointments',
  'reg': 'Patients',
  'visit': 'Visit',
  'maternity': 'Maternity',
  'ward': 'Ward',
  'surgery': 'Surgery',
  'dispensary': 'Dispensary',
  'desk': "Doctor's desk",
};
const List<String> kGroupTitles = ['', 'Care', 'Pharmacy', 'Doctor'];
const List<List<String>> kGroupScreens = [
  ['queue', 'appts', 'reg'],
  ['visit', 'maternity', 'ward', 'surgery'],
  ['dispensary'],
  ['desk'],
];

class ExpItem {
  final String label;
  final bool ok;
  const ExpItem(this.label, this.ok);
}

class NoteItem {
  final String title, body;
  final void Function() go;
  NoteItem(this.title, this.body, this.go);
}

/// State of the "compare and merge" screen.
class MergeSession {
  int a, b;
  Map<String, String> pick;
  String keep;
  Map<String, bool> ph;
  Map<String, String> disp;
  String prim;
  MergeSession({required this.a, required this.b, required this.pick, required this.keep, required this.ph, required this.disp, required this.prim});
}

/// Values of the registration form.
class RegForm {
  String name, father, sex, cnic, guard, phone, city, visit, allergies, chronic, emg;
  String dob;
  int? age;
  bool consent;
  RegForm({this.name = '', this.father = '', this.sex = '', this.age, this.dob = '', this.cnic = '', this.guard = '', this.phone = '', this.city = '', this.visit = 'New', this.allergies = '', this.chronic = '', this.emg = '', this.consent = false});
}

/// In-progress registration, kept across lock/unlock so typed details survive.
RegForm? regDraft;

class AppState extends ChangeNotifier {
  // ------------------------------------------------------------- data
  List<Patient> patients = [];
  List<Drug> drugs = [];
  List<Batch> batches = [];
  List<Purchase> purchases = []; // doctor-only cost ledger
  List<BatchAlert> alerts = [];
  List<Appt> appts = [];
  List<Admission> adms = [];
  List<Bed> beds = [Bed(1), Bed(2)];
  List<Op> ops = [];
  List<Expense> expenses = [];
  List<Staff> staff = [];
  List<Cred> creds = [];
  List<SavedReport> saved = [];
  List<MergeArchive> arch = [];
  List<String> audit = [];
  ClinicProfile clinic = ClinicProfile();
  double fee = 1000;
  double bedRate = 2500;
  double nurseRate = 500;
  List<ProcItem> procs = seedProcs();
  bool modMat = false;
  bool modSurg = false;
  String lhvMode = 'protocol';
  Map<String, bool> ready = {};
  Map<String, String> pdef = {'rx': 'thermal', 'bill': 'thermal', 'ward': 'a4', 'after': 'both'};
  /// Print components: which parts appear on printouts. All on by default.
  Map<String, bool> printComp = {
    'clinic': true,
    'doctor': true,
    'pmdc': true,
    'phc': true,
    'ntn': true,
    'address': true,
    'patient': true,
    'mr': true,
    'age': true,
    'sex': true,
    'allergies': true,
    'vitals': true,
    'dx': true,
    'signature': true,
    'qr': true,
    'letterRx': false,
    'letterDx': false,
  };
  /// Named print presets: name → component flags. Saved from the print preview.
  Map<String, Map<String, bool>> printPresets = {};
  /// Per-print-location component defaults (prescription, bill, letter, …).
  Map<String, Map<String, bool>> printLoc = {};
  /// Set while a document is being built so each location uses its own components.
  final List<String> _printStack = [];
  /// Bumped on wipe so an in-flight sync uploads the wiped clinic, not the old one.
  int syncGen = 0;
  /// When set, cloud snapshots saved before this moment are not merged back in.
  String wipedAt = '';

  // ------------------------------------------------------------- SMS content
  /// What to include when texting a prescription/reminder (see sms_content.dart).
  Map<String, bool> smsComp = {
    'greeting': true,
    'clinic': true,
    'doctor': true,
    'pmdc': false,
    'phc': false,
    'patient': true,
    'dx': true,
    'rx': true,
    'dose': true,
    'follow': true,
    'fee': false,
    'contact': true,
  };
  Map<String, Map<String, bool>> smsPresets = {};
  String cloudUrl = '';
  String cloudSecret = '';
  bool cloudAuto = false;
  bool insAdmin = false;
  bool showSample = true;
  bool dark = false; // dark mode
  String role = 'all';
  /// When a real account is signed in, the role is fixed to that account and the
  /// demo role switcher is hidden.
  bool roleLocked = false;
  int nextMR = 1006;
  int nextTok = 6;
  String tokDate = '';
  int nextPid = 6;
  int nextAppt = 5;
  int nextAdm = 1;
  int bid = 0;
  int rcpt = 1;
  DayClosed? dayClosed;
  String lastBk = '';

  // ------------------------------------------------------------- screen state (not saved)
  String screen = 'queue';
  String vt = 'consult';
  String pt = 'new';
  String pr = 'hist';
  String dt = 'ov';
  String dtab = 'dir';
  String dq = '';
  String lq = '';
  String mt = 'anc';
  String wt = 'ord';
  int? wv;
  int ad = 0;
  int? cur;
  int? edit;
  MergeSession? mg;
  String rxDrug = 'd1';
  String rxPat = '1+0+1';
  int rxDays = 5;
  String? rxSrc;
  String rxIns = 'After meals';
  String rxSpoon = 'tsp'; // for liquid medicines: 'tsp' | 'tbsp'
  String fmt = 'thermal';
  String ltt = 'cert';
  bool xid = false;
  ReportCfg rb = ReportCfg();
  String rbName = '';
  String rbFun = '';
  Map<String, String> pf = {};
  bool ready0 = false;

  void Function(String msg)? onToast;
  Timer? _saveTimer;
  final CryptoService crypto = CryptoService();
  late final StorageService storage = makeStorage(crypto);

  // Save-state tracking (drives the header indicator).
  bool dirty = false;
  String savedAt = '';
  String cloudAt = '';
  double zoom = 1.0;
  /// Bumped whenever the whole dataset is replaced or merged, so screens that
  /// were showing an old record remount and show the new data.
  int dataRev = 0;
  bool _cloudBusy = false;
  Future<void> Function()? onAutoCloud;

  /// 0 = unsaved, 1 = device only, 2 = online only, 3 = device + online.
  int get saveState {
    if (dirty) return 0;
    final hasLocal = savedAt.isNotEmpty;
    final hasCloud = cloudAt.isNotEmpty;
    if (hasCloud && (!hasLocal || cloudAt.compareTo(savedAt) >= 0)) return 3;
    if (hasLocal) return 1;
    if (hasCloud) return 2;
    return 0;
  }

  void setZoom(double z) {
    zoom = z.clamp(0.7, 1.8);
    notifyListeners();
  }

  void markCloud() {
    cloudAt = DateTime.now().toIso8601String();
    chrome.value++;
  }

  /// Bumps when only the header should refresh (save / cloud icon), so the
  /// open screen is not rebuilt.
  final ValueNotifier<int> chrome = ValueNotifier(0);

  // ------------------------------------------------------------- basics
  void touch() {
    final cp = curPatient;
    if (cp != null) cp.updated = DateTime.now().toIso8601String();
    dirty = true;
    notifyListeners();
    _scheduleSave();
  }

  void quiet() {
    final cp = curPatient;
    if (cp != null) cp.updated = DateTime.now().toIso8601String();
    dirty = true;
    _scheduleSave();
  }

  void toast(String m) => onToast?.call(m);

  Patient? get curPatient => patientById(cur);

  Patient? patientById(int? id) {
    if (id == null) return null;
    for (final p in patients) {
      if (p.id == id) return p;
    }
    return null;
  }

  Drug? drugById(String id) {
    for (final d in drugs) {
      if (d.id == id) return d;
    }
    return null;
  }

  String get who => role == 'lhv' ? 'LHV' : role == 'doctor' ? 'Doctor' : 'Staff';
  bool get isDoc => role == 'doctor' || role == 'all';

  void addAudit(String t) {
    audit.insert(0, '${nowT()} · $who · $t');
    if (audit.length > 300) audit.removeRange(300, audit.length);
  }

  String get effectiveRole => (role == 'lhv' && !modMat) ? 'all' : role;

  List<String> get allowed {
    final r = effectiveRole;
    return kRoleScreens[r]!.where((k) {
      if (k == 'maternity' || k == 'ward') return modMat;
      if (k == 'surgery') return modSurg;
      return true;
    }).toList();
  }

  List<String> get visitSteps => kVisitSteps[effectiveRole] ?? kVisitSteps['all']!;

  void normalise() {
    if (role == 'lhv' && !modMat) role = 'all';
    if (!allowed.contains(screen)) screen = 'queue';
  }

  void setRole(String r) {
    if (roleLocked) return;
    role = r;
    normalise();
    touch();
  }

  // ------------------------------------------------------------- navigation
  void go(String s) {
    if (s == 'consult' || s == 'rx' || s == 'bill' || s == 'lab') {
      vt = s;
      s = 'visit';
    }
    if (s != 'reg') edit = null;
    screen = s;
    touch();
  }

  /// Open a patient already in today's queue on [s].
  void pick(int id, String s) {
    cur = id;
    go(s);
  }

  /// Start (or continue) today's visit for a patient and open [s].
  void startVisit(int id, [String s = 'consult']) {
    final p = patientById(id);
    if (p != null) ensureToday(p);
    cur = id;
    go(s);
  }

  void editRec(int id) {
    edit = id;
    cur = id;
    pt = 'new';
    screen = 'reg';
    touch();
  }

  void openProfile(int id) {
    cur = id;
    pt = 'profile';
    screen = 'reg';
    touch();
  }

  void goTo(String s, [String? tab, String? preset]) {
    if (s == 'desk') {
      dt = tab ?? 'ov';
      if (preset != null && tab == 'rep') applyPresetByKey(this, preset);
    }
    if (s == 'dispensary' && tab != null) dtab = tab;
    go(s);
  }

  // ------------------------------------------------------------- queue and visits
  int takeToken() {
    final t = today();
    if (tokDate != t) {
      tokDate = t;
      nextTok = 1;
    }
    return nextTok++;
  }

  /// Make sure the patient is in today's queue. A new day archives the previous visit.
  void ensureToday(Patient p) {
    final t = today();
    if (p.qDate == t) return;
    final hadVisit = p.dx.isNotEmpty || p.rx.isNotEmpty || p.bill.closed || p.vitals.isNotEmpty || p.cc.isNotEmpty || p.signed;
    if (hadVisit && p.qDate.isNotEmpty) {
      p.hist.insert(
        0,
        HistEntry(
          d: p.qDate,
          dx: p.dx.isEmpty ? 'Visit' : p.dx,
          note: p.rx.isEmpty ? (p.advice.isEmpty ? '-' : p.advice) : p.rx.map((l) => drugById(l.id)?.g ?? l.id).join(', '),
          total: totals(p).tot,
        ),
      );
    }
    p.qDate = t;
    p.tok = takeToken();
    p.status = 'Waiting';
    p.vitals = {};
    p.vby = '';
    p.cc = [];
    p.hpi = '';
    p.exam = '';
    p.dxs.clear();
    p.inv = '';
    p.advice = '';
    p.follow = '';
    p.signed = false;
    p.rx = [];
    p.bill = Bill.initial(fee, paid: false);
    p.visit = p.hist.isEmpty ? p.visit : 'Follow-up';
    touch();
  }

  List<Patient> get todayQueue {
    final t = today();
    final l = patients.where((p) => p.qDate == t).toList();
    l.sort((a, b) => a.tok.compareTo(b.tok));
    return l;
  }

  // ------------------------------------------------------------- record completeness
  List<ExpItem> expectedList({required String name, required String father, required String sex, required int? age, required String cnic, required String guard, required String phone, required String city, required bool allRec, required bool consent}) {
    final minor = age != null && age < 18;
    return [
      ExpItem('Full name', name.isNotEmpty),
      ExpItem('Father or husband name', father.isNotEmpty),
      ExpItem('Gender', sex.isNotEmpty),
      ExpItem('Age', age != null),
      ExpItem(minor ? 'Guardian name and CNIC' : 'CNIC', minor ? guard.isNotEmpty : cnic.length >= 15),
      ExpItem('Mobile number', digits(phone).length >= 10),
      ExpItem('City', city.isNotEmpty),
      ExpItem('Allergies recorded', allRec),
      ExpItem('Consent', consent),
    ];
  }

  List<String> missing(Patient p) => expectedList(name: p.name, father: p.father, sex: p.sex, age: p.age, cnic: p.cnic, guard: p.guard, phone: p.phone, city: p.city, allRec: p.allRec, consent: p.consent).where((x) => !x.ok).map((x) => x.label).toList();

  // ------------------------------------------------------------- registration
  void saveRegistration(RegForm f, {int? editId, bool collectFee = false}) {
    final al = f.allergies.trim();
    final allergies = (al.isEmpty || RegExp(r'^none', caseSensitive: false).hasMatch(al)) ? <String>[] : al.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    final chronic = f.chronic.trim().isEmpty ? <String>[] : f.chronic.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    if (editId != null) {
      final p = patientById(editId);
      if (p != null) {
        p.name = f.name;
        p.father = f.father;
        p.sex = f.sex;
        p.age = f.dob.isNotEmpty ? ageFromDob(f.dob) : f.age;
        p.dob = f.dob;
        p.updated = DateTime.now().toIso8601String();
        p.cnic = f.cnic;
        p.guard = f.guard;
        p.phone = f.phone;
        p.city = f.city;
        p.visit = f.visit;
        p.allRec = al.isNotEmpty;
        p.allergies = allergies;
        p.chronic = chronic;
        p.emg = f.emg;
        p.consent = f.consent;
        if (f.consent) {
          if (p.consentAt.isEmpty) {
            p.consentAt = stampNow();
            p.consentBy = who;
          }
        } else {
          p.consentAt = '';
          p.consentBy = '';
        }
      }
      edit = null;
      toast('Record updated');
      go('queue');
      return;
    }
    final p = Patient(
      id: nextPid++,
      uid: randomHex(16),
      updated: DateTime.now().toIso8601String(),
      mr: 'MR-${nextMR++}',
      tok: takeToken(),
      name: f.name,
      father: f.father,
      sex: f.sex,
      age: f.dob.isNotEmpty ? ageFromDob(f.dob) : f.age,
      dob: f.dob,
      cnic: f.cnic,
      guard: f.guard,
      phone: f.phone,
      city: f.city,
      visit: f.visit,
      allRec: al.isNotEmpty,
      allergies: allergies,
      chronic: chronic,
      emg: f.emg,
      consent: f.consent,
      consentAt: f.consent ? stampNow() : '',
      consentBy: f.consent ? who : '',
      bill: Bill.initial(fee, paid: collectFee),
      qDate: today(),
    );
    patients.add(p);
    cur = p.id;
    final m = missing(p);
    toast('Saved · token ${p.tok}${m.isNotEmpty ? ' · ${m.length} details can be added later' : ''}');
    // Dispenser (or fee collection) goes straight to billing; the doctor lands on
    // the patient's profile/consultation.
    if (collectFee || role != 'doctor') {
      go('bill');
    } else {
      startVisit(p.id, 'visit');
    }
  }

  Patient? findDuplicate({required int? excludeId, required String cnic, required String phone}) {
    for (final x in patients) {
      if (x.id == excludeId) continue;
      if ((cnic.length >= 15 && x.cnic == cnic) || (digits(phone).length >= 11 && digits(x.phone) == digits(phone))) return x;
    }
    return null;
  }

  // ------------------------------------------------------------- consultation
  void setVital(Patient p, String k, double? v) {
    if (v == null) {
      p.vitals.remove(k);
    } else {
      p.vitals[k] = v;
    }
    p.vby = who;
    p.vitalsAt = stampNow();
    touch();
  }

  /// Most frequently used diagnoses across all visits (for quick re-entry).
  List<Diagnosis> recentDx(int n) {
    final counts = <String, Diagnosis>{};
    final score = <String, int>{};
    for (final pt in patients) {
      for (final d in pt.dxs) {
        final key = d.code.isNotEmpty ? d.code : d.text.trim().toLowerCase();
        if (key.isEmpty) continue;
        counts[key] = d;
        score[key] = (score[key] ?? 0) + 1;
      }
    }
    final keys = score.keys.toList()..sort((a, b) => score[b]!.compareTo(score[a]!));
    return [for (final k in keys.take(n)) counts[k]!];
  }

  void toggleDxQuick(Patient p, Diagnosis d) {
    final ex = p.dxs.indexWhere((x) => (d.code.isNotEmpty && x.code == d.code) || (x.text.toLowerCase() == d.text.toLowerCase()));
    if (ex >= 0) {
      p.dxs.removeAt(ex);
    } else {
      p.dxs.add(Diagnosis(code: d.code, text: d.text));
    }
    touch();
  }

  /// Copies the free-text investigations onto the Labs/Imaging orders.
  void sendInvToLabs(Patient p) {
    final parts = p.inv.split(RegExp(r'[,;\n]')).map((s) => s.trim()).where((s) => s.isNotEmpty);
    var added = 0;
    for (final t in parts) {
      if (p.labs.any((l) => l.t.toLowerCase() == t.toLowerCase())) continue;
      p.labs.add(LabOrder(t: t, place: 'In-house', date: today()));
      added++;
    }
    touch();
    toast(added == 0 ? 'Nothing new to send' : '$added investigation(s) sent to Labs/Imaging');
  }

  void toggleCc(Patient p, String c) {
    if (p.cc.contains(c)) {
      p.cc.remove(c);
    } else {
      p.cc.add(c);
    }
    touch();
  }

  void signOff(Patient p) {
    p.signed = true;
    if (p.status != 'Billed') p.status = 'Consulted';
    addAudit('Signed off ${p.displayName} (${p.mr})');
    touch();
    toast(p.dx.trim().isNotEmpty ? 'Signed. Sent to billing.' : 'Signed without a diagnosis; PHC expects one, you can add an addendum.');
  }

  // ------------------------------------------------------------- prescription
  List<Drug> rxList() => drugs.where((f) => f.run && !f.pend && !(role == 'lhv' && lhvMode == 'protocol' && !f.proto)).toList();

  /// Whether a medicine is a liquid (syrup/suspension/drops), which needs a spoon size.
  bool isLiquid(Drug d) {
    final s = d.st.toLowerCase();
    return s.contains('syrup') || s.contains('susp') || s.contains('drops') || s.contains('elixir') || s.contains('solution') || s.contains('oral liquid');
  }

  static int freqOf(String s) => s.split('+').fold<int>(0, (a, b) => a + (int.tryParse(b.trim()) ?? 0));

  /// Safety warnings for adding [d] to [p]'s prescription. Non-blocking — the
  /// doctor always decides. Checks allergy, duplicate class, interaction and dose.
  List<String> rxWarnings(Patient p, Drug d) {
    final w = <String>[];
    final al = p.allergies.map((a) => a.toLowerCase()).toList();
    final kw = kAllergyKeywords[d.cls] ?? const <String>[];
    final allergyHit = d.pen && al.any((a) => a.contains('penicillin')) || kw.any((k) => al.any((a) => a.contains(k) || k.contains(a)));
    if (allergyHit) w.add('Allergy: the record lists an allergy that may match this medicine.');
    final classes = p.rx.map((l) => drugById(l.id)?.cls ?? '').where((c) => c.isNotEmpty).toSet().toList();
    if (d.cls.isNotEmpty && classes.contains(d.cls)) w.add('Duplicate class: another medicine of the same class is already on this prescription.');
    for (final c in classes) {
      final msg = kInteractions['${d.cls}|$c'] ?? kInteractions['$c|${d.cls}'];
      if (msg != null) w.add('Interaction: $msg');
    }
    if (d.maxDay > 0) {
      final perDay = freqOf(rxPat.replaceAll(' (stat)', ''));
      if (perDay > d.maxDay) w.add('Dose: $perDay doses/day is above the usual maximum of ${d.maxDay} for this medicine.');
    }
    return w;
  }

  void rxAdd(Patient p) {
    final d = drugById(rxDrug);
    if (d == null) return;
    final pat = rxPat.replaceAll(' (stat)', '');
    final days = rxDays < 1 ? 1 : rxDays;
    p.rx.add(RxLine(id: d.id, pat: rxPat, days: days, qty: math.max(1, freqOf(pat) * days), ins: rxIns, src: rxSrc ?? d.src, by: role == 'lhv' ? 'LHV' : '', spoon: isLiquid(d) ? rxSpoon : ''));
    rxSrc = null;
    addAudit('Prescribed ${d.g} ${d.st} for ${p.displayName}');
    touch();
  }

  void rxDel(Patient p, int i) {
    if (i >= 0 && i < p.rx.length) p.rx.removeAt(i);
    touch();
  }

  void rxToggleSrc(Patient p, int i) {
    final l = p.rx[i];
    l.src = l.src == 'int' ? 'ext' : 'int';
    touch();
  }

  void cosign(Patient p, int i) {
    p.rx[i].cos = true;
    touch();
    toast('Co-signed');
  }

  // ------------------------------------------------------------- billing
  Totals totals(Patient p) {
    final b = p.bill;
    final sub = b.items.fold<double>(0, (a, i) => a + i.q * i.r);
    final tot = math.max(0, sub - b.disc).toDouble();
    final paid = b.pay.fold<double>(0, (a, x) => a + x.a);
    return Totals(sub, tot, paid, tot - paid);
  }

  /// Internal-dispensary medicines are covered by the consultation fee, and
  /// external-pharmacy medicines are not billed here, so the patient bill never
  /// carries medicine charges. Dispensing still reduces stock in [billClose].
  void syncBill(Patient p) {
    p.bill.items.removeWhere((i) => i.k == 'rx');
  }

  void billAddProc(Patient p, String name, double price) {
    p.bill.items.add(BillItem(name, 1, price, 'proc'));
    touch();
  }

  void billDel(Patient p, int i) {
    p.bill.items.removeAt(i);
    touch();
  }

  void payAdd(Patient p, String method, double amount) {
    if (amount > 0) {
      p.bill.pay.add(Pay(method, amount));
      touch();
      toast('Payment recorded');
    }
  }

  /// Closes the bill and takes dispensed medicines out of stock. Returns the toast note.
  String billClose(Patient p) {
    syncBill(p);
    final t = totals(p);
    for (final l in p.rx.where((l) => l.src == 'int')) {
      final f = drugById(l.id);
      if (f != null) take(f, l.qty);
    }
    p.bill.closed = true;
    p.status = 'Billed';
    p.bill.no = 'R-${(rcpt++).toString().padLeft(4, '0')}';
    final note = <String>[];
    if (p.bill.disc > 0 && p.bill.reason.trim().isEmpty) note.add('discount has no reason');
    if (t.bal > 0) note.add('${pkr(t.bal)} still due');
    touch();
    return note.isEmpty ? '' : 'Closed; ${note.join(' and ')}';
  }

  // ------------------------------------------------------------- labs, files, letters
  void labAdd(Patient p, String test, double price, bool inHouse) {
    p.labs.add(LabOrder(t: test, place: inHouse ? 'In-house' : 'Outside', date: today()));
    if (inHouse && !p.bill.closed) p.bill.items.add(BillItem('Lab: $test', 1, price, 'proc'));
    touch();
    toast(inHouse ? 'Ordered and added to the bill' : 'Ordered');
  }

  /// Doctor suggests a test from the shared catalogue (shown in Labs and imaging).
  void suggestLab(Patient p, String name) {
    final ex = p.labs.indexWhere((l) => l.sug && l.t.toLowerCase() == name.toLowerCase());
    if (ex >= 0) {
      p.labs.removeAt(ex);
    } else {
      p.labs.add(LabOrder(t: name, place: 'In-house', date: today(), sug: true));
    }
    touch();
  }

  double _labPrice(String name) {
    for (final x in kLab) {
      if ((x[0] as String).toLowerCase() == name.toLowerCase()) return (x[1] as num).toDouble();
    }
    return 0;
  }

  /// Patient agrees to pay: turn a suggestion into a real order (adds to the bill).
  void confirmLab(Patient p, int i, bool inHouse) {
    if (i < 0 || i >= p.labs.length) return;
    final l = p.labs[i];
    l.sug = false;
    l.place = inHouse ? 'In-house' : 'Outside';
    if (inHouse && !p.bill.closed) p.bill.items.add(BillItem('Lab: ${l.t}', 1, _labPrice(l.t), 'proc'));
    touch();
    toast(inHouse ? 'Ordered and added to the bill' : 'Ordered from an outside lab');
  }

  void removeLab(Patient p, int i) {
    if (i < 0 || i >= p.labs.length) return;
    p.labs.removeAt(i);
    touch();
  }

  void fileAdd(Patient p, String n, String t, [String path = '']) {
    p.files.add(FileRec(n, t, today(), path));
    touch();
  }

  /// Removes an attachment record and deletes its file from disk.
  void fileRemove(Patient p, int i) {
    if (i < 0 || i >= p.files.length) return;
    final f = p.files.removeAt(i);
    if (f.p.isNotEmpty) AttachmentStore.i.delete(f.p);
    touch();
  }

  void letterIssued(Patient p, String title) {
    p.letters.add(LetterRec(today(), title));
    touch();
  }

  // ------------------------------------------------------------- stock
  bool expired(Batch b) => b.exp.isNotEmpty && '${b.exp}-28'.compareTo(today()) < 0;
  bool expSoon(Batch b) => b.exp.isNotEmpty && dayDiff(today(), '${b.exp}-28') <= 90;
  List<Batch> batchesOf(Drug d) => batches.where((b) => b.did == d.id).toList();

  /// Records what the doctor paid for a medicine (cost tracking only — never billed).
  void addPurchase({required String did, required int qty, required double unit, String supplier = '', String date = ''}) {
    final f = drugById(did);
    if (f == null || qty <= 0) return;
    purchases.insert(0, Purchase(did: did, brand: '${f.g} ${f.st} (${f.br})', date: date.isEmpty ? today() : date, supplier: supplier, qty: qty, unit: unit));
    touch();
    toast('Purchase recorded');
  }

  List<Purchase> purchasesOf(String did) => purchases.where((p) => p.did == did).toList();

  /// Average unit cost the doctor paid for a drug (for cost comparisons).
  double avgCost(String did) {
    final l = purchasesOf(did);
    if (l.isEmpty) return 0;
    final q = l.fold<int>(0, (a, p) => a + p.qty);
    if (q == 0) return 0;
    return l.fold<double>(0, (a, p) => a + p.total) / q;
  }

  void restock(Drug d) {
    d.stock = batchesOf(d).where((b) => b.st == 'ok' && !expired(b)).fold<int>(0, (a, b) => a + b.qty);
  }

  void restockAll() {
    for (final d in drugs) {
      if (d.src == 'int') restock(d);
    }
  }

  void take(Drug d, int q) {
    var n = q;
    final l = batchesOf(d).where((b) => b.st == 'ok' && b.qty > 0 && !expired(b)).toList();
    l.sort((a, b) => a.exp.compareTo(b.exp));
    for (final b in l) {
      final t = math.min(n, b.qty);
      b.qty -= t;
      n -= t;
    }
    restock(d);
  }

  // ------------------------------------------------------------- dispensary
  void drugRun(Drug d, bool on) {
    d.run = on;
    addAudit('${on ? 'Set running: ' : 'Set not running: '}${d.g}');
    touch();
  }

  void drugApprove(Drug d) {
    d.pend = false;
    addAudit('Approved ${d.g}');
    touch();
    toast('${d.g} approved');
  }

  void setDrugPrice(Drug d, double price) {
    d.price = price;
    touch();
    toast('Price updated');
  }

  String _newDrugId() {
    var n = drugs.length + 1;
    while (drugById('d$n') != null) {
      n++;
    }
    return 'd${n}_${randomHex(3)}';
  }

  void centralAdd(CentralDrug c) {
    drugs.add(Drug(id: _newDrugId(), g: c.g, br: c.br, st: c.st, price: c.mrp, src: 'int', pend: !isDoc, reg: '(sample)'));
    addAudit('Added ${c.g} from central directory');
    touch();
    toast(isDoc ? '${c.g} added. Receive stock under Stock and batches.' : '${c.g} added; waiting for doctor approval');
  }

  /// Adds a medicine from the MIMS-style directory (or returns its id if it exists).
  String addFromDirectory(MedEntry m) {
    for (final d in drugs) {
      if (d.g.toLowerCase() == m.g.toLowerCase() && d.br.toLowerCase() == m.br.toLowerCase() && d.st.toLowerCase() == m.st.toLowerCase()) {
        return d.id;
      }
    }
    final d = Drug(id: _newDrugId(), g: m.g, br: m.br, st: m.st, price: m.mrp, src: 'int', pend: !isDoc, cls: m.cls, reg: '(directory)');
    drugs.add(d);
    addAudit('Added ${m.g} ${m.st} from directory');
    touch();
    return d.id;
  }

  bool customAdd({required String g, required String st, required double price, required bool external}) {
    if (g.trim().isEmpty) {
      toast('Enter the medicine name');
      return false;
    }
    drugs.add(Drug(id: _newDrugId(), g: g.trim(), br: g.trim(), st: st, price: price, src: external ? 'ext' : 'int', pend: !isDoc));
    addAudit('Added custom medicine ${g.trim()}');
    touch();
    toast(isDoc ? 'Added' : 'Added; waiting for doctor approval');
    return true;
  }

  bool stockIn({required String drugId, required int qty, required String no, required String exp, required double cost, required bool inv, required bool reg, required bool alert, required bool dtl, required String ref}) {
    final f = drugById(drugId);
    if (f == null || qty <= 0) {
      toast('Choose a medicine and a quantity');
      return false;
    }
    final batchNo = no.trim().isEmpty ? 'B${300 + batches.length}' : no.trim();
    final hit = alerts.any((a) => a.b.toLowerCase() == batchNo.toLowerCase());
    batches.add(Batch(id: ++bid, did: f.id, no: batchNo, exp: exp, qty: qty, cost: cost, inv: inv, reg: reg, alert: alert, dtl: dtl, ref: ref, st: hit ? 'quarantine' : 'ok'));
    restock(f);
    addAudit('Received $qty x ${f.g} batch $batchNo');
    final open = (inv ? 0 : 1) + (reg ? 0 : 1) + (alert ? 0 : 1) + (dtl ? 0 : 1);
    touch();
    toast(hit ? 'This batch matches an alert and is quarantined' : open > 0 ? 'Added. $open check(s) still open.' : 'Added to stock');
    return true;
  }

  bool alertAdd({required String name, required String batch, required String ref}) {
    if (batch.trim().isEmpty) {
      toast('Enter the batch number from the notice');
      return false;
    }
    var hit = 0;
    for (final x in batches) {
      if (x.no.toLowerCase() == batch.trim().toLowerCase() && x.st == 'ok') {
        x.st = 'quarantine';
        hit++;
        final d = drugById(x.did);
        if (d != null) restock(d);
      }
    }
    alerts.insert(0, BatchAlert(n: name, b: batch.trim(), r: ref, hit: hit));
    addAudit('Alert entered for batch ${batch.trim()}');
    touch();
    toast(hit > 0 ? '$hit batch(es) quarantined. Report the stock to the drug inspector.' : 'Alert saved. No matching batch in stock.');
    return true;
  }

  // ------------------------------------------------------------- maternity
  void ancBook(Patient p, String lmp) {
    if (lmp.isEmpty) {
      toast('Pick the LMP date to calculate the due date');
      return;
    }
    p.mat.lmp = lmp;
    touch();
  }

  void ancSave(Patient p, AncVisit v) {
    p.mat.anc.add(v);
    touch();
    final high = (v.sys ?? 0) >= 140 || (v.dia ?? 0) >= 90;
    toast(v.danger.isNotEmpty || high ? 'Saved. Danger sign: call the doctor and consider referral.' : 'Visit saved');
  }

  void obsAdd(Patient p, LabourObs o) {
    p.mat.obs.add(o);
    touch();
    if (o.fhr != null && (o.fhr! < 110 || o.fhr! > 160)) toast('Abnormal fetal heart rate: call the doctor');
  }

  void delSave(Patient p, DeliveryRec d) {
    p.mat.del = d;
    touch();
    toast('Delivery recorded');
  }

  void pncSave(Patient p, PncVisit v) {
    p.mat.pnc.add(v);
    touch();
    toast(v.danger.isNotEmpty || v.bl != 'Normal' ? 'Saved. Warning sign: call the doctor.' : 'Visit saved');
  }

  void fpSave(Patient p, FpRec f) {
    p.mat.fp = f;
    touch();
    toast('Family planning record saved');
  }

  void chkSave(Patient p, ChkRec c) {
    p.mat.chk = c;
    touch();
    toast(c.sent ? 'Sent to the doctor' : 'Saved');
  }

  // ------------------------------------------------------------- surgery
  void opAdd(Op o) {
    ops.add(o);
    touch();
    toast(o.cn ? 'Added to the operation list' : 'Added. Consent is not recorded yet.');
  }

  // ------------------------------------------------------------- ward
  Admission? admById(int? id) {
    if (id == null) return null;
    for (final a in adms) {
      if (a.id == id) return a;
    }
    return null;
  }

  Admission? get curAdm => admById(wv);

  int admDays(Admission a) => math.max(1, dayDiff(a.date, a.end.isEmpty ? today() : a.end) + 1);

  WardBillResult wBill(Admission a) {
    final d = admDays(a);
    final it = <BillItem>[BillItem('Bed ($d day${d > 1 ? 's' : ''})', d, bedRate, 'bed'), BillItem('Nursing care', d, nurseRate, 'nur')];
    for (final o in a.orders.where((o) => o.src == 'int' && o.given.isNotEmpty)) {
      final f = drugById(o.did);
      if (f != null) it.add(BillItem('${f.g} ${f.st} (given)', o.given.length, f.price, 'med'));
    }
    it.addAll(a.charges);
    final sub = it.fold<double>(0, (s, i) => s + i.q * i.r);
    final adv = a.adv.fold<double>(0, (s, x) => s + x.a);
    return WardBillResult(it, sub, adv, sub - adv);
  }

  void bedIn(int bedIndex, int pid, double advance) {
    final a = Admission(id: nextAdm++, pid: pid, bed: bedIndex, date: today(), at: nowT());
    if (advance > 0) a.adv.add(Pay('Cash', advance));
    adms.add(a);
    beds[bedIndex].pid = pid;
    beds[bedIndex].adm = a.id;
    wv = a.id;
    wt = 'ord';
    touch();
    toast('Admitted. Chart opened.');
  }

  void ordAdd(Admission a, Drug f, String dose, String rt, String fq) {
    final p = patientById(a.pid);
    final w = f.pen && (p?.allergies.any((x) => RegExp('penicillin', caseSensitive: false).hasMatch(x)) ?? false);
    a.orders.add(WardOrder(did: f.id, dose: dose, rt: rt, fq: fq, src: f.src, warn: w, by: role == 'lhv' ? 'LHV' : ''));
    touch();
    if (w) toast('Allergy: ${p?.displayName ?? 'Patient'} is allergic to penicillin. Order added; please review.');
  }

  void doseGive(Admission a, int i) {
    final o = a.orders[i];
    final f = drugById(o.did);
    if (f == null) return;
    if (o.src == 'int') {
      if (f.stock < 1) {
        toast('Out of stock in the dispensary');
        return;
      }
      take(f, 1);
    }
    o.given.add('${nowT()} $who');
    touch();
    if (o.src == 'int' && f.stock < 30) toast('Low stock: ${f.stock} left');
  }

  void ordStop(Admission a, int i) {
    a.orders[i].stop = true;
    touch();
  }

  void wardObsAdd(Admission a, WardObs o) {
    if (o.bp.isEmpty && o.pu == null && o.tp == null && o.sp == null && o.nt.isEmpty) {
      toast('Enter at least one value');
      return;
    }
    a.obs.add(o);
    touch();
    if ((o.sp != null && o.sp! < 94) || (o.tp != null && o.tp! >= 39)) toast('Abnormal reading: inform the doctor');
  }

  void chAdd(Admission a, String t, double r) {
    if (t.trim().isEmpty || r < 0) {
      toast('Enter an item and amount');
      return;
    }
    a.charges.add(BillItem(t.trim(), 1, r, 'x'));
    touch();
  }

  void advAdd(Admission a, String m, double v) {
    if (v > 0) {
      a.adv.add(Pay(m, v));
      touch();
      toast('Payment recorded');
    }
  }

  /// Discharges the patient; returns the balance left due.
  double wardOut(Admission a, double payNow, String method) {
    if (payNow > 0) a.adv.add(Pay(method, payNow));
    a.end = today();
    beds[a.bed].pid = null;
    beds[a.bed].adm = null;
    final bal = wBill(a).bal;
    wv = null;
    touch();
    return bal;
  }

  // ------------------------------------------------------------- setup
  void setPreset(int i) {
    modMat = i >= 1;
    modSurg = i >= 2;
    normalise();
    touch();
  }

  // ------------------------------------------------------------- print presets
  static const List<String> kPrintKeys = ['clinic', 'doctor', 'pmdc', 'phc', 'ntn', 'address', 'patient', 'mr', 'age', 'sex', 'allergies', 'vitals', 'dx', 'signature', 'qr', 'letterRx', 'letterDx'];
  static const List<String> kPrintLocations = ['rx', 'bill', 'slip', 'letter', 'ward', 'discharge', 'day'];

  Map<String, bool> _freshPrintComp() => {
        for (final k in kPrintKeys) k: k != 'letterRx' && k != 'letterDx',
      };

  Map<String, bool> _normalizePrintComp(Map<String, bool> raw) => {
        for (final k in kPrintKeys) k: raw.containsKey(k) ? raw[k] != false : (k != 'letterRx' && k != 'letterDx'),
      };

  /// Gives every print location its own copy of the current components, once.
  void seedPrintLocations() {
    if (printLoc.isNotEmpty) return;
    final base = _normalizePrintComp(printComp);
    for (final loc in kPrintLocations) {
      printLoc[loc] = Map<String, bool>.from(base);
    }
  }

  /// Paper size saved for this print location (prescription, bill, ward, letter).
  String paperFor(String loc) {
    final own = pdef[loc] ?? '';
    if (own == 'thermal' || own == '58' || own == 'a4') return own;
    if (loc == 'slip') return paperFor('rx');
    if (loc == 'discharge') {
      final ward = pdef['ward'] ?? '';
      if (ward == 'thermal' || ward == '58' || ward == 'a4') return ward;
    }
    if (loc == 'letter' || loc == 'day' || loc == 'ward') return 'a4';
    return 'thermal';
  }

  void applyPrintLocation(String loc) {
    seedPrintLocations();
    printComp = _normalizePrintComp(printLoc[loc] ?? _freshPrintComp());
  }

  void rememberPrintLocation(String loc) {
    printLoc[loc] = _normalizePrintComp(printComp);
  }

  void beginPrint(String loc) => _printStack.add(loc);

  void endPrint() {
    if (_printStack.isNotEmpty) _printStack.removeLast();
  }

  /// Whether a component is printed for the location currently being built.
  bool printOn(String k) {
    final loc = _printStack.isNotEmpty ? _printStack.last : '';
    final raw = loc.isNotEmpty ? printLoc[loc] : null;
    final m = raw ?? printComp;
    if (m.containsKey(k)) return m[k] != false;
    return k != 'letterRx' && k != 'letterDx';
  }

  void savePrintPreset(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    printPresets[n] = Map<String, bool>.from(printComp);
    touch();
  }

  void applyPrintPreset(String name) {
    final p = printPresets[name];
    if (p == null) return;
    printComp = Map<String, bool>.from(p);
    touch();
  }

  void deletePrintPreset(String name) {
    printPresets.remove(name);
    touch();
  }

  void resetPrintComp() {
    printComp = {for (final k in printComp.keys) k: true};
    touch();
  }

  // --------------------------------------------------------------- SMS presets
  void saveSmsPreset(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    smsPresets[n] = Map<String, bool>.from(smsComp);
    touch();
  }

  void applySmsPreset(String name) {
    final p = smsPresets[name];
    if (p == null) return;
    smsComp = {for (final k in smsComp.keys) k: (p[k] ?? false)};
    touch();
  }

  void deleteSmsPreset(String name) {
    smsPresets.remove(name);
    touch();
  }

  void resetSmsComp() {
    smsComp = {
      for (final k in smsComp.keys) k: !(k == 'pmdc' || k == 'phc' || k == 'fee')
    };
    touch();
  }

  void setMod(String k, bool on) {
    if (k == 'mat') {
      modMat = on;
      if (!on) modSurg = false;
    }
    if (k == 'surg') {
      modSurg = on;
      if (on) modMat = true;
    }
    normalise();
    touch();
  }

  // ------------------------------------------------------------- appointments
  void apBook({required int pid, required String name, required String phone, required String time, required String reason}) {
    if (pid == 0 && name.trim().isEmpty) {
      toast('Enter a name, or choose an existing patient');
      return;
    }
    appts.add(Appt(id: nextAppt++, date: addDays(today(), ad), time: time.isEmpty ? '18:00' : time, pid: pid, name: name.trim(), phone: phone.trim(), reason: reason.trim().isEmpty ? 'Consultation' : reason.trim()));
    touch();
    toast('Booked');
  }

  void apSet(Appt a, String st) {
    a.st = st;
    touch();
  }

  void apIn(Appt a) {
    Patient? p = a.pid != 0 ? patientById(a.pid) : null;
    if (p == null) {
      p = Patient(id: nextPid++, mr: 'MR-${nextMR++}', tok: takeToken(), name: a.name, phone: a.phone, bill: Bill.initial(fee, paid: false), qDate: today());
      patients.add(p);
      a.pid = p.id;
    } else {
      ensureToday(p);
      p.status = 'Waiting';
    }
    a.st = 'Arrived';
    touch();
    toast('Checked in and added to the queue');
  }

  // ------------------------------------------------------------- merge
  static const List<List<String>> mgFields = [
    ['name', 'Full name'],
    ['father', 'Father or husband'],
    ['sex', 'Gender'],
    ['age', 'Age'],
    ['cnic', 'CNIC'],
    ['guard', 'Guardian'],
    ['city', 'City'],
  ];

  String fieldVal(Patient p, String k) {
    switch (k) {
      case 'name':
        return p.name;
      case 'father':
        return p.father;
      case 'sex':
        return p.sex;
      case 'age':
        return p.age == null ? '' : p.age.toString();
      case 'cnic':
        return p.cnic;
      case 'guard':
        return p.guard;
      case 'city':
        return p.city;
    }
    return '';
  }

  List<String> numsOf(Patient p) => [p.phone, ...p.phones2].where((x) => digits(x).isNotEmpty).toList();

  /// Likely duplicates: [idA, idB, reason].
  List<List<Object>> dupPairs() {
    final out = <List<Object>>[];
    for (var i = 0; i < patients.length; i++) {
      for (var j = i + 1; j < patients.length; j++) {
        final a = patients[i], b = patients[j];
        final r = <String>[];
        final na = numsOf(a), nb = numsOf(b);
        if (na.any((x) => nb.any((y) => digits(x) == digits(y)))) r.add('same phone number');
        if (a.cnic.isNotEmpty && a.cnic == b.cnic) r.add('same CNIC');
        final fa = nrm(a.name).split(' ').first, fb = nrm(b.name).split(' ').first;
        if (fa.isNotEmpty && fa == fb && (a.age == null || b.age == null || (a.age! - b.age!).abs() <= 2)) r.add('similar name and age');
        if (r.isNotEmpty) out.add([a.id, b.id, r.join(', ')]);
      }
    }
    return out;
  }

  void mgOpen(int a, int b) {
    final A = patientById(a), B = patientById(b);
    if (A == null || B == null) return;
    final pick = <String, String>{};
    for (final f in mgFields) {
      final x = fieldVal(A, f[0]), y = fieldVal(B, f[0]);
      pick[f[0]] = x.isEmpty && y.isNotEmpty ? 'b' : 'a';
    }
    final disp = <String, String>{};
    for (final n in [...numsOf(A), ...numsOf(B)]) {
      disp.putIfAbsent(digits(n), () => n);
    }
    mg = MergeSession(a: a, b: b, pick: pick, keep: 'a', ph: {for (final k in disp.keys) k: true}, disp: disp, prim: digits(A.phone).isNotEmpty ? digits(A.phone) : (disp.keys.isEmpty ? '' : disp.keys.first));
    touch();
  }

  void mgManual(int a, int b) {
    if (a == 0 || b == 0 || a == b) {
      toast('Choose two different records');
      return;
    }
    mgOpen(a, b);
  }

  void mgDo() {
    final m = mg;
    if (m == null) return;
    final A = patientById(m.a), B = patientById(m.b);
    if (A == null || B == null) return;
    final sv = m.keep == 'a' ? A : B;
    final ot = m.keep == 'a' ? B : A;
    final snapSv = sv.clone(), snapOt = ot.clone();
    String pickVal(String k) => fieldVal(m.pick[k] == 'a' ? A : B, k);
    sv.name = pickVal('name');
    sv.father = pickVal('father');
    sv.sex = pickVal('sex');
    sv.age = int.tryParse(pickVal('age'));
    sv.cnic = pickVal('cnic');
    sv.guard = pickVal('guard');
    sv.city = pickVal('city');
    final keys = m.ph.keys.where((k) => m.ph[k] == true).toList();
    final pr = keys.contains(m.prim) ? m.prim : (keys.isEmpty ? '' : keys.first);
    sv.phone = pr.isEmpty ? '' : (m.disp[pr] ?? '');
    sv.phones2 = keys.where((k) => k != pr).map((k) => m.disp[k] ?? '').toList();
    for (final a in ot.allergies) {
      if (!sv.allergies.contains(a)) sv.allergies.add(a);
    }
    for (final c in ot.chronic) {
      if (!sv.chronic.contains(c)) sv.chronic.add(c);
    }
    sv.allRec = sv.allRec || ot.allRec;
    sv.consent = sv.consent || ot.consent;
    for (final l in ot.rx) {
      if (!sv.rx.any((x) => x.id == l.id)) sv.rx.add(l);
    }
    sv.hist.addAll(ot.hist);
    sv.labs.addAll(ot.labs);
    sv.files.addAll(ot.files);
    sv.letters.addAll(ot.letters);
    sv.mat.anc.addAll(ot.mat.anc);
    sv.mat.obs.addAll(ot.mat.obs);
    sv.mat.pnc.addAll(ot.mat.pnc);
    if (sv.mat.lmp.isEmpty) sv.mat.lmp = ot.mat.lmp;
    if (!sv.mat.del.saved && ot.mat.del.saved) sv.mat.del = ot.mat.del;
    if (!sv.mat.fp.saved && ot.mat.fp.saved) sv.mat.fp = ot.mat.fp;
    if (!sv.mat.chk.sent && ot.mat.chk.sent) sv.mat.chk = ot.mat.chk;
    final movedAdm = <int>[];
    for (final a in adms) {
      if (a.pid == ot.id) {
        a.pid = sv.id;
        movedAdm.add(a.id);
      }
    }
    final movedBeds = <int>[];
    for (var i = 0; i < beds.length; i++) {
      if (beds[i].pid == ot.id) {
        beds[i].pid = sv.id;
        movedBeds.add(i);
      }
    }
    for (final ap in appts) {
      if (ap.pid == ot.id) ap.pid = sv.id;
    }
    patients.removeWhere((p) => p.id == ot.id);
    if (cur == ot.id) cur = sv.id;
    arch.insert(0, MergeArchive(sv: snapSv, ot: snapOt, movedAdm: movedAdm, movedBeds: movedBeds, at: nowT(), by: who));
    addAudit('Merged ${snapOt.mr} into ${snapSv.mr}');
    mg = null;
    touch();
    toast('Merged. You can undo this from Merge history.');
  }

  void mgUndo(int i) {
    final x = arch[i];
    final idx = patients.indexWhere((p) => p.id == x.sv.id);
    if (idx < 0) return;
    patients[idx] = x.sv.clone();
    patients.add(x.ot.clone());
    patients.sort((a, b) => a.id.compareTo(b.id));
    for (final a in adms) {
      if (x.movedAdm.contains(a.id)) a.pid = x.ot.id;
    }
    for (final b in x.movedBeds) {
      if (b >= 0 && b < beds.length) beds[b].pid = x.ot.id;
    }
    x.undone = true;
    addAudit('Undid merge of ${x.ot.mr}');
    touch();
    toast('Merge undone');
  }

  // ------------------------------------------------------------- notifications
  List<NoteItem> notes() {
    final n = <NoteItem>[];
    final q = batches.where((b) => b.st != 'ok').length;
    final low = drugs.where((f) => f.src == 'int' && f.run && !f.pend && f.stock < 30).length;
    final ex = batches.where((b) => b.st == 'ok' && b.exp.isNotEmpty && dayDiff(today(), '${b.exp}-28') <= 90 && !expired(b)).length;
    final exd = batches.where((b) => b.st == 'ok' && expired(b) && b.qty > 0).length;
    if (q > 0) n.add(NoteItem('Quarantined batches', '$q cannot be dispensed', () => goTo('dispensary', 'stock')));
    if (exd > 0) n.add(NoteItem('Expired stock', '$exd batch(es) past expiry', () => goTo('dispensary', 'stock')));
    if (ex > 0) n.add(NoteItem('Expiring soon', '$ex batch(es) within 90 days', () => goTo('desk', 'rep', 'near')));
    if (low > 0) n.add(NoteItem('Low stock', '$low medicine(s) below 30', () => goTo('dispensary', 'dir')));
    for (final c in creds) {
      if (c.exp.isNotEmpty) {
        final d = dayDiff(today(), c.exp);
        if (d <= 60) n.add(NoteItem(d < 0 ? 'Expired: ${c.k}' : 'Renew: ${c.k}', d < 0 ? 'Past its expiry date' : 'Expires in $d days', () => goTo('desk', 'svc')));
      }
    }
    final fu = patients.where((p) => p.fuDate.isNotEmpty && dayDiff(today(), p.fuDate) <= 2).length;
    if (fu > 0) n.add(NoteItem('Follow-ups due', '$fu patient(s) to remind', () => goTo('queue')));
    final inc = patients.where((p) => missing(p).isNotEmpty).length;
    if (inc > 0) n.add(NoteItem('Incomplete records', '$inc record(s) missing details PHC expects', () => goTo('reg')));
    final due = patients.where((p) => p.bill.closed && totals(p).bal > 0).length;
    if (due > 0) n.add(NoteItem('Unpaid balances', '$due bill(s) with a balance', () => goTo('desk', 'day')));
    return n;
  }

  // ------------------------------------------------------------- day close
  Map<String, double> collectionsToday() {
    final t = today();
    final m = <String, double>{};
    void add(Pay x) {
      if (x.d == t) m[x.m] = (m[x.m] ?? 0) + x.a;
    }

    for (final p in patients) {
      for (final x in p.bill.pay) {
        add(x);
      }
    }
    for (final a in adms) {
      for (final x in a.adv) {
        add(x);
      }
    }
    return m;
  }

  List<Expense> get expensesToday => expenses.where((e) => e.d == today()).toList();

  double get cashExpected {
    final m = collectionsToday();
    final ex = expensesToday.fold<double>(0, (a, b) => a + b.a);
    return (m['Cash'] ?? 0) - ex;
  }

  void exAdd(String t, double a) {
    if (t.trim().isEmpty || a <= 0) {
      toast('Enter what it was and the amount');
      return;
    }
    expenses.add(Expense(t.trim(), a));
    touch();
  }

  void dayClose(double counted) {
    final cash = cashExpected;
    dayClosed = DayClosed(counted, cash, nowT(), today());
    addAudit('Day closed, cash counted ${fmtNum(counted)} of ${fmtNum(cash)} expected');
    touch();
    toast('Day closed');
  }

  // ------------------------------------------------------------- staff
  void staffAdd(String n, String r) {
    if (n.trim().isEmpty) {
      toast('Enter a name');
      return;
    }
    staff.add(Staff(n.trim(), r, true));
    addAudit('Added account: ${n.trim()}');
    touch();
  }

  // ------------------------------------------------------------- backup
  Map<String, dynamic> toJson() => {
        'v': 1,
        'patients': patients.map((e) => e.toJson()).toList(),
        'drugs': drugs.map((e) => e.toJson()).toList(),
        'batches': batches.map((e) => e.toJson()).toList(),
        'purchases': purchases.map((e) => e.toJson()).toList(),
        'alerts': alerts.map((e) => e.toJson()).toList(),
        'appts': appts.map((e) => e.toJson()).toList(),
        'adms': adms.map((e) => e.toJson()).toList(),
        'beds': beds.map((e) => e.toJson()).toList(),
        'ops': ops.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'staff': staff.map((e) => e.toJson()).toList(),
        'creds': creds.map((e) => e.toJson()).toList(),
        'saved': saved.map((e) => e.toJson()).toList(),
        'arch': arch.map((e) => e.toJson()).toList(),
        'audit': audit,
        'clinic': clinic.toJson(),
        'fee': fee,
        'bedRate': bedRate,
        'nurseRate': nurseRate,
        'procs': procs.map((e) => e.toJson()).toList(),
        'modMat': modMat,
        'modSurg': modSurg,
        'lhvMode': lhvMode,
        'ready': ready,
        'pdef': pdef,
        'printComp': printComp,
        'printPresets': printPresets,
        'printLoc': printLoc,
        'wipedAt': wipedAt,
        'savedAt': savedAt,
        'smsComp': smsComp,
        'smsPresets': smsPresets,
        'cloudUrl': cloudUrl,
        'cloudSecret': cloudSecret,
        'cloudAuto': cloudAuto,
        'insAdmin': insAdmin,
        'showSample': showSample,
        'dark': dark,
        'role': role,
        'nextMR': nextMR,
        'nextTok': nextTok,
        'tokDate': tokDate,
        'nextPid': nextPid,
        'nextAppt': nextAppt,
        'nextAdm': nextAdm,
        'bid': bid,
        'rcpt': rcpt,
        'dayClosed': dayClosed?.toJson(),
        'lastBk': lastBk,
      };

  void loadJson(Map<String, dynamic> j) {
    dataRev++;
    patients = jlist(j['patients'], Patient.fromJson);
    _ensureUids();
    drugs = jlist(j['drugs'], Drug.fromJson);
    batches = jlist(j['batches'], Batch.fromJson);
    purchases = jlist(j['purchases'], Purchase.fromJson);
    alerts = jlist(j['alerts'], BatchAlert.fromJson);
    appts = jlist(j['appts'], Appt.fromJson);
    adms = jlist(j['adms'], Admission.fromJson);
    beds = jlist(j['beds'], Bed.fromJson);
    while (beds.length < 2) {
      beds.add(Bed(beds.length + 1));
    }
    ops = jlist(j['ops'], Op.fromJson);
    expenses = jlist(j['expenses'], Expense.fromJson);
    staff = jlist(j['staff'], Staff.fromJson);
    creds = jlist(j['creds'], Cred.fromJson);
    saved = jlist(j['saved'], SavedReport.fromJson);
    arch = jlist(j['arch'], MergeArchive.fromJson);
    audit = jls(j['audit']);
    clinic = ClinicProfile.fromJson(jmap(j['clinic']));
    fee = jd(j['fee'], 1000);
    bedRate = jd(j['bedRate'], 2500);
    nurseRate = jd(j['nurseRate'], 500);
    final pl = jlist(j['procs'], ProcItem.fromJson);
    procs = pl.isEmpty ? seedProcs() : pl;
    modMat = jb(j['modMat']);
    modSurg = jb(j['modSurg']);
    lhvMode = js(j['lhvMode'], 'protocol');
    ready = {for (final e in jmap(j['ready']).entries) e.key: e.value == true};
    final pd = jmap(j['pdef']);
    pdef = {
      'rx': js(pd['rx'], 'thermal'),
      'bill': js(pd['bill'], 'thermal'),
      'ward': js(pd['ward'], 'a4'),
      'letter': js(pd['letter'], 'a4'),
      'after': js(pd['after'], 'both'),
    };
    final pc = jmap(j['printComp']);
    printComp = _normalizePrintComp({
      for (final k in kPrintKeys)
        if (pc.containsKey(k)) k: pc[k] == true,
    });
    printPresets = {
      for (final e in jmap(j['printPresets']).entries)
        if (e.value is Map) e.key: _normalizePrintComp({for (final c in jmap(e.value).entries) c.key: c.value == true})
    };
    printLoc = {
      for (final e in jmap(j['printLoc']).entries)
        if (e.value is Map) e.key: _normalizePrintComp({for (final c in jmap(e.value).entries) c.key: c.value == true})
    };
    wipedAt = js(j['wipedAt']);
    final storedSaved = js(j['savedAt']);
    if (storedSaved.isNotEmpty) savedAt = storedSaved;
    final sc = jmap(j['smsComp']);
    smsComp = {
      for (final k in ['greeting', 'clinic', 'doctor', 'pmdc', 'phc', 'patient', 'dx', 'rx', 'dose', 'follow', 'fee', 'contact'])
        k: sc.containsKey(k) ? (sc[k] == true) : (k == 'pmdc' || k == 'phc' || k == 'fee' ? false : true)
    };
    smsPresets = {
      for (final e in jmap(j['smsPresets']).entries)
        if (e.value is Map) e.key: {for (final c in jmap(e.value).entries) c.key: c.value == true}
    };
    cloudUrl = js(j['cloudUrl']);
    cloudSecret = js(j['cloudSecret']);
    crypto.setSharedSecret(cloudSecret);
    cloudAuto = jb(j['cloudAuto']);
    insAdmin = jb(j['insAdmin']);
    showSample = jb(j['showSample'], true);
    dark = jb(j['dark']);
    role = js(j['role'], 'all');
    nextMR = ji(j['nextMR'], 1001);
    nextTok = ji(j['nextTok'], 1);
    tokDate = js(j['tokDate']);
    nextPid = ji(j['nextPid'], 1);
    nextAppt = ji(j['nextAppt'], 1);
    nextAdm = ji(j['nextAdm'], 1);
    bid = ji(j['bid']);
    rcpt = ji(j['rcpt'], 1);
    dayClosed = j['dayClosed'] is Map ? DayClosed.fromJson(jmap(j['dayClosed'])) : null;
    lastBk = js(j['lastBk']);
    // keep counters ahead of what exists
    for (final p in patients) {
      if (p.id >= nextPid) nextPid = p.id + 1;
    }
    for (final a in arch) {
      if (a.ot.id >= nextPid) nextPid = a.ot.id + 1;
      if (a.sv.id >= nextPid) nextPid = a.sv.id + 1;
    }
    for (final a in appts) {
      if (a.id >= nextAppt) nextAppt = a.id + 1;
    }
    for (final a in adms) {
      if (a.id >= nextAdm) nextAdm = a.id + 1;
    }
    for (final b in batches) {
      if (b.id > bid) bid = b.id;
    }
    _repairMrNumbers();
    restockAll();
    normalise();
  }

  Future<void> init() async {
    final map = await storage.load();
    if (map != null) {
      loadJson(map);
    } else if (kPrivateBuild) {
      _clearData(); // private installs start empty
    } else {
      loadDemo(); // public build starts with sample data
    }
    _applyBuildDefaults();
    seedPrintLocations();
    ready0 = true;
    await saveNow();
  }

  /// Applies the cloud URL/secret embedded at build time (private builds only).
  void _applyBuildDefaults() {
    if (kCloudUrl.isNotEmpty && cloudUrl.isEmpty) {
      cloudUrl = kCloudUrl;
      cloudSecret = kCloudSecret;
      crypto.setSharedSecret(cloudSecret);
    }
    if (kCloudUrl.isNotEmpty) cloudAuto = true; // keep devices in sync
  }

  void loadDemo() {
    dataRev++;
    seedInto(this);
    _ensureUids();
    normalise();
  }

  /// Gives every patient a stable uid + timestamp (for cross-device merging).
  void _ensureUids() {
    for (final p in patients) {
      if (p.uid.isEmpty) p.uid = randomHex(16);
      if (p.updated.isEmpty) p.updated = DateTime.now().toIso8601String();
    }
  }

  /// Decrypts a cloud blob into a state map.
  Future<Map<String, dynamic>?> decryptBlob(String blob) async {
    try {
      final plain = await crypto.decryptString(blob.trim());
      final j = jsonDecode(plain);
      if (j is Map) return Map<String, dynamic>.from(j);
    } catch (_) {}
    return null;
  }

  /// Merges another snapshot: patients are matched by `uid` and the newer
  /// `updated` timestamp wins. Local settings are kept. Returns added/changed.
  /// Merges a list of records keyed by a stable natural key. When [preferCloud]
  /// is true (the cloud copy is newer as a whole) conflicting records come from
  /// the cloud, otherwise the local version is kept.
  ({List<T> list, int added, int changed}) _mergeList<T>(
    List<T> local,
    List<T> incoming,
    Map<String, dynamic> Function(T) toJson,
    String Function(Map<String, dynamic>) key,
    bool preferCloud,
  ) {
    final out = <T>[...local];
    final idx = <String, int>{};
    for (var i = 0; i < out.length; i++) {
      final k = key(toJson(out[i]));
      if (k.isNotEmpty) idx[k] = i;
    }
    var added = 0, changed = 0;
    for (final x in incoming) {
      final k = key(toJson(x));
      if (k.isEmpty) continue;
      final i = idx[k];
      if (i == null) {
        idx[k] = out.length;
        out.add(x);
        added++;
      } else if (preferCloud) {
        out[i] = x;
        changed++;
      }
    }
    return (list: out, added: added, changed: changed);
  }

  /// Merges another snapshot into this one.
  ///  - Patients are matched by `uid`; the newer `updated` wins. Incoming ids/MR
  ///    numbers that collide with an existing patient are re-numbered so records
  ///    from two devices never point at the wrong person.
  ///  - Appointments, admissions, drugs, batches, purchases, ops, expenses, saved
  ///    reports and the audit log are merged by natural key (union); when the
  ///    cloud copy is newer as a whole, its version of a conflicting record is
  ///    taken.
  /// True when [iso] is missing or earlier than [cutoff]. Undated records count
  /// as pre-wipe so a wiped clinic does not pick them back up.
  bool _before(String iso, String cutoff) {
    final c = DateTime.tryParse(cutoff);
    if (c == null) return false;
    final t = DateTime.tryParse(iso);
    if (t == null) return true;
    return t.isBefore(c);
  }

  /// A snapshot that does not know about this wipe, and was saved before it,
  /// must not be merged. The upload clock is ignored: a stale upload can receive
  /// a new timestamp and would otherwise restore the wiped clinic.
  bool _snapshotPredatesWipe(Map<String, dynamic> other, String snapshotAt) {
    if (wipedAt.isEmpty) return false;
    final incomingWiped = js(other['wipedAt']);
    if (incomingWiped.isNotEmpty && !_before(incomingWiped, wipedAt)) return false;
    final saved = js(other['savedAt']);
    // A save from after the wipe can carry records created since.
    if (saved.isNotEmpty && !_before(saved, wipedAt)) return false;
    // No clocks in the payload: this is the previous backup. A newer upload
    // time (snapshotAt) must not bring it back.
    return snapshotAt.isEmpty || saved.isEmpty || _before(saved, wipedAt);
  }

  /// The wiped snapshot replaces this device's clinic. Local leftovers are
  /// removed even if a previous sync re-saved them after the wipe.
  void _adoptWipe(String at) {
    if (wipedAt.isNotEmpty && !_before(wipedAt, at)) return;
    patients.clear();
    appts.clear();
    adms.clear();
    ops.clear();
    expenses.clear();
    arch.clear();
    audit.clear();
    saved.clear();
    drugs.clear();
    batches.clear();
    purchases.clear();
    dayClosed = null;
    beds = [Bed(1), Bed(2)];
    nextMR = 1001;
    nextTok = 1;
    tokDate = '';
    nextPid = 1;
    nextAppt = 1;
    nextAdm = 1;
    rcpt = 1;
    bid = 0;
    showSample = false;
    cur = null;
    edit = null;
    wv = null;
    mg = null;
    wipedAt = at;
  }

  /// Keep MR numbers unique and the counter ahead of every patient.
  bool _repairMrNumbers() {
    final seen = <String>{};
    var n = nextMR < 1001 ? 1001 : nextMR;
    var changed = false;
    for (final p in patients) {
      final mr = p.mr.trim();
      final match = RegExp(r'^MR-(\d+)$').firstMatch(mr);
      final duplicate = mr.isEmpty || !seen.add(mr);
      if (!duplicate) {
        if (match != null) {
          final v = int.tryParse(match.group(1)!) ?? 0;
          if (v >= n) n = v + 1;
        }
        continue;
      }
      while (seen.contains('MR-$n')) {
        n++;
      }
      p.mr = 'MR-$n';
      seen.add(p.mr);
      n++;
      changed = true;
    }
    if (n != nextMR) changed = true;
    nextMR = n;
    return changed;
  }

  List<int> mergeCloud(Map<String, dynamic> other, {bool preferCloud = false, String snapshotAt = ''}) {
    final incomingWiped = js(other['wipedAt']);
    final adopted = incomingWiped.isNotEmpty && (wipedAt.isEmpty || _before(wipedAt, incomingWiped));
    if (adopted) _adoptWipe(incomingWiped);
    if (_snapshotPredatesWipe(other, snapshotAt)) {
      final repaired = _repairMrNumbers();
      if (adopted || repaired) {
        dataRev++;
        touch();
      }
      return [adopted ? 1 : 0, 0];
    }
    final incomingPatients = jlist(other['patients'], Patient.fromJson);
    final byUid = {for (final p in patients) p.uid: p};
    var added = 0, changed = 0;
    var maxId = patients.fold<int>(0, (m, p) => p.id > m ? p.id : m);
    final idMap = <int, int>{};

    for (final op in incomingPatients) {
      if (op.uid.isEmpty) continue;
      if (wipedAt.isNotEmpty && _before(op.updated, wipedAt)) continue;
      final ex = byUid[op.uid];
      if (ex == null) {
        // A different person already uses this id on this device — re-number.
        if (patients.any((p) => p.id == op.id) || idMap.containsKey(op.id)) {
          final nid = ++maxId;
          idMap[op.id] = nid;
          op.id = nid;
        } else if (op.id > maxId) {
          maxId = op.id;
        }
        // Avoid duplicate MR numbers across devices.
        if (op.mr.isNotEmpty && patients.any((p) => p.mr == op.mr)) {
          var n = nextMR;
          while (patients.any((p) => p.mr == 'MR-$n')) {
            n++;
          }
          op.mr = 'MR-$n';
          nextMR = n + 1;
        }
        patients.add(op);
        byUid[op.uid] = op;
        added++;
      } else {
        final a = DateTime.tryParse(ex.updated) ?? DateTime(2000);
        final b = DateTime.tryParse(op.updated) ?? DateTime(2000);
        if (b.isAfter(a)) {
          // Keep this device's id/MR so local references stay valid.
          op.id = ex.id;
          if (ex.mr.isNotEmpty) op.mr = ex.mr;
          final i = patients.indexOf(ex);
          if (i >= 0) {
            patients[i] = op;
            byUid[op.uid] = op;
            changed++;
          }
        }
      }
    }
    if (maxId >= nextPid) nextPid = maxId + 1;

    // Lists from a snapshot that does not carry this wipe are the old clinic.
    // Patients created after the wipe were already kept above.
    final trustLists = wipedAt.isEmpty || (incomingWiped.isNotEmpty && !_before(incomingWiped, wipedAt));
    if (!trustLists) {
      final repaired = _repairMrNumbers();
      if (added > 0 || changed > 0 || adopted || repaired) {
        _ensureUids();
        normalise();
        dataRev++;
        touch();
      }
      return [added, changed];
    }

    // Appointments (remap patient ids of incoming walk-ins).
    final inAppts = jlist(other['appts'], Appt.fromJson);
    for (final a in inAppts) {
      if (idMap.containsKey(a.pid)) a.pid = idMap[a.pid]!;
    }
    final ma = _mergeList<Appt>(appts, inAppts, (x) => x.toJson(), (j) => '${j['date']}|${j['time']}|${j['pid']}|${j['phone']}|${j['name']}', preferCloud);
    appts = ma.list;
    added += ma.added;
    changed += ma.changed;

    // Admissions.
    final inAdms = jlist(other['adms'], Admission.fromJson);
    for (final a in inAdms) {
      if (idMap.containsKey(a.pid)) a.pid = idMap[a.pid]!;
    }
    final mad = _mergeList<Admission>(adms, inAdms, (x) => x.toJson(), (j) => '${j['pid']}|${j['date']}|${j['at']}', preferCloud);
    adms = mad.list;
    added += mad.added;
    changed += mad.changed;

    // Dispensary: drugs by id, batches by drug+batch no+expiry, purchases by content.
    final mdrug = _mergeList<Drug>(drugs, jlist(other['drugs'], Drug.fromJson), (x) => x.toJson(), (j) => '${j['id']}', preferCloud);
    drugs = mdrug.list;
    added += mdrug.added;
    changed += mdrug.changed;
    final mb = _mergeList<Batch>(batches, jlist(other['batches'], Batch.fromJson), (x) => x.toJson(), (j) => '${j['did']}|${j['no']}|${j['exp']}', preferCloud);
    batches = mb.list;
    added += mb.added;
    changed += mb.changed;
    final mp = _mergeList<Purchase>(purchases, jlist(other['purchases'], Purchase.fromJson), (x) => x.toJson(), (j) => '${j['did']}|${j['date']}|${j['supplier']}|${j['qty']}|${j['unit']}', preferCloud);
    purchases = mp.list;
    added += mp.added;
    changed += mp.changed;

    // Other records.
    final mo = _mergeList<Op>(ops, jlist(other['ops'], Op.fromJson), (x) => x.toJson(), (j) => '${j['pn']}|${j['pr']}|${j['su']}|${j['an']}', preferCloud);
    ops = mo.list;
    added += mo.added;
    changed += mo.changed;
    final me = _mergeList<Expense>(expenses, jlist(other['expenses'], Expense.fromJson), (x) => x.toJson(), (j) => '${j['t']}|${j['d']}|${j['a']}', preferCloud);
    expenses = me.list;
    added += me.added;
    changed += me.changed;
    final ms = _mergeList<SavedReport>(saved, jlist(other['saved'], SavedReport.fromJson), (x) => x.toJson(), (j) => '${j['n']}', preferCloud);
    saved = ms.list;
    added += ms.added;
    changed += ms.changed;

    // Audit log: union of entries.
    final have = audit.toSet();
    for (final e in jls(other['audit'])) {
      if (e.isNotEmpty && have.add(e)) added++;
    }
    final repaired = _repairMrNumbers();
    if (added > 0 || changed > 0 || adopted || repaired) {
      _ensureUids();
      normalise();
      dataRev++;
      touch();
    }
    return [added, changed];
  }

  /// Remove demo patients and records but keep medicines, tariff and settings.
  void startFresh() {
    patients = [];
    appts = [];
    adms = [];
    beds = [Bed(1), Bed(2)];
    ops = [];
    expenses = [];
    arch = [];
    audit = [];
    saved = [];
    dayClosed = null;
    nextMR = 1001;
    nextTok = 1;
    tokDate = '';
    nextPid = 1;
    nextAppt = 1;
    nextAdm = 1;
    rcpt = 1;
    showSample = false;
    cur = null;
    edit = null;
    wv = null;
    mg = null;
    addAudit('Demo records removed');
    touch();
    toast('Demo patients and records removed');
  }

  /// Wipe everything: patients, records, AND the dispensary catalogue/stock.
  /// Keeps the clinic profile, tariff, accounts and print/sms settings.
  Future<void> wipeAll() async {
    syncGen++;
    _cloudBusy = true;
    wipedAt = DateTime.now().toUtc().toIso8601String();
    patients = [];
    appts = [];
    adms = [];
    beds = [Bed(1), Bed(2)];
    ops = [];
    expenses = [];
    arch = [];
    audit = [];
    saved = [];
    drugs = [];
    batches = [];
    purchases = [];
    dayClosed = null;
    nextMR = 1001;
    nextTok = 1;
    tokDate = '';
    nextPid = 1;
    nextAppt = 1;
    nextAdm = 1;
    rcpt = 1;
    bid = 0;
    showSample = false;
    cur = null;
    edit = null;
    wv = null;
    mg = null;
    addAudit('All clinic data wiped');
    touch();
    try {
      await saveNow();
      // Replace the cloud backup with this empty clinic. A later sync must not
      // merge the previous backup back in.
      if (cloudAuto && cloudUrl.isNotEmpty && onAutoCloud != null) {
        await onAutoCloud!();
      }
    } finally {
      _cloudBusy = false;
    }
    toast('All clinic data wiped — you can start fresh');
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), () {
      saveNow();
    });
  }

  /// True while the demo account is signed in: sample data lives in memory and
  /// is never written to disk or the cloud.
  bool demoMode = false;

  Future<void> saveNow() async {
    if (demoMode) return; // demo changes are never persisted
    savedAt = DateTime.now().toIso8601String();
    await storage.save(toJson());
    dirty = false;
    chrome.value++;
    // Automatic cloud backup (at most once every 30 s).
    if (cloudAuto && cloudUrl.isNotEmpty && onAutoCloud != null && !_cloudBusy) {
      final last = DateTime.tryParse(cloudAt) ?? DateTime(2000);
      if (DateTime.now().difference(last).inSeconds >= 30) {
        _cloudBusy = true;
        onAutoCloud!().whenComplete(() => _cloudBusy = false);
      }
    }
  }

  /// Enter demo mode: load sample data in memory without touching real data.
  Future<void> enterDemo() async {
    if (demoMode) return;
    demoMode = true;
    loadDemo();
    notifyListeners();
  }

  /// Leave demo mode and reload the saved real data.
  Future<void> exitDemo() async {
    if (!demoMode) return;
    demoMode = false;
    final map = await storage.load();
    if (map != null) {
      loadJson(map);
    } else {
      _clearData();
    }
    normalise();
    notifyListeners();
  }

  void _clearData() {
    dataRev++;
    patients = [];
    appts = [];
    adms = [];
    beds = [Bed(1), Bed(2)];
    ops = [];
    expenses = [];
    arch = [];
    audit = [];
    saved = [];
    drugs = [];
    batches = [];
    purchases = [];
    nextMR = 1001;
    nextTok = 1;
    tokDate = '';
    nextPid = 1;
    nextAppt = 1;
    nextAdm = 1;
    rcpt = 1;
    cur = null;
    edit = null;
    wv = null;
    mg = null;
  }

  String exportAllJson() => const JsonEncoder.withIndent(' ').convert(toJson());

  /// Encrypted export (base64). For cloud storage / off-device backup.
  Future<String> exportEncrypted() async =>
      await crypto.encryptString(const JsonEncoder.withIndent(' ').convert(toJson()));

  /// Restores state from an encrypted blob produced by [exportEncrypted].
  Future<bool> restoreEncrypted(String blob) async {
    try {
      final plain = await crypto.decryptString(blob.trim());
      final j = jsonDecode(plain);
      if (j is Map) {
        loadJson(Map<String, dynamic>.from(j));
        normalise();
        await saveNow();
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// FHIR-ish structured export: a Bundle of Patient and Condition resources.
  /// This is a starting point for HL7 FHIR / HIMS interoperability, not a full
  /// certified FHIR bundle.
  String exportFhir() {
    final entry = <Map<String, dynamic>>[];
    for (final p in patients) {
      final phones = [p.phone, ...p.phones2].where((x) => digits(x).isNotEmpty).map((x) => {'system': 'phone', 'value': digits(x)}).toList();
      final patient = <String, dynamic>{
        'resourceType': 'Patient',
        'id': p.mr,
        'name': [{'text': p.displayName, if (p.father.isNotEmpty) 'family': p.father}],
        'gender': p.sex == 'Male' ? 'male' : (p.sex == 'Female' ? 'female' : 'unknown'),
        if (p.age != null) 'birthDate': '${DateTime.now().year - p.age!}',
        'telecom': phones,
        if (p.cnic.isNotEmpty) 'identifier': [{'system': 'urn:oid:2.16.840.1.113883.4.814', 'value': digits(p.cnic)}],
        if (p.city.isNotEmpty) 'address': [{'text': p.city}],
      };
      entry.add({'resource': patient});
      for (final d in p.dxs) {
        if (d.text.isEmpty && d.code.isEmpty) continue;
        entry.add({
          'resource': {
            'resourceType': 'Condition',
            'subject': {'reference': 'Patient/${p.mr}'},
            'code': {
              if (d.code.isNotEmpty) 'coding': [{'system': 'http://hl7.org/fhir/sid/icd-10', 'code': d.code}],
              'text': d.text.isEmpty ? d.code : d.text,
            },
          },
        });
      }
    }
    final bundle = {'resourceType': 'Bundle', 'type': 'collection', 'entry': entry};
    return const JsonEncoder.withIndent(' ').convert(bundle);
  }

  Future<List<Map<String, String>>> listBackups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(kBackupKey);
      if (raw == null) return [];
      final l = jsonDecode(raw) as List;
      return l.map((e) => {'at': js((e as Map)['at']), 'json': js(e['json'])}).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> backupNow() async {
    if (demoMode) return;
    final l = await listBackups();
    final encJson = await crypto.encryptString(jsonEncode(toJson()));
    l.insert(0, {'at': stampNow(), 'json': encJson});
    while (l.length > 3) {
      l.removeLast();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kBackupKey, jsonEncode(l));
      lastBk = stampNow();
      addAudit('Backup created');
      touch();
      toast('Backup saved on this device');
    } catch (_) {
      toast('The backup could not be saved. Use Export all data instead.');
    }
  }

  /// Restore from backup text (encrypted or plaintext). Returns an error message or null.
  Future<String?> restoreFromText(String text) async {
    Map<String, dynamic>? j;
    try {
      final plain = await crypto.decryptString(text);
      final d = jsonDecode(plain);
      if (d is Map) j = Map<String, dynamic>.from(d);
    } catch (_) {}
    j ??= (() {
      try {
        final d = jsonDecode(text);
        return d is Map ? Map<String, dynamic>.from(d) : null;
      } catch (_) {
        return null;
      }
    })();
    if (j == null || j['patients'] == null) return 'This does not look like a clinic backup.';
    loadJson(j);
    addAudit('Data restored from a backup');
    touch();
    return null;
  }
}
