// Small helpers shared by the whole app: dates, money, number and text formatting.

String two(int n) => n.toString().padLeft(2, '0');

String fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';

String today() => fmtDate(DateTime.now());

String nowT() {
  final d = DateTime.now();
  return '${two(d.hour)}:${two(d.minute)}';
}

DateTime _p(String s) {
  final x = s.split('-');
  return DateTime.utc(int.parse(x[0]), int.parse(x[1]), int.parse(x[2]));
}

/// 'yyyy-MM-dd' + n days.
String addDays(String d, int n) {
  final t = _p(d).add(Duration(days: n));
  return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}';
}

/// Whole days from a to b (both 'yyyy-MM-dd').
int dayDiff(String a, String b) {
  try {
    return (_p(b).difference(_p(a)).inHours / 24).round();
  } catch (_) {
    return 0;
  }
}

const List<String> weekdayNamesSun = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const List<String> monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'
];

/// Weekday name of a 'yyyy-MM-dd' date.
String weekdayOf(String d) => weekdayNamesSun[_p(d).weekday % 7];

/// dd/MM/yyyy, same as the en-GB date in the prototype.
String dmy(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';
String todayDmy() => dmy(DateTime.now());

String longToday() {
  final d = DateTime.now();
  return '${weekdayNamesSun[d.weekday % 7]} ${d.day} ${monthNames[d.month - 1]}';
}

String stampNow() {
  final d = DateTime.now();
  return '${dmy(d)} ${two(d.hour)}:${two(d.minute)}';
}

String groupDigits(int n) {
  final neg = n < 0;
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return (neg ? '-' : '') + b.toString();
}

String pkr(num n) => 'Rs ${groupDigits(n.round())}';

/// Number without a trailing ".0".
String fmtNum(num? n) {
  if (n == null) return '';
  if (n is int) return n.toString();
  if (n == n.roundToDouble()) return n.toInt().toString();
  return n.toString();
}

String digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

/// Formats 13 digits as 12345-1234567-1.
String cnicFmt(String raw) {
  final d = digits(raw);
  final x = d.length > 13 ? d.substring(0, 13) : d;
  var o = x.length > 5 ? x.substring(0, 5) : x;
  if (x.length > 5) o += '-${x.length > 12 ? x.substring(5, 12) : x.substring(5)}';
  if (x.length > 12) o += '-${x.substring(12)}';
  return o;
}

/// Lower-case letters and spaces only, trimmed (used for duplicate checks).
String nrm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z ]'), '').trim();

String band(int? a) {
  if (a == null) return 'unknown';
  if (a < 5) return '0-4';
  if (a < 15) return '5-14';
  if (a < 25) return '15-24';
  if (a < 45) return '25-44';
  if (a < 65) return '45-64';
  return '65+';
}

String csvCell(Object? v) {
  final s = v is List ? v.join('; ') : (v ?? '').toString();
  return '"${s.replaceAll('"', '""')}"';
}

/// Deterministic pseudo random numbers (same generator as the prototype).
class Rnd {
  int s;
  Rnd(this.s);
  double next() {
    s = (s * 9301 + 49297) % 233280;
    return s / 233280;
  }
}

int? parseInt(String s) {
  final t = s.trim();
  if (t.isEmpty) return null;
  return int.tryParse(t) ?? (double.tryParse(t)?.round());
}

double? parseDouble(String s) {
  final t = s.trim();
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Age in whole years from a YYYY-MM-DD date of birth (null if unparseable).
int? ageFromDob(String dob) {
  final dt = DateTime.tryParse(dob.trim());
  if (dt == null) return null;
  final now = DateTime.now();
  var a = now.year - dt.year;
  if (now.month < dt.month || (now.month == dt.month && now.day < dt.day)) a--;
  return a >= 0 ? a : null;
}

// ---------------------------------------------------------------- Urdu dose / spoon text

const List<String> _urduDigits = ['صفر', 'ایک', 'دو', 'تین', 'چار', 'پانچ'];
const List<String> _urduSlots = ['صبح', 'دوپہر', 'شام', 'رات'];

/// Urdu for a dose pattern like "1+0+1" → "ایک صبح، ایک شام".
String doseUrdu(String pat) {
  var p = pat;
  final stat = p.contains('stat');
  p = p.replaceAll(' (stat)', '');
  final parts = p.split('+');
  if (parts.length < 3) return p;
  final out = <String>[];
  for (var i = 0; i < parts.length && i < _urduSlots.length; i++) {
    final n = int.tryParse(parts[i].trim()) ?? 0;
    if (n > 0) {
      final word = n < _urduDigits.length ? _urduDigits[n] : '$n';
      out.add('$word ${_urduSlots[i]}');
    }
  }
  final s = out.join('، ');
  return stat ? '$s، فوراً' : s;
}

/// Urdu for a spoon size: teaspoon / tablespoon.
String spoonUrdu(String spoon) => spoon == 'tbsp' ? 'ایک کھانے کا چمچ' : 'ایک چائے کا چمچ';

/// Urdu for the timing chips shown on the prescription (After meals, and so on).
String insUrdu(String ins) {
  const known = {
    'After meals': 'کھانے کے بعد',
    'Before meals': 'کھانے سے پہلے',
    'Before breakfast': 'ناشتے سے پہلے',
    'At night': 'رات کو',
    'If needed': 'حسب ضرورت',
  };
  return known[ins] ?? ins;
}
