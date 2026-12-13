import '../core/util.dart';
import 'app_state.dart';
import 'constants.dart';
import 'models.dart';

/// One report row: field key -> String, num or List<String> (tags).
typedef RRow = Map<String, Object?>;

class FieldDef {
  final String k, label, type; // type: text | num | date | tags
  const FieldDef(this.k, this.label, this.type);
}

class DsDef {
  final String label;
  final bool tags;
  final List<FieldDef> f;
  const DsDef(this.label, this.tags, this.f);
}

const Map<String, DsDef> kDs = {
  'batches': DsDef('Stock batches', false, [
    FieldDef('drug', 'Medicine', 'text'),
    FieldDef('batch', 'Batch', 'text'),
    FieldDef('expiry', 'Expiry', 'date'),
    FieldDef('daysLeft', 'Days left', 'num'),
    FieldDef('qty', 'Quantity', 'num'),
    FieldDef('value', 'Value', 'num'),
    FieldDef('open', 'Checks open', 'num'),
    FieldDef('status', 'Status', 'text'),
    FieldDef('source', 'Source', 'text'),
  ]),
  'medicines': DsDef('Medicines', false, [
    FieldDef('name', 'Medicine', 'text'),
    FieldDef('brand', 'Brand', 'text'),
    FieldDef('source', 'Source', 'text'),
    FieldDef('price', 'Price', 'num'),
    FieldDef('stock', 'In stock', 'num'),
    FieldDef('value', 'Stock value', 'num'),
    FieldDef('status', 'Status', 'text'),
    FieldDef('sold30', 'Sold, 30 days', 'num'),
    FieldDef('cover', 'Days of cover', 'num'),
  ]),
  'patients': DsDef('Patients', true, [
    FieldDef('name', 'Name', 'text'),
    FieldDef('age', 'Age', 'num'),
    FieldDef('ageBand', 'Age band', 'text'),
    FieldDef('sex', 'Gender', 'text'),
    FieldDef('city', 'City', 'text'),
    FieldDef('visits', 'Visits', 'num'),
    FieldDef('lastVisit', 'Last visit', 'date'),
    FieldDef('daysSince', 'Days since visit', 'num'),
    FieldDef('spend', 'Total spent', 'num'),
    FieldDef('balance', 'Balance due', 'num'),
    FieldDef('antibiotics', 'Antibiotic courses', 'num'),
    FieldDef('tags', 'Tags', 'tags'),
    FieldDef('source', 'Data', 'text'),
  ]),
  'visits': DsDef('Visits', false, [
    FieldDef('date', 'Date', 'date'),
    FieldDef('weekday', 'Weekday', 'text'),
    FieldDef('hour', 'Hour', 'num'),
    FieldDef('dx', 'Diagnosis', 'text'),
    FieldDef('complaint', 'Complaint', 'text'),
    FieldDef('ageBand', 'Age band', 'text'),
    FieldDef('sex', 'Gender', 'text'),
    FieldDef('type', 'Type', 'text'),
    FieldDef('service', 'Service', 'text'),
    FieldDef('total', 'Bill total', 'num'),
  ]),
};

const Map<String, List<List<String>>> kOps = {
  'text': [
    ['contains', 'contains'],
    ['is', 'is'],
    ['isnot', 'is not'],
  ],
  'num': [
    ['>', 'is more than'],
    ['<', 'is less than'],
    ['=', 'equals'],
  ],
  'date': [
    ['after', 'is after'],
    ['before', 'is before'],
  ],
};

const List<String> kMoney = ['value', 'price', 'spend', 'balance', 'total'];
const List<String> kReportTags = ['child', 'elderly', 'chronic', 'diabetic', 'hypertensive', 'antenatal', 'frequent-visitor', 'new'];

const List<String> _n1 = ['Ayesha', 'Fatima', 'Hina', 'Sana', 'Zainab', 'Maryam', 'Bilal', 'Usman', 'Ali', 'Hamza', 'Imran', 'Kashif', 'Nadia', 'Saima', 'Tariq', 'Rashid', 'Asad', 'Farah', 'Iqbal', 'Noor'];
const List<String> _n2 = ['Khan', 'Bibi', 'Ahmad', 'Hussain', 'Malik', 'Butt', 'Sheikh', 'Raza', 'Iqbal', 'Shah', 'Chaudhry', 'Akhtar'];
const List<String> _cities = ['Lahore', 'Kasur', 'Sheikhupura', 'Gujranwala', 'Okara', 'Raiwind'];
const List<String> _dxs = ['Viral URTI', 'Gastroenteritis', 'Hypertension follow-up', 'Diabetes follow-up', 'UTI', 'Gastritis', 'Allergic rhinitis', 'Back pain', 'Skin infection', 'Antenatal check'];

DsDef dsOf(String ds) => kDs[ds] ?? kDs['batches']!;

String ftype(String ds, String k) {
  for (final f in dsOf(ds).f) {
    if (f.k == k) return f.type;
  }
  return 'text';
}

/// 30 days of illustrative visit counts for the overview chart.
List<int> sampleHist() {
  final r = Rnd(7);
  return [for (var i = 0; i < 30; i++) ((((i + 2) % 7 == 5) ? 12 : 22) + r.next() * 14).round()];
}

List<RRow> rowsOf(AppState s, String ds) {
  final t = today();
  if (ds == 'batches') {
    final out = <RRow>[];
    for (final b in s.batches) {
      final f = s.drugById(b.did);
      if (f == null) continue;
      out.add({
        'drug': '${f.g} ${f.st}',
        'batch': b.no,
        'expiry': b.exp,
        'daysLeft': b.exp.isNotEmpty ? dayDiff(t, '${b.exp}-28') : '',
        'qty': b.qty,
        'value': b.qty * b.cost,
        'open': b.open,
        'status': b.st == 'ok' ? (s.expired(b) ? 'Expired' : 'In use') : 'Quarantined',
        'source': f.src == 'int' ? 'Dispensary' : 'External',
      });
    }
    return out;
  }
  if (ds == 'medicines') {
    return s.drugs.map<RRow>((f) {
      final n = int.tryParse(f.id.length > 1 ? f.id.substring(1) : '') ?? 0;
      final s30 = f.src == 'int' ? 20 + ((n * 37) % 90) : 0;
      return {
        'name': '${f.g} ${f.st}',
        'brand': f.br,
        'source': f.src == 'int' ? 'Dispensary' : 'External',
        'price': f.price,
        'stock': f.stock,
        'value': f.stock * f.price,
        'status': f.pend ? 'Pending' : f.run ? 'Running' : 'Not running',
        'sold30': s30,
        'cover': s30 > 0 ? (f.stock / (s30 / 30)).round() : '',
      };
    }).toList();
  }
  if (ds == 'patients') {
    final out = <RRow>[];
    if (s.showSample) {
      final r = Rnd(11);
      String pk(List<String> a) => a[(r.next() * a.length).floor()];
      for (var i = 0; i < 120; i++) {
        final age = (1 + r.next() * r.next() * 80 + (r.next() < .5 ? 10 : 0)).round().clamp(0, 88).toInt();
        final sex = r.next() < .55 ? 'Female' : 'Male';
        final vis = 1 + (r.next() * r.next() * 14).floor();
        final ds2 = (r.next() * r.next() * 150).floor();
        final tg = <String>[];
        if (age < 15) tg.add('child');
        if (age >= 60) tg.add('elderly');
        if (age >= 35 && r.next() < .4) {
          tg.add('chronic');
          tg.add(r.next() < .5 ? 'diabetic' : 'hypertensive');
        }
        if (sex == 'Female' && age >= 20 && age <= 38 && r.next() < .25) tg.add('antenatal');
        if (vis >= 8) tg.add('frequent-visitor');
        if (vis == 1) tg.add('new');
        final name = '${pk(_n1)} ${pk(_n2)}';
        final city = pk(_cities);
        final spend = (vis * (s.fee + r.next() * 900)).round();
        final balance = r.next() < .15 ? (r.next() * 60).round() * 50 : 0;
        final abx = (vis * r.next() * .6).floor();
        out.add({
          'name': name,
          'age': age,
          'ageBand': band(age),
          'sex': sex,
          'city': city,
          'visits': vis,
          'lastVisit': addDays(t, -ds2),
          'daysSince': ds2,
          'spend': spend,
          'balance': balance,
          'antibiotics': abx,
          'tags': tg,
          'source': 'sample',
        });
      }
    }
    for (final p in s.patients) {
      final vis = 1 + p.hist.length;
      final tg = <String>[];
      if (p.age != null && p.age! < 15) tg.add('child');
      if (p.age != null && p.age! >= 60) tg.add('elderly');
      if (p.chronic.isNotEmpty) {
        tg.add('chronic');
        final c = p.chronic.join(' ').toLowerCase();
        if (c.contains('diab')) tg.add('diabetic');
        if (c.contains('hypert') || c.contains('blood pressure')) tg.add('hypertensive');
      }
      if (p.mat.lmp.isNotEmpty) tg.add('antenatal');
      if (vis >= 8) tg.add('frequent-visitor');
      if (vis == 1) tg.add('new');
      final last = p.qDate.isNotEmpty ? p.qDate : t;
      final tt = s.totals(p);
      out.add({
        'name': p.displayName,
        'age': p.age ?? '',
        'ageBand': band(p.age),
        'sex': p.sex,
        'city': p.city,
        'visits': vis,
        'lastVisit': last,
        'daysSince': dayDiff(last, t),
        'spend': tt.paid,
        'balance': p.bill.closed ? (tt.bal > 0 ? tt.bal : 0) : 0,
        'antibiotics': p.rx.where((l) => RegExp('amoxicillin|azithromycin', caseSensitive: false).hasMatch(s.drugById(l.id)?.g ?? '')).length,
        'tags': tg,
        'source': 'live',
      });
    }
    return out;
  }
  if (ds == 'visits') {
    final out = <RRow>[];
    if (s.showSample) {
      final r = Rnd(23);
      String pk(List<String> a) => a[(r.next() * a.length).floor()];
      for (var i = 0; i < 600; i++) {
        final off = (r.next() * 60).floor();
        final d = addDays(t, -off);
        final wd = weekdayOf(d);
        final h = 9 + (r.next() * r.next() * 12).floor();
        final age = (1 + r.next() * 70).round();
        final sv = r.next() < .85 ? 'OPD' : (r.next() < .7 ? 'Maternity' : 'Ward');
        final dx = pk(_dxs);
        final cc = pk(kComplaints);
        final sex = r.next() < .55 ? 'Female' : 'Male';
        final type = r.next() < .35 ? 'New' : 'Follow-up';
        final total = (s.fee + (sv == 'OPD' ? r.next() * 700 : r.next() * 4000)).round();
        out.add({'date': d, 'weekday': wd, 'hour': h, 'dx': dx, 'complaint': cc, 'ageBand': band(age), 'sex': sex, 'type': type, 'service': sv, 'total': total});
      }
    }
    // real visits from the records
    for (final p in s.patients) {
      for (var i = 0; i < p.hist.length; i++) {
        final h = p.hist[i];
        out.add({'date': h.d, 'weekday': weekdayOf(h.d), 'hour': '', 'dx': h.dx, 'complaint': '', 'ageBand': band(p.age), 'sex': p.sex, 'type': i == p.hist.length - 1 ? 'New' : 'Follow-up', 'service': 'OPD', 'total': h.total});
      }
      if (p.qDate.isNotEmpty && (p.dx.isNotEmpty || p.rx.isNotEmpty || p.bill.closed)) {
        out.add({'date': p.qDate, 'weekday': weekdayOf(p.qDate), 'hour': '', 'dx': p.dx, 'complaint': p.cc.join(', '), 'ageBand': band(p.age), 'sex': p.sex, 'type': p.visit, 'service': 'OPD', 'total': s.totals(p).tot});
      }
    }
    return out;
  }
  return [];
}

bool okf(RRow r, RFilter x, String ds) {
  final t = ftype(ds, x.k);
  final a = r[x.k];
  final v = x.v;
  if (v.isEmpty) return true;
  if (t == 'num') {
    if (a == null || a == '') return false;
    final n = double.tryParse(v);
    if (n == null) return true;
    final av = a is num ? a.toDouble() : (double.tryParse(a.toString()) ?? 0);
    return x.op == '>' ? av > n : x.op == '<' ? av < n : av == n;
  }
  if (t == 'date') {
    final sa = (a ?? '').toString();
    return x.op == 'after' ? sa.compareTo(v) > 0 : x.op == 'before' ? sa.compareTo(v) < 0 : true;
  }
  final sa = (a ?? '').toString().toLowerCase();
  final q = v.toLowerCase();
  return x.op == 'is' ? sa == q : x.op == 'isnot' ? sa != q : sa.contains(q);
}

class RbResult {
  final bool grouped;
  final int total;
  final List<RRow> rows;
  RbResult(this.grouped, this.total, this.rows);
}

double _numOf(Object? v) => v is num ? v.toDouble() : (double.tryParse((v ?? '').toString()) ?? 0);

RbResult rbRun(AppState s, ReportCfg c) {
  var rows = rowsOf(s, c.ds).where((r) => c.f.every((x) => okf(r, x, c.ds))).toList();
  if (c.tags.isNotEmpty) {
    rows = rows.where((r) {
      final t = r['tags'];
      final l = t is List ? t.map((e) => e.toString()).toList() : <String>[];
      return c.tags.every(l.contains);
    }).toList();
  }
  if (c.grp.isNotEmpty) {
    final m = <String, List<RRow>>{};
    for (final r in rows) {
      final g = r[c.grp];
      final keys = g is List ? g.map((e) => e.toString()).toList() : [(g ?? '').toString()];
      for (final k in keys) {
        m.putIfAbsent(k, () => []).add(r);
      }
    }
    final out = <RRow>[];
    m.forEach((k, a) {
      double value;
      if (c.met == 'count') {
        value = a.length.toDouble();
      } else {
        final sum = a.fold<double>(0, (x, r) => x + _numOf(r[c.mf]));
        value = c.met == 'sum' ? sum : (sum / a.length).roundToDouble();
      }
      out.add({'group': k, 'value': value});
    });
    out.sort((a, b) => c.dir == 'asc' ? _numOf(a['value']).compareTo(_numOf(b['value'])) : _numOf(b['value']).compareTo(_numOf(a['value'])));
    return RbResult(true, out.length, out.take(c.lim).toList());
  }
  final k = c.sort.isEmpty ? dsOf(c.ds).f.first.k : c.sort;
  final isNum = ftype(c.ds, k) == 'num';
  final idx = <RRow, int>{};
  for (var i = 0; i < rows.length; i++) {
    idx[rows[i]] = i;
  }
  rows.sort((a, b) {
    final x = a[k], y = b[k];
    final d = isNum ? _numOf(x).compareTo(_numOf(y)) : (x ?? '').toString().compareTo((y ?? '').toString());
    final e = c.dir == 'asc' ? d : -d;
    return e != 0 ? e : (idx[a] ?? 0).compareTo(idx[b] ?? 0);
  });
  return RbResult(false, rows.length, rows.take(c.lim).toList());
}

class ReportPreset {
  final String n, key;
  final ReportCfg c;
  ReportPreset(this.n, this.key, this.c);
}

List<ReportPreset> reportPresets() => [
      ReportPreset('Top 20 near-expiry medicines', 'near', ReportCfg(ds: 'batches', f: [RFilter('daysLeft', '<', '91')], sort: 'daysLeft', dir: 'asc', lim: 20, cols: ['drug', 'batch', 'expiry', 'daysLeft', 'qty', 'value'])),
      ReportPreset('Patients with most re-visits', '', ReportCfg(ds: 'patients', sort: 'visits', dir: 'desc', lim: 20, cols: ['name', 'visits', 'lastVisit', 'spend', 'tags'])),
      ReportPreset('Low-stock medicines', '', ReportCfg(ds: 'medicines', f: [RFilter('source', 'is', 'Dispensary'), RFilter('stock', '<', '60')], sort: 'stock', dir: 'asc', lim: 20, cols: ['name', 'stock', 'sold30', 'cover', 'status'])),
      ReportPreset('Highest-spending patients', '', ReportCfg(ds: 'patients', sort: 'spend', dir: 'desc', lim: 20, cols: ['name', 'visits', 'spend', 'city'])),
      ReportPreset('Unpaid balances', '', ReportCfg(ds: 'patients', f: [RFilter('balance', '>', '0')], sort: 'balance', dir: 'desc', lim: 50, cols: ['name', 'balance', 'lastVisit', 'visits'])),
      ReportPreset('Chronic patients not seen for 60+ days', '', ReportCfg(ds: 'patients', tags: ['chronic'], f: [RFilter('daysSince', '>', '60')], sort: 'daysSince', dir: 'desc', lim: 50, cols: ['name', 'age', 'daysSince', 'tags'])),
      ReportPreset('Busiest weekdays', '', ReportCfg(ds: 'visits', grp: 'weekday', met: 'count', dir: 'desc', lim: 7)),
      ReportPreset('Top diagnoses, last 60 days', '', ReportCfg(ds: 'visits', grp: 'dx', met: 'count', dir: 'desc', lim: 10)),
      ReportPreset('Income by weekday', '', ReportCfg(ds: 'visits', grp: 'weekday', met: 'sum', mf: 'total', dir: 'desc', lim: 7)),
      ReportPreset('Slow-moving stock', '', ReportCfg(ds: 'medicines', f: [RFilter('cover', '>', '120')], sort: 'cover', dir: 'desc', lim: 20, cols: ['name', 'stock', 'sold30', 'cover', 'value'])),
      ReportPreset('Children seen most often', '', ReportCfg(ds: 'patients', tags: ['child'], sort: 'visits', dir: 'desc', lim: 20, cols: ['name', 'age', 'visits', 'lastVisit'])),
    ];

void rbApply(AppState s, ReportCfg c) {
  s.rb = c.clone();
  if (s.rb.sort.isEmpty) s.rb.sort = dsOf(s.rb.ds).f.first.k;
}

void rbPresetIndex(AppState s, int i, {bool keepFun = false}) {
  final l = reportPresets();
  if (i < 0 || i >= l.length) return;
  s.rbName = l[i].n;
  rbApply(s, l[i].c);
  if (!keepFun) s.rbFun = '';
  s.touch();
}

void applyPresetByKey(AppState s, String key) {
  final l = reportPresets();
  for (var i = 0; i < l.length; i++) {
    if (l[i].key == key) {
      s.rbName = l[i].n;
      rbApply(s, l[i].c);
      s.rbFun = '';
      return;
    }
  }
}

// ------------------------------------------------------------ research export

List<RRow> exportRows(AppState s, bool identified) {
  return s.patients.map<RRow>((p) {
    final meds = p.rx.map((l) => s.drugById(l.id)?.g ?? l.id).toList();
    final abx = meds.any((m) => RegExp('amoxicillin|azithromycin', caseSensitive: false).hasMatch(m));
    final r = <String, Object?>{
      'ref': 'P${p.id * 7919 % 10000}',
      'age_band': band(p.age),
      'sex': p.sex,
      'complaints': p.cc.join('; '),
      'diagnosis': p.dx,
      'medicines': meds.join('; '),
      'antibiotic': abx ? 'yes' : 'no',
      'visit': p.visit,
      'billed': p.bill.items.fold<double>(0, (a, i) => a + i.q * i.r),
    };
    if (identified) {
      return <String, Object?>{'name': p.name, 'phone': p.phone, ...r};
    }
    return r;
  }).toList();
}

String rowsToCsv(List<String> cols, List<RRow> rows) {
  final b = StringBuffer();
  b.writeln(cols.join(','));
  for (final r in rows) {
    b.writeln(cols.map((k) => csvCell(r[k])).join(','));
  }
  return b.toString();
}
