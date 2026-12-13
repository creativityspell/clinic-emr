// Data records. Everything here can be written to and read from JSON so the
// whole clinic database is saved on the device and can be backed up.
import '../core/util.dart';

String js(dynamic v, [String d = '']) => v == null ? d : v.toString();
int ji(dynamic v, [int d = 0]) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? d;
  return d;
}

int? jin(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

double jd(dynamic v, [double d = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? d;
  return d;
}

double? jdn(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

bool jb(dynamic v, [bool d = false]) => v is bool ? v : d;
List<String> jls(dynamic v) => v is List ? v.map((e) => e.toString()).toList() : <String>[];
List<T> jlist<T>(dynamic v, T Function(Map<String, dynamic> j) f) =>
    v is List ? v.map((e) => f(Map<String, dynamic>.from(e as Map))).toList() : <T>[];
Map<String, dynamic> jmap(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

// ---------------------------------------------------------------- money

class Pay {
  String m;
  double a;
  String d; // date of the payment, yyyy-MM-dd
  Pay(this.m, this.a, [String? d]) : d = d ?? today();
  Map<String, dynamic> toJson() => {'m': m, 'a': a, 'd': d};
  factory Pay.fromJson(Map<String, dynamic> j) => Pay(js(j['m'], 'Cash'), jd(j['a']), js(j['d'], today()));
}

/// k: fee | rx | proc | bed | nur | med | x
class BillItem {
  String t;
  int q;
  double r;
  String k;
  BillItem(this.t, this.q, this.r, this.k);
  double get amt => q * r;
  Map<String, dynamic> toJson() => {'t': t, 'q': q, 'r': r, 'k': k};
  factory BillItem.fromJson(Map<String, dynamic> j) => BillItem(js(j['t']), ji(j['q'], 1), jd(j['r']), js(j['k'], 'x'));
}

class Bill {
  List<BillItem> items;
  double disc;
  String reason;
  List<Pay> pay;
  bool closed;
  String no;
  Bill({required this.items, this.disc = 0, this.reason = '', required this.pay, this.closed = false, this.no = ''});

  factory Bill.initial(double fee, {bool paid = true}) => Bill(
        items: [BillItem('Consultation fee', 1, fee, 'fee')],
        pay: paid ? [Pay('Cash', fee)] : [],
      );

  Map<String, dynamic> toJson() => {
        'items': items.map((e) => e.toJson()).toList(),
        'disc': disc,
        'reason': reason,
        'pay': pay.map((e) => e.toJson()).toList(),
        'closed': closed,
        'no': no,
      };
  factory Bill.fromJson(Map<String, dynamic> j) => Bill(
        items: jlist(j['items'], BillItem.fromJson),
        disc: jd(j['disc']),
        reason: js(j['reason']),
        pay: jlist(j['pay'], Pay.fromJson),
        closed: jb(j['closed']),
        no: js(j['no']),
      );
}

class Totals {
  final double sub, tot, paid, bal;
  const Totals(this.sub, this.tot, this.paid, this.bal);
}

// ---------------------------------------------------------------- prescription

class RxLine {
  String id; // drug id
  String pat;
  int days;
  int qty;
  String ins;
  String src; // int | ext
  String by; // '' or 'LHV'
  bool cos;
  String spoon; // '' | 'tsp' | 'tbsp' — for liquid medicines
  RxLine({required this.id, required this.pat, required this.days, required this.qty, required this.ins, required this.src, this.by = '', this.cos = false, this.spoon = ''});
  Map<String, dynamic> toJson() => {'id': id, 'pat': pat, 'days': days, 'qty': qty, 'ins': ins, 'src': src, 'by': by, 'cos': cos, 'spoon': spoon};
  factory RxLine.fromJson(Map<String, dynamic> j) => RxLine(
        id: js(j['id']),
        pat: js(j['pat'], '1+0+1'),
        days: ji(j['days'], 1),
        qty: ji(j['qty'], 1),
        ins: js(j['ins']),
        src: js(j['src'], 'int'),
        by: js(j['by']),
        cos: jb(j['cos']),
        spoon: js(j['spoon']),
      );
}

// ---------------------------------------------------------------- maternity

class AncVisit {
  String date;
  int wk;
  double? sys, dia, wt, fh, fhr, hb;
  String pr;
  bool tt, ifa;
  List<String> danger;
  String note, by;
  AncVisit({required this.date, required this.wk, this.sys, this.dia, this.wt, this.fh, this.fhr, this.hb, this.pr = '-', this.tt = false, this.ifa = false, this.danger = const [], this.note = '', this.by = ''});
  Map<String, dynamic> toJson() => {'date': date, 'wk': wk, 'sys': sys, 'dia': dia, 'wt': wt, 'fh': fh, 'fhr': fhr, 'hb': hb, 'pr': pr, 'tt': tt, 'ifa': ifa, 'danger': danger, 'note': note, 'by': by};
  factory AncVisit.fromJson(Map<String, dynamic> j) => AncVisit(
        date: js(j['date']),
        wk: ji(j['wk']),
        sys: jdn(j['sys']),
        dia: jdn(j['dia']),
        wt: jdn(j['wt']),
        fh: jdn(j['fh']),
        fhr: jdn(j['fhr']),
        hb: jdn(j['hb']),
        pr: js(j['pr'], '-'),
        tt: jb(j['tt']),
        ifa: jb(j['ifa']),
        danger: jls(j['danger']),
        note: js(j['note']),
        by: js(j['by']),
      );
}

class LabourObs {
  String t, cx, ctx, bp;
  int? fhr;
  LabourObs({required this.t, this.cx = '-', this.fhr, this.ctx = '-', this.bp = '-'});
  Map<String, dynamic> toJson() => {'t': t, 'cx': cx, 'fhr': fhr, 'ctx': ctx, 'bp': bp};
  factory LabourObs.fromJson(Map<String, dynamic> j) => LabourObs(t: js(j['t']), cx: js(j['cx'], '-'), fhr: jin(j['fhr']), ctx: js(j['ctx'], '-'), bp: js(j['bp'], '-'));
}

class DeliveryRec {
  bool saved;
  String mode, time, tear, sex, bw, a1, a5, note, by;
  double bl;
  bool ox, pl;
  DeliveryRec({this.saved = false, this.mode = '', this.time = '', this.tear = 'None', this.sex = '', this.bw = '', this.a1 = '', this.a5 = '', this.note = '', this.by = '', this.bl = 0, this.ox = false, this.pl = false});
  Map<String, dynamic> toJson() => {'saved': saved, 'mode': mode, 'time': time, 'tear': tear, 'sex': sex, 'bw': bw, 'a1': a1, 'a5': a5, 'note': note, 'by': by, 'bl': bl, 'ox': ox, 'pl': pl};
  factory DeliveryRec.fromJson(Map<String, dynamic> j) => DeliveryRec(
        saved: jb(j['saved']),
        mode: js(j['mode']),
        time: js(j['time']),
        tear: js(j['tear'], 'None'),
        sex: js(j['sex']),
        bw: js(j['bw']),
        a1: js(j['a1']),
        a5: js(j['a5']),
        note: js(j['note']),
        by: js(j['by']),
        bl: jd(j['bl']),
        ox: jb(j['ox']),
        pl: jb(j['pl']),
      );
}

class PncVisit {
  String date, when, bp, bl, fd, bw, by;
  List<String> danger;
  PncVisit({required this.date, required this.when, this.bp = '', this.bl = 'Normal', this.fd = 'Exclusive', this.bw = '', this.danger = const [], this.by = ''});
  Map<String, dynamic> toJson() => {'date': date, 'when': when, 'bp': bp, 'bl': bl, 'fd': fd, 'bw': bw, 'danger': danger, 'by': by};
  factory PncVisit.fromJson(Map<String, dynamic> j) => PncVisit(date: js(j['date']), when: js(j['when']), bp: js(j['bp']), bl: js(j['bl'], 'Normal'), fd: js(j['fd'], 'Exclusive'), bw: js(j['bw']), danger: jls(j['danger']), by: js(j['by']));
}

class FpRec {
  bool saved, cn;
  String method, batch, fu, by;
  FpRec({this.saved = false, this.cn = false, this.method = '', this.batch = '', this.fu = '', this.by = ''});
  Map<String, dynamic> toJson() => {'saved': saved, 'cn': cn, 'method': method, 'batch': batch, 'fu': fu, 'by': by};
  factory FpRec.fromJson(Map<String, dynamic> j) => FpRec(saved: jb(j['saved']), cn: jb(j['cn']), method: js(j['method']), batch: js(j['batch']), fu: js(j['fu']), by: js(j['by']));
}

class ChkRec {
  bool sent;
  String cc, bp, pu, tp, fd, by;
  ChkRec({this.sent = false, this.cc = '', this.bp = '', this.pu = '', this.tp = '', this.fd = '', this.by = ''});
  Map<String, dynamic> toJson() => {'sent': sent, 'cc': cc, 'bp': bp, 'pu': pu, 'tp': tp, 'fd': fd, 'by': by};
  factory ChkRec.fromJson(Map<String, dynamic> j) => ChkRec(sent: jb(j['sent']), cc: js(j['cc']), bp: js(j['bp']), pu: js(j['pu']), tp: js(j['tp']), fd: js(j['fd']), by: js(j['by']));
}

class Maternity {
  String lmp;
  List<AncVisit> anc;
  List<LabourObs> obs;
  DeliveryRec del;
  List<PncVisit> pnc;
  FpRec fp;
  ChkRec chk;
  Maternity({this.lmp = '', List<AncVisit>? anc, List<LabourObs>? obs, DeliveryRec? del, List<PncVisit>? pnc, FpRec? fp, ChkRec? chk})
      : anc = anc ?? [],
        obs = obs ?? [],
        del = del ?? DeliveryRec(),
        pnc = pnc ?? [],
        fp = fp ?? FpRec(),
        chk = chk ?? ChkRec();
  int get recordCount => anc.length + obs.length + pnc.length + (del.saved ? 1 : 0) + (fp.saved ? 1 : 0);
  Map<String, dynamic> toJson() => {'lmp': lmp, 'anc': anc.map((e) => e.toJson()).toList(), 'obs': obs.map((e) => e.toJson()).toList(), 'del': del.toJson(), 'pnc': pnc.map((e) => e.toJson()).toList(), 'fp': fp.toJson(), 'chk': chk.toJson()};
  factory Maternity.fromJson(Map<String, dynamic> j) => Maternity(
        lmp: js(j['lmp']),
        anc: jlist(j['anc'], AncVisit.fromJson),
        obs: jlist(j['obs'], LabourObs.fromJson),
        del: DeliveryRec.fromJson(jmap(j['del'])),
        pnc: jlist(j['pnc'], PncVisit.fromJson),
        fp: FpRec.fromJson(jmap(j['fp'])),
        chk: ChkRec.fromJson(jmap(j['chk'])),
      );
}

// ---------------------------------------------------------------- patient

class HistEntry {
  String d, dx, note;
  double total;
  HistEntry({required this.d, required this.dx, required this.note, required this.total});
  Map<String, dynamic> toJson() => {'d': d, 'dx': dx, 'note': note, 'total': total};
  factory HistEntry.fromJson(Map<String, dynamic> j) => HistEntry(d: js(j['d']), dx: js(j['dx']), note: js(j['note']), total: jd(j['total']));
}

class LabOrder {
  String t, place, date, res, flag;
  bool sug; // suggested by the doctor, awaiting the patient's payment/order
  LabOrder({required this.t, required this.place, required this.date, this.res = '', this.flag = 'Normal', this.sug = false});
  Map<String, dynamic> toJson() => {'t': t, 'place': place, 'date': date, 'res': res, 'flag': flag, 'sug': sug};
  factory LabOrder.fromJson(Map<String, dynamic> j) => LabOrder(t: js(j['t']), place: js(j['place']), date: js(j['date']), res: js(j['res']), flag: js(j['flag'], 'Normal'), sug: jb(j['sug']));
}

class FileRec {
  String n, t, d, p; // name, type, date, relative path ('' = name-only record)
  FileRec(this.n, this.t, this.d, [this.p = '']);
  Map<String, dynamic> toJson() => {'n': n, 't': t, 'd': d, 'p': p};
  factory FileRec.fromJson(Map<String, dynamic> j) => FileRec(js(j['n']), js(j['t']), js(j['d']), js(j['p']));
}

class LetterRec {
  String d, t;
  LetterRec(this.d, this.t);
  Map<String, dynamic> toJson() => {'d': d, 't': t};
  factory LetterRec.fromJson(Map<String, dynamic> j) => LetterRec(js(j['d']), js(j['t']));
}

/// One diagnosis: an optional ICD-10 code plus free text. A visit can hold several.
class Diagnosis {
  String code;
  String text;
  Diagnosis({this.code = '', this.text = ''});
  Map<String, dynamic> toJson() => {'code': code, 'text': text};
  factory Diagnosis.fromJson(Map<String, dynamic> j) => Diagnosis(code: js(j['code']), text: js(j['text']));
}

/// Reads diagnoses, migrating from the old single `dx` + `dxCode` fields if needed.
List<Diagnosis> _dxsFromJson(Map<String, dynamic> j) {
  final l = jlist(j['dxs'], Diagnosis.fromJson);
  if (l.isNotEmpty) return l;
  final oldDx = js(j['dx']);
  final oldCode = js(j['dxCode']);
  if (oldDx.isNotEmpty || oldCode.isNotEmpty) return [Diagnosis(code: oldCode, text: oldDx)];
  return l;
}

class Patient {
  int id;
  String uid; // stable id used to merge records across devices
  String updated; // ISO timestamp of the last local change
  String mr;
  int tok;
  String name, father, sex, cnic, guard, phone, city, visit, emg;
  int? age;
  String dob; // date of birth (YYYY-MM-DD), '' if not recorded
  List<String> phones2;
  List<String> allergies;
  bool allRec;
  List<String> chronic;
  bool consent;
  String consentAt; // when consent was recorded ('' = not recorded)
  String consentBy; // who recorded consent
  Maternity mat;
  Map<String, double> vitals;
  String vby;
  String vitalsAt;
  List<String> cc;
  String hpi, exam, inv, advice, follow;
  List<Diagnosis> dxs; // multiple diagnoses (code + text)
  bool signed;
  List<RxLine> rx;
  Bill bill;
  String status; // Waiting | Consulted | Billed
  List<HistEntry> hist;
  List<LabOrder> labs;
  List<FileRec> files;
  List<LetterRec> letters;
  String fuDate;
  String qDate; // the day this patient joined the queue

  Patient({
    required this.id,
    this.uid = '',
    this.updated = '',
    required this.mr,
    required this.tok,
    this.name = '',
    this.father = '',
    this.sex = '',
    this.age,
    this.dob = '',
    this.cnic = '',
    this.guard = '',
    this.phone = '',
    this.city = '',
    this.visit = 'New',
    this.emg = '',
    List<String>? phones2,
    List<String>? allergies,
    this.allRec = false,
    List<String>? chronic,
    this.consent = false,
    this.consentAt = '',
    this.consentBy = '',
    Maternity? mat,
    Map<String, double>? vitals,
    this.vby = '',
    this.vitalsAt = '',
    List<String>? cc,
    this.hpi = '',
    this.exam = '',
    List<Diagnosis>? dxs,
    this.inv = '',
    this.advice = '',
    this.follow = '',
    this.signed = false,
    List<RxLine>? rx,
    required this.bill,
    this.status = 'Waiting',
    List<HistEntry>? hist,
    List<LabOrder>? labs,
    List<FileRec>? files,
    List<LetterRec>? letters,
    this.fuDate = '',
    this.qDate = '',
  })  : phones2 = phones2 ?? [],
        allergies = allergies ?? [],
        chronic = chronic ?? [],
        mat = mat ?? Maternity(),
        vitals = vitals ?? {},
        cc = cc ?? [],
        dxs = dxs ?? [],
        rx = rx ?? [],
        hist = hist ?? [],
        labs = labs ?? [],
        files = files ?? [],
        letters = letters ?? [];

  String get displayName => name.isEmpty ? 'Unnamed patient' : name;

  /// Free text of all diagnoses joined (backward-compatible with old `dx`).
  String get dx => dxs.map((d) => d.text).where((s) => s.isNotEmpty).join(', ');

  /// ICD-10 codes of all diagnoses joined (backward-compatible with old `dxCode`).
  String get dxCode => dxs.map((d) => d.code).where((s) => s.isNotEmpty).join(', ');
  String get ageText => age == null ? 'age not recorded' : '$age y';

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'updated': updated,
        'mr': mr,
        'tok': tok,
        'name': name,
        'father': father,
        'sex': sex,
        'age': age,
        'dob': dob,
        'cnic': cnic,
        'guard': guard,
        'phone': phone,
        'city': city,
        'visit': visit,
        'emg': emg,
        'phones2': phones2,
        'allergies': allergies,
        'allRec': allRec,
        'chronic': chronic,
        'consent': consent,
        'consentAt': consentAt,
        'consentBy': consentBy,
        'mat': mat.toJson(),
        'vitals': vitals,
        'vby': vby,
        'vitalsAt': vitalsAt,
        'cc': cc,
        'hpi': hpi,
        'exam': exam,
        'dxs': dxs.map((e) => e.toJson()).toList(),
        'inv': inv,
        'advice': advice,
        'follow': follow,
        'signed': signed,
        'rx': rx.map((e) => e.toJson()).toList(),
        'bill': bill.toJson(),
        'status': status,
        'hist': hist.map((e) => e.toJson()).toList(),
        'labs': labs.map((e) => e.toJson()).toList(),
        'files': files.map((e) => e.toJson()).toList(),
        'letters': letters.map((e) => e.toJson()).toList(),
        'fuDate': fuDate,
        'qDate': qDate,
      };

  factory Patient.fromJson(Map<String, dynamic> j) {
    final vit = <String, double>{};
    jmap(j['vitals']).forEach((k, v) {
      final d = jdn(v);
      if (d != null) vit[k] = d;
    });
    return Patient(
      id: ji(j['id']),
      uid: js(j['uid']),
      updated: js(j['updated']),
      mr: js(j['mr']),
      tok: ji(j['tok']),
      name: js(j['name']),
      father: js(j['father']),
      sex: js(j['sex']),
      age: jin(j['age']),
      dob: js(j['dob']),
      cnic: js(j['cnic']),
      guard: js(j['guard']),
      phone: js(j['phone']),
      city: js(j['city']),
      visit: js(j['visit'], 'New'),
      emg: js(j['emg']),
      phones2: jls(j['phones2']),
      allergies: jls(j['allergies']),
      allRec: jb(j['allRec']),
      chronic: jls(j['chronic']),
      consent: jb(j['consent']),
      consentAt: js(j['consentAt']),
      consentBy: js(j['consentBy']),
      mat: Maternity.fromJson(jmap(j['mat'])),
      vitals: vit,
      vby: js(j['vby']),
      vitalsAt: js(j['vitalsAt']),
      cc: jls(j['cc']),
      hpi: js(j['hpi']),
      exam: js(j['exam']),
      dxs: _dxsFromJson(j),
      inv: js(j['inv']),
      advice: js(j['advice']),
      follow: js(j['follow']),
      signed: jb(j['signed']),
      rx: jlist(j['rx'], RxLine.fromJson),
      bill: Bill.fromJson(jmap(j['bill'])),
      status: js(j['status'], 'Waiting'),
      hist: jlist(j['hist'], HistEntry.fromJson),
      labs: jlist(j['labs'], LabOrder.fromJson),
      files: jlist(j['files'], FileRec.fromJson),
      letters: jlist(j['letters'], LetterRec.fromJson),
      fuDate: js(j['fuDate']),
      qDate: js(j['qDate']),
    );
  }

  Patient clone() => Patient.fromJson(toJson());
}

// ---------------------------------------------------------------- pharmacy

class Drug {
  String id, g, br, st, src, reg;
  String cls; // drug class for allergy/interaction checks
  double price;
  int stock;
  int maxDay; // max doses per day (0 = no limit)
  bool pen, proto, run, pend;
  Drug({required this.id, required this.g, required this.br, required this.st, required this.price, required this.src, this.stock = 0, this.pen = false, this.proto = false, this.run = true, this.pend = false, this.reg = '', this.cls = '', this.maxDay = 0});
  Map<String, dynamic> toJson() => {'id': id, 'g': g, 'br': br, 'st': st, 'price': price, 'src': src, 'stock': stock, 'pen': pen, 'proto': proto, 'run': run, 'pend': pend, 'reg': reg, 'cls': cls, 'maxDay': maxDay};
  factory Drug.fromJson(Map<String, dynamic> j) => Drug(
        id: js(j['id']),
        g: js(j['g']),
        br: js(j['br']),
        st: js(j['st']),
        price: jd(j['price']),
        src: js(j['src'], 'int'),
        stock: ji(j['stock']),
        pen: jb(j['pen']),
        proto: jb(j['proto']),
        run: jb(j['run'], true),
        pend: jb(j['pend']),
        reg: js(j['reg']),
        cls: js(j['cls']),
        maxDay: ji(j['maxDay']),
      );
}

class Batch {
  int id;
  String did, no, exp, ref, st; // st: ok | quarantine
  int qty;
  double cost;
  bool inv, reg, alert, dtl;
  Batch({required this.id, required this.did, required this.no, required this.exp, required this.qty, required this.cost, this.inv = false, this.reg = false, this.alert = false, this.dtl = false, this.ref = '', this.st = 'ok'});
  int get open => (inv ? 0 : 1) + (reg ? 0 : 1) + (alert ? 0 : 1) + (dtl ? 0 : 1);
  Map<String, dynamic> toJson() => {'id': id, 'did': did, 'no': no, 'exp': exp, 'qty': qty, 'cost': cost, 'inv': inv, 'reg': reg, 'alert': alert, 'dtl': dtl, 'ref': ref, 'st': st};
  factory Batch.fromJson(Map<String, dynamic> j) => Batch(id: ji(j['id']), did: js(j['did']), no: js(j['no']), exp: js(j['exp']), qty: ji(j['qty']), cost: jd(j['cost']), inv: jb(j['inv']), reg: jb(j['reg']), alert: jb(j['alert']), dtl: jb(j['dtl']), ref: js(j['ref']), st: js(j['st'], 'ok'));
}

class BatchAlert {
  String n, b, r;
  int hit;
  BatchAlert({required this.n, required this.b, required this.r, required this.hit});
  Map<String, dynamic> toJson() => {'n': n, 'b': b, 'r': r, 'hit': hit};
  factory BatchAlert.fromJson(Map<String, dynamic> j) => BatchAlert(n: js(j['n']), b: js(j['b']), r: js(j['r']), hit: ji(j['hit']));
}

/// A purchase record for the doctor's own cost tracking (never shown to patients).
class Purchase {
  String did; // drug id
  String brand; // snapshot of brand/strength at purchase time
  String date;
  String supplier;
  int qty;
  double unit; // price paid per unit
  Purchase({required this.did, required this.brand, required this.date, this.supplier = '', required this.qty, required this.unit});
  double get total => qty * unit;
  Map<String, dynamic> toJson() => {'did': did, 'brand': brand, 'date': date, 'supplier': supplier, 'qty': qty, 'unit': unit};
  factory Purchase.fromJson(Map<String, dynamic> j) => Purchase(did: js(j['did']), brand: js(j['brand']), date: js(j['date']), supplier: js(j['supplier']), qty: ji(j['qty']), unit: jd(j['unit']));
}

class CentralDrug {
  final String g, br, st, mfr;
  final double mrp;
  const CentralDrug(this.g, this.br, this.st, this.mfr, this.mrp);
}

// ---------------------------------------------------------------- ward, surgery, misc

class WardOrder {
  String did, dose, rt, fq, src, by;
  List<String> given;
  bool warn, cos, stop;
  WardOrder({required this.did, required this.dose, required this.rt, required this.fq, required this.src, List<String>? given, this.warn = false, this.by = '', this.cos = false, this.stop = false}) : given = given ?? [];
  Map<String, dynamic> toJson() => {'did': did, 'dose': dose, 'rt': rt, 'fq': fq, 'src': src, 'by': by, 'given': given, 'warn': warn, 'cos': cos, 'stop': stop};
  factory WardOrder.fromJson(Map<String, dynamic> j) => WardOrder(did: js(j['did']), dose: js(j['dose']), rt: js(j['rt']), fq: js(j['fq']), src: js(j['src'], 'int'), by: js(j['by']), given: jls(j['given']), warn: jb(j['warn']), cos: jb(j['cos']), stop: jb(j['stop']));
}

class WardObs {
  String t, bp, nt, by;
  double? pu, tp, sp;
  WardObs({required this.t, this.bp = '', this.pu, this.tp, this.sp, this.nt = '', this.by = ''});
  Map<String, dynamic> toJson() => {'t': t, 'bp': bp, 'pu': pu, 'tp': tp, 'sp': sp, 'nt': nt, 'by': by};
  factory WardObs.fromJson(Map<String, dynamic> j) => WardObs(t: js(j['t']), bp: js(j['bp']), pu: jdn(j['pu']), tp: jdn(j['tp']), sp: jdn(j['sp']), nt: js(j['nt']), by: js(j['by']));
}

class Admission {
  int id, pid, bed;
  String date, at, dx, end; // end '' while admitted
  List<WardOrder> orders;
  List<WardObs> obs;
  List<BillItem> charges;
  List<Pay> adv;
  String course, cond, advice, fu;
  Admission({required this.id, required this.pid, required this.bed, required this.date, required this.at, this.dx = '', List<WardOrder>? orders, List<WardObs>? obs, List<BillItem>? charges, List<Pay>? adv, this.end = '', this.course = '', this.cond = '', this.advice = '', this.fu = ''})
      : orders = orders ?? [],
        obs = obs ?? [],
        charges = charges ?? [],
        adv = adv ?? [];
  Map<String, dynamic> toJson() => {
        'id': id,
        'pid': pid,
        'bed': bed,
        'date': date,
        'at': at,
        'dx': dx,
        'orders': orders.map((e) => e.toJson()).toList(),
        'obs': obs.map((e) => e.toJson()).toList(),
        'charges': charges.map((e) => e.toJson()).toList(),
        'adv': adv.map((e) => e.toJson()).toList(),
        'end': end,
        'course': course,
        'cond': cond,
        'advice': advice,
        'fu': fu,
      };
  factory Admission.fromJson(Map<String, dynamic> j) => Admission(
        id: ji(j['id']),
        pid: ji(j['pid']),
        bed: ji(j['bed']),
        date: js(j['date']),
        at: js(j['at']),
        dx: js(j['dx']),
        orders: jlist(j['orders'], WardOrder.fromJson),
        obs: jlist(j['obs'], WardObs.fromJson),
        charges: jlist(j['charges'], BillItem.fromJson),
        adv: jlist(j['adv'], Pay.fromJson),
        end: js(j['end']),
        course: js(j['course']),
        cond: js(j['cond']),
        advice: js(j['advice']),
        fu: js(j['fu']),
      );
}

class Bed {
  int n;
  int? pid;
  int? adm;
  Bed(this.n, {this.pid, this.adm});
  Map<String, dynamic> toJson() => {'n': n, 'pid': pid, 'adm': adm};
  factory Bed.fromJson(Map<String, dynamic> j) => Bed(ji(j['n']), pid: jin(j['pid']), adm: jin(j['adm']));
}

class WardBillResult {
  final List<BillItem> items;
  final double sub, adv, bal;
  const WardBillResult(this.items, this.sub, this.adv, this.bal);
}

class Op {
  String pn, pr, su, an;
  bool cn, bl;
  List<bool> ck;
  Op({required this.pn, required this.pr, this.su = '', this.an = '', this.cn = false, this.bl = false, List<bool>? ck}) : ck = ck ?? [false, false, false];
  Map<String, dynamic> toJson() => {'pn': pn, 'pr': pr, 'su': su, 'an': an, 'cn': cn, 'bl': bl, 'ck': ck};
  factory Op.fromJson(Map<String, dynamic> j) {
    final c = j['ck'] is List ? (j['ck'] as List).map((e) => e == true).toList() : <bool>[false, false, false];
    while (c.length < 3) {
      c.add(false);
    }
    return Op(pn: js(j['pn']), pr: js(j['pr']), su: js(j['su']), an: js(j['an']), cn: jb(j['cn']), bl: jb(j['bl']), ck: c);
  }
}

class Cred {
  String k, exp;
  Cred(this.k, this.exp);
  Map<String, dynamic> toJson() => {'k': k, 'exp': exp};
  factory Cred.fromJson(Map<String, dynamic> j) => Cred(js(j['k']), js(j['exp']));
}

class Appt {
  int id, pid; // pid 0 = walk-in without a record
  String date, time, name, phone, reason, st;
  Appt({required this.id, required this.date, required this.time, this.pid = 0, this.name = '', this.phone = '', this.reason = '', this.st = 'Booked'});
  Map<String, dynamic> toJson() => {'id': id, 'date': date, 'time': time, 'pid': pid, 'name': name, 'phone': phone, 'reason': reason, 'st': st};
  factory Appt.fromJson(Map<String, dynamic> j) => Appt(id: ji(j['id']), date: js(j['date']), time: js(j['time']), pid: ji(j['pid']), name: js(j['name']), phone: js(j['phone']), reason: js(j['reason']), st: js(j['st'], 'Booked'));
}

class Expense {
  String t;
  double a;
  String d;
  Expense(this.t, this.a, [String? d]) : d = d ?? today();
  Map<String, dynamic> toJson() => {'t': t, 'a': a, 'd': d};
  factory Expense.fromJson(Map<String, dynamic> j) => Expense(js(j['t']), jd(j['a']), js(j['d'], today()));
}

class Staff {
  String n, role;
  bool on;
  Staff(this.n, this.role, this.on);
  Map<String, dynamic> toJson() => {'n': n, 'role': role, 'on': on};
  factory Staff.fromJson(Map<String, dynamic> j) => Staff(js(j['n']), js(j['role']), jb(j['on'], true));
}

class ProcItem {
  String name;
  double price;
  ProcItem(this.name, this.price);
  Map<String, dynamic> toJson() => {'name': name, 'price': price};
  factory ProcItem.fromJson(Map<String, dynamic> j) => ProcItem(js(j['name']), jd(j['price']));
}

class ClinicProfile {
  String name, doctor, quals, pmdc, phc, ntn, addr, phone;
  String payQr; // relative path to the payment QR / screenshot image ('' = none)
  ClinicProfile({this.name = 'Clinic Name', this.doctor = 'Dr [Doctor Name]', this.quals = 'MBBS', this.pmdc = '', this.phc = '', this.ntn = '', this.addr = '', this.phone = '', this.payQr = ''});
  Map<String, dynamic> toJson() => {'name': name, 'doctor': doctor, 'quals': quals, 'pmdc': pmdc, 'phc': phc, 'ntn': ntn, 'addr': addr, 'phone': phone, 'payQr': payQr};
  factory ClinicProfile.fromJson(Map<String, dynamic> j) => ClinicProfile(name: js(j['name'], 'Clinic Name'), doctor: js(j['doctor']), quals: js(j['quals']), pmdc: js(j['pmdc']), phc: js(j['phc']), ntn: js(j['ntn']), addr: js(j['addr']), phone: js(j['phone']), payQr: js(j['payQr']));
}

class DayClosed {
  double counted, cash;
  String at, d;
  DayClosed(this.counted, this.cash, this.at, this.d);
  Map<String, dynamic> toJson() => {'counted': counted, 'cash': cash, 'at': at, 'd': d};
  factory DayClosed.fromJson(Map<String, dynamic> j) => DayClosed(jd(j['counted']), jd(j['cash']), js(j['at']), js(j['d']));
}

class MergeArchive {
  Patient sv, ot;
  List<int> movedAdm, movedBeds;
  String at, by;
  bool undone;
  MergeArchive({required this.sv, required this.ot, required this.movedAdm, required this.movedBeds, required this.at, required this.by, this.undone = false});
  Map<String, dynamic> toJson() => {'sv': sv.toJson(), 'ot': ot.toJson(), 'movedAdm': movedAdm, 'movedBeds': movedBeds, 'at': at, 'by': by, 'undone': undone};
  factory MergeArchive.fromJson(Map<String, dynamic> j) => MergeArchive(
        sv: Patient.fromJson(jmap(j['sv'])),
        ot: Patient.fromJson(jmap(j['ot'])),
        movedAdm: (j['movedAdm'] is List) ? (j['movedAdm'] as List).map((e) => ji(e)).toList() : <int>[],
        movedBeds: (j['movedBeds'] is List) ? (j['movedBeds'] as List).map((e) => ji(e)).toList() : <int>[],
        at: js(j['at']),
        by: js(j['by']),
        undone: jb(j['undone']),
      );
}

// ---------------------------------------------------------------- reports

class RFilter {
  String k, op, v;
  RFilter(this.k, this.op, this.v);
  Map<String, dynamic> toJson() => {'k': k, 'op': op, 'v': v};
  factory RFilter.fromJson(Map<String, dynamic> j) => RFilter(js(j['k']), js(j['op']), js(j['v']));
}

class ReportCfg {
  String ds;
  List<RFilter> f;
  List<String> tags;
  String sort, dir, grp, met, mf, view;
  int lim;
  List<String>? cols;
  ReportCfg({this.ds = 'batches', List<RFilter>? f, List<String>? tags, this.sort = '', this.dir = 'desc', this.lim = 20, this.cols, this.grp = '', this.met = 'count', this.mf = 'total', this.view = 'table'})
      : f = f ?? [],
        tags = tags ?? [];
  ReportCfg clone() => ReportCfg.fromJson(toJson());
  Map<String, dynamic> toJson() => {'ds': ds, 'f': f.map((e) => e.toJson()).toList(), 'tags': tags, 'sort': sort, 'dir': dir, 'lim': lim, 'cols': cols, 'grp': grp, 'met': met, 'mf': mf, 'view': view};
  factory ReportCfg.fromJson(Map<String, dynamic> j) => ReportCfg(
        ds: js(j['ds'], 'batches'),
        f: jlist(j['f'], RFilter.fromJson),
        tags: jls(j['tags']),
        sort: js(j['sort']),
        dir: js(j['dir'], 'desc'),
        lim: ji(j['lim'], 20),
        cols: j['cols'] is List ? jls(j['cols']) : null,
        grp: js(j['grp']),
        met: js(j['met'], 'count'),
        mf: js(j['mf'], 'total'),
        view: js(j['view'], 'table'),
      );
}

class SavedReport {
  String n;
  ReportCfg c;
  SavedReport(this.n, this.c);
  Map<String, dynamic> toJson() => {'n': n, 'c': c.toJson()};
  factory SavedReport.fromJson(Map<String, dynamic> j) => SavedReport(js(j['n']), ReportCfg.fromJson(jmap(j['c'])));
}
