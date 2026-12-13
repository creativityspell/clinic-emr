import '../core/util.dart';
import 'app_state.dart';
import 'constants.dart';
import 'models.dart';

/// Fills [s] with the demo clinic from the prototype (5 patients, medicines, stock, appointments).
void seedInto(AppState s) {
  final t = today();
  s.fee = 1000;
  s.bedRate = 2500;
  s.nurseRate = 500;
  s.procs = seedProcs();
  s.clinic = ClinicProfile();
  s.modMat = false;
  s.modSurg = false;
  s.lhvMode = 'protocol';
  s.ready = {};
  s.pdef = {'rx': 'thermal', 'bill': 'thermal', 'ward': 'a4', 'after': 'both'};
  s.insAdmin = false;
  s.showSample = true;
  s.drugs = seedDrugs();
  s.alerts = [];
  s.adms = [];
  s.beds = [Bed(1), Bed(2)];
  s.ops = [];
  s.expenses = [];
  s.arch = [];
  s.audit = [];
  s.saved = [];
  s.dayClosed = null;
  s.rcpt = 1;
  s.wv = null;
  s.mg = null;
  s.cur = null;
  s.edit = null;

  Bill paidBill() => Bill.initial(s.fee, paid: true);

  final p1 = Patient(
    id: 1, mr: 'MR-1001', tok: 1, name: 'Ayesha Bibi', father: 'Abdul Rehman', sex: 'Female', age: 34, cnic: '35202-1234567-8', phone: '0300 1234567', city: 'Lahore', allRec: true, consent: false,
    bill: paidBill(), qDate: t, fuDate: t,
    hist: [HistEntry(d: addDays(t, -40), dx: 'Gastritis', note: 'Omeprazole 20 mg for 14 days', total: 1450)],
  );
  final p2 = Patient(
    id: 2, mr: 'MR-1002', tok: 2, name: 'Muhammad Ali', father: 'Rashid Ahmad', sex: 'Male', age: 52, cnic: '35201-7654321-1', phone: '0321 7654321', city: 'Lahore', visit: 'Follow-up', allergies: ['Penicillin'], allRec: true, consent: true, chronic: ['Hypertension'],
    vitals: {'sys': 152, 'dia': 96, 'pulse': 88, 'temp': 36.8, 'rr': 18, 'spo2': 97, 'wt': 82, 'ht': 170}, vby: 'Nurse',
    bill: paidBill(), qDate: t, fuDate: addDays(t, -1),
    hist: [
      HistEntry(d: addDays(t, -30), dx: 'Hypertension follow-up', note: 'Amlodipine 5 mg continued', total: 1000),
      HistEntry(d: addDays(t, -62), dx: 'Hypertension', note: 'Started Amlodipine 5 mg', total: 1250),
    ],
  );
  final p3 = Patient(
    id: 3, mr: 'MR-1003', tok: 3, name: 'Hina Khan', father: 'Imran Khan', sex: 'Female', age: 8, guard: 'Imran Khan, 35202-1112223-4', phone: '0333 9988776', city: 'Kasur', allRec: true, consent: true,
    bill: paidBill(), qDate: t, fuDate: addDays(t, 3),
    hist: [HistEntry(d: addDays(t, -90), dx: 'Viral URTI', note: 'Paracetamol, rest, fluids', total: 1100)],
  );
  final p4 = Patient(id: 4, mr: 'MR-1004', tok: 4, name: 'Ayesha Bibi', father: 'Abdul Rahman', sex: 'Female', age: 34, phone: '0345 5551234', city: 'Lahore', bill: paidBill(), qDate: t);
  final p5 = Patient(id: 5, mr: 'MR-1005', tok: 5, phone: '0300 1234567', bill: paidBill(), qDate: t);
  s.patients = [p1, p2, p3, p4, p5];
  s.nextPid = 6;
  s.nextMR = 1006;
  s.nextTok = 6;
  s.tokDate = t;

  s.appts = [
    Appt(id: 1, date: t, time: '17:00', pid: 1, reason: 'Follow-up'),
    Appt(id: 2, date: t, time: '17:30', pid: 3, reason: 'Cough for 5 days'),
    Appt(id: 3, date: t, time: '18:15', pid: 0, name: 'Sadia Noor', phone: '0301 5559988', reason: 'New patient, fever'),
    Appt(id: 4, date: addDays(t, 1), time: '10:00', pid: 2, reason: 'Blood pressure check'),
  ];
  s.nextAppt = 5;

  s.creds = [
    Cred('PMDC registration (doctor)', '2027-06-30'),
    Cred('PHC licence', '2026-12-20'),
    Cred('PNMC registration (LHV)', ''),
    Cred('Dispensary register reviewed', ''),
  ];
  s.staff = [
    Staff('Dr [Doctor Name]', 'Doctor', true),
    Staff('Receptionist / Dispenser', 'Receptionist', true),
    Staff('LHV', 'LHV', true),
    Staff('Nurse', 'Nurse', true),
  ];

  // stock batches: one per dispensary medicine, then a few more so reports have something to show
  s.batches = [];
  var bid = 0;
  for (final f in s.drugs.where((d) => d.src == 'int')) {
    bid++;
    final dtl = bid % 3 == 0;
    s.batches.add(Batch(
      id: bid, did: f.id, no: 'B${200 + bid}', exp: '2027-${two(2 + bid % 9)}', qty: f.stock, cost: (f.price * .7).roundToDouble(),
      inv: true, reg: true, alert: true, dtl: dtl, ref: dtl ? 'DTL-${1000 + bid}' : '',
    ));
  }
  const extra = [
    ['d1', 'B310', '2026-12', 120],
    ['d3', 'B311', '2026-12', 60],
    ['d4', 'B312', '2027-01', 80],
    ['d5', 'B313', '2026-11', 15],
    ['d2', 'B314', '2026-10', 40],
    ['d11', 'B315', '2027-01', 90],
    ['d12', 'B316', '2027-02', 70],
    ['d13', 'B317', '2026-12', 20],
    ['d15', 'B318', '2027-03', 50],
    ['d16', 'B319', '2026-12', 12],
    ['d14', 'B320', '2027-01', 10],
    ['d1', 'B321', '2027-05', 300],
  ];
  for (final e in extra) {
    final f = s.drugById(e[0] as String);
    if (f == null) continue;
    bid++;
    s.batches.add(Batch(id: bid, did: f.id, no: e[1] as String, exp: e[2] as String, qty: e[3] as int, cost: (f.price * .7).roundToDouble(), inv: true, reg: true, alert: true, dtl: false));
  }
  s.bid = bid;
  s.restockAll();
}
