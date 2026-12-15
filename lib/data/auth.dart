// Accounts, login, PIN lock and idle/screen-off locking.
// Accounts are stored separately from the encrypted clinic database so a user
// can be authenticated before the database is decrypted. Passwords and PINs
// are only ever stored as salted hashes, never in plaintext.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'build_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/util.dart';
import 'crypto.dart';
import 'models.dart';

late AuthController auth;

const String kAccountsKey = 'gp_clinic_emr_accounts_v1';
const String kLastUserKey = 'gp_clinic_emr_last_user_v1';
const String kAccountsDamagedKey = 'gp_clinic_emr_accounts_damaged_v1';

const List<String> kAuthRoles = ['doctor', 'reception', 'nurse', 'lhv'];
const Map<String, String> kAuthRoleLabel = {
  'doctor': 'Doctor',
  'reception': 'Receptionist / Dispenser',
  'nurse': 'Nurse',
  'lhv': 'LHV',
};

class Account {
  final String id;
  String name;
  String username; // lower-cased
  String role; // doctor | reception | nurse | lhv
  bool admin;
  bool active;
  bool demo; // demo account: shows sample data, changes are never saved
  String pwHash;
  String pwSalt;
  String pinHash;
  String pinSalt;
  String lastLogin;

  /// Name as shown in the UI — "Dr" becomes "Dr." (e.g. "Dr Mujahid" → "Dr. Mujahid").
  String get displayName => name.trim().replaceFirst(RegExp(r'^Dr\s+'), 'Dr. ');

  Account({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    this.admin = false,
    this.active = true,
    this.demo = false,
    this.pwHash = '',
    this.pwSalt = '',
    this.pinHash = '',
    this.pinSalt = '',
    this.lastLogin = '',
  });

  bool get hasPin => pinSalt.isNotEmpty;
  bool get isDoctor => role == 'doctor';

  void setPassword(String p, PasswordHasher h) {
    pwSalt = randomHex(16);
    pwHash = h.hash(p, pwSalt);
  }

  void setPin(String p, PasswordHasher h) {
    pinSalt = randomHex(16);
    pinHash = h.hash(p, pinSalt);
  }

  void clearPin() {
    pinSalt = '';
    pinHash = '';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'role': role,
        'admin': admin,
        'active': active,
        'demo': demo,
        'pwHash': pwHash,
        'pwSalt': pwSalt,
        'pinHash': pinHash,
        'pinSalt': pinSalt,
        'lastLogin': lastLogin,
      };

  factory Account.fromJson(Map<String, dynamic> j) => Account(
        id: js(j['id'], randomHex(8)),
        name: js(j['name']),
        username: js(j['username']).toLowerCase(),
        role: js(j['role'], 'reception'),
        admin: jb(j['admin']),
        active: jb(j['active'], true),
        demo: jb(j['demo']),
        pwHash: js(j['pwHash']),
        pwSalt: js(j['pwSalt']),
        pinHash: js(j['pinHash']),
        pinSalt: js(j['pinSalt']),
        lastLogin: js(j['lastLogin']),
      );

  Account clone() => Account.fromJson(toJson());
}

class AuthController extends ChangeNotifier {
  final PasswordHasher _hasher = PasswordHasher();

  List<Account> accounts = [];
  String? lastUser;
  Account? current;
  bool ready = false;
  bool locked = true;
  int failedPins = 0;
  Timer? _idle;

  static const int maxPinAttempts = 5;

  bool get needsSetup => ready && accounts.isEmpty;
  bool get canManage => current?.admin == true;
  Account? get lastAccount {
    final u = lastUser;
    if (u == null) return null;
    for (final a in accounts) {
      if (a.username == u) return a;
    }
    return null;
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(kAccountsKey);
      if (raw != null && raw.isNotEmpty) {
        final l = jsonDecode(raw);
        if (l is List) {
          accounts = l.map((e) => Account.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        }
      }
      lastUser = prefs.getString(kLastUserKey);
    } catch (e) {
      // Keep any damaged file aside for inspection; start fresh so the doctor can sign in.
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(kAccountsKey);
        if (raw != null) await prefs.setString(kAccountsDamagedKey, raw);
      } catch (_) {}
      accounts = [];
    }
    // On first run there is no account store, so seed the built-in accounts.
    // Account creation is then only available to the doctor from Doctor's desk.
    if (accounts.isEmpty) {
      await _seedDefaultDoctor();
    } else if (!accounts.any((a) => a.demo)) {
      // Existing installs also get the demo account (sample data, never saved).
      accounts.add(_newDemoAccount());
      await _persist();
    }
    // Private builds also get a dispenser account (reception role) for testing.
    if (kPrivateBuild && !accounts.any((a) => a.username == 'dispenser')) {
      accounts.add(_newDispenserAccount());
      await _persist();
    }
    ready = true;
    locked = true;
    notifyListeners();
  }

  Account _newDispenserAccount() {
    final acc = Account(id: randomHex(8), name: 'Dispenser', username: 'dispenser', role: 'reception');
    acc.setPassword('Dispenser@123', _hasher);
    acc.setPin('1234', _hasher);
    return acc;
  }

  Account _newDemoAccount() {
    final acc = Account(id: randomHex(8), name: 'Demo Clinic', username: 'demo', role: 'doctor', admin: false, demo: true);
    acc.setPassword('Demo@1234', _hasher);
    acc.setPin('1234', _hasher);
    return acc;
  }

  Future<void> _seedDefaultDoctor() async {
    if (kPrivateBuild) {
      final acc = Account(id: randomHex(8), name: kPrivateName, username: kPrivateUser, role: 'doctor', admin: true);
      acc.setPassword(kPrivatePass, _hasher);
      acc.setPin('1234', _hasher);
      accounts.add(acc);
      accounts.add(_newDemoAccount());
      accounts.add(_newDispenserAccount());
    } else {
      // Public demo admin — safe to share in the repository.
      final acc = Account(id: randomHex(8), name: 'Clinic Admin', username: 'admin', role: 'doctor', admin: true, demo: true);
      acc.setPassword('Clinic@123', _hasher);
      acc.setPin('1234', _hasher);
      accounts.add(acc);
    }
    await _persist();
  }

  // ------------------------------------------------------------ setup + login
  Future<String?> setupDoctor({
    required String name,
    required String username,
    required String password,
    required String pin,
  }) async {
    if (name.trim().isEmpty) return 'Enter your full name.';
    final u = username.trim().toLowerCase();
    if (u.isEmpty) return 'Choose a username.';
    if (accounts.any((a) => a.username == u)) return 'That username is already taken.';
    if (password.length < 6) return 'Password must be at least 6 characters.';
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return 'PIN must be exactly 4 digits.';
    final acc = Account(id: randomHex(8), name: name.trim(), username: u, role: 'doctor', admin: true);
    acc.setPassword(password, _hasher);
    acc.setPin(pin, _hasher);
    acc.lastLogin = nowT();
    accounts.add(acc);
    lastUser = u;
    await _persist();
    _enter(acc);
    return null;
  }

  String? login(String username, String password) {
    final u = username.trim().toLowerCase();
    Account? acc;
    for (final a in accounts) {
      if (a.username == u) {
        acc = a;
        break;
      }
    }
    if (acc == null) return 'No account with that username.';
    if (!acc.active) return 'This account is disabled. Ask the doctor to enable it.';
    if (!_hasher.verify(password, acc.pwSalt, acc.pwHash)) return 'Incorrect password.';
    acc.lastLogin = nowT();
    lastUser = u;
    _persist();
    _enter(acc);
    return null;
  }

  String? loginPin(String pin) {
    final acc = lastAccount;
    if (acc == null) return 'Please sign in with your username and password.';
    if (!acc.active) return 'This account is disabled.';
    if (!acc.hasPin) return 'Please sign in with your username and password.';
    if (failedPins >= maxPinAttempts) return 'Too many attempts. Use your password.';
    if (!_hasher.verify(pin, acc.pinSalt, acc.pinHash)) {
      failedPins++;
      notifyListeners();
      return 'Incorrect PIN. ${maxPinAttempts - failedPins} attempt(s) left.';
    }
    acc.lastLogin = nowT();
    _persist();
    _enter(acc);
    return null;
  }

  void _enter(Account acc) {
    current = acc;
    locked = false;
    failedPins = 0;
    _startIdle();
    notifyListeners();
  }

  // ------------------------------------------------------------ lock / logout
  void lock() {
    if (locked) return;
    locked = true;
    current = null;
    _idle?.cancel();
    notifyListeners();
  }

  void logout() {
    lastUser = null;
    current = null;
    locked = true;
    failedPins = 0;
    _idle?.cancel();
    _persist();
    notifyListeners();
  }

  /// Call on any user interaction; restarts the 30-minute idle countdown.
  void resetIdle() {
    if (locked) return;
    _startIdle();
  }

  void _startIdle() {
    _idle?.cancel();
    _idle = Timer(const Duration(minutes: 30), lock);
  }

  // ------------------------------------------------------------ user management (doctor)
  Future<String?> addUser({
    required String name,
    required String username,
    required String password,
    required String role,
    String? pin,
  }) async {
    if (name.trim().isEmpty) return 'Enter the person\u2019s name.';
    final u = username.trim().toLowerCase();
    if (u.isEmpty) return 'Choose a username.';
    if (accounts.any((a) => a.username == u)) return 'That username is already taken.';
    if (!kAuthRoles.contains(role)) return 'Choose a role.';
    if (password.length < 6) return 'Password must be at least 6 characters.';
    if (pin != null && pin.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(pin)) return 'PIN must be exactly 4 digits.';
    final acc = Account(id: randomHex(8), name: name.trim(), username: u, role: role);
    acc.setPassword(password, _hasher);
    if (pin != null && pin.isNotEmpty) acc.setPin(pin, _hasher);
    accounts.add(acc);
    await _persist();
    notifyListeners();
    return null;
  }

  Future<void> setActive(String id, bool on) async {
    for (final a in accounts) {
      if (a.id == id) {
        a.active = on;
        break;
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> rename(String id, String name) async {
    for (final a in accounts) {
      if (a.id == id) {
        a.name = name.trim();
        break;
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> setRole(String id, String role) async {
    if (!kAuthRoles.contains(role)) return;
    for (final a in accounts) {
      if (a.id == id) {
        a.role = role;
        break;
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> setAdmin(String id, bool on) async {
    for (final a in accounts) {
      if (a.id == id) {
        a.admin = on;
        break;
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<String?> resetPassword(String id, String password) async {
    if (password.length < 6) return 'Password must be at least 6 characters.';
    for (final a in accounts) {
      if (a.id == id) {
        a.setPassword(password, _hasher);
        break;
      }
    }
    await _persist();
    notifyListeners();
    return null;
  }

  Future<String?> resetPin(String id, String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return 'PIN must be exactly 4 digits.';
    for (final a in accounts) {
      if (a.id == id) {
        a.setPin(pin, _hasher);
        break;
      }
    }
    await _persist();
    notifyListeners();
    return null;
  }

  Future<void> deleteUser(String id) async {
    if (current != null && current!.id == id) return; // cannot delete yourself
    accounts.removeWhere((a) => a.id == id);
    await _persist();
    notifyListeners();
  }

  /// Adds accounts synced from another device (matched by username). Existing
  /// accounts are never overwritten, so a device's own passwords stay intact.
  Future<int> importAccounts(List<Account> incoming) async {
    final names = accounts.map((a) => a.username.toLowerCase()).toSet();
    var added = 0;
    for (final a in incoming) {
      final u = a.username.toLowerCase();
      if (u.isEmpty || names.contains(u)) continue;
      accounts.add(a);
      names.add(u);
      added++;
    }
    if (added > 0) {
      await _persist();
      notifyListeners();
    }
    return added;
  }

  // ------------------------------------------------------------ persistence
  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kAccountsKey, jsonEncode(accounts.map((e) => e.toJson()).toList()));
      if (lastUser == null) {
        await prefs.remove(kLastUserKey);
      } else {
        await prefs.setString(kLastUserKey, lastUser!);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _idle?.cancel();
    super.dispose();
  }
}
