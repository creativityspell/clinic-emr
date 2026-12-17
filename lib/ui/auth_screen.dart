// Lock screen: 4-digit PIN or username + password.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/auth.dart';
import 'widgets.dart';

// ------------------------------------------------------------------ shared scaffold

Widget _authWrap(Widget child) => Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: C.bg,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: child,
            ),
          ),
        ),
      ),
    );

Widget _brand() => Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: C.accl, borderRadius: BorderRadius.circular(14)),
          child: Icon(Icons.medical_services_outlined, color: C.acc, size: 28),
        ),
        const VGap(14),
        Text('Clinic EMR', style: ts(size: 24, w: w65, ls: -.5)),
        const VGap(4),
        Text('Offline clinic record, encrypted on this device', style: ts(size: 13, color: C.mute)),
      ],
    );

// ------------------------------------------------------------------ lock screen

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _keyFocus = FocusNode();
  String _pin = '';
  String? _err;
  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    // If the last user has a PIN, prefer the quick PIN pad.
    final acc = auth.lastAccount;
    _showPassword = acc == null || !acc.hasPin || auth.failedPins >= AuthController.maxPinAttempts;
    _username.text = auth.lastUser ?? '';
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _keyFocus.dispose();
    super.dispose();
  }

  void _onKey(KeyEvent e) {
    if (e is! KeyDownEvent) return;
    if (_showPassword || auth.lastAccount == null) return;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.backspace) {
      _pinBack();
      return;
    }
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      _submitPin();
      return;
    }
    final ch = e.character;
    if (ch != null && ch.length == 1 && '0123456789'.contains(ch)) _pinDigit(ch);
  }

  void _pinDigit(String d) {
    _keyFocus.requestFocus();
    setState(() {
      if (_pin.length < 4) _pin += d;
      _err = null;
    });
    if (_pin.length == 4) _submitPin();
  }

  void _pinBack() {
    _keyFocus.requestFocus();
    if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _submitPin() {
    if (_pin.length != 4) return;
    final e = auth.loginPin(_pin);
    setState(() {
      _err = e;
      _pin = '';
      if (auth.failedPins >= AuthController.maxPinAttempts) _showPassword = true;
    });
  }

  Future<void> _submitPassword() async {
    setState(() => _err = null);
    final e = auth.login(_username.text, _password.text);
    setState(() => _err = e);
  }

  @override
  Widget build(BuildContext context) {
    final acc = auth.lastAccount;
    return _authWrap(KeyboardListener(
      focusNode: _keyFocus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _brand(),
        const VGap(20),
        Row(children: [
          Icon(Icons.lock_outline, size: 16, color: C.mute),
          const HGap(6),
          Expanded(child: Text(_showPassword ? 'Sign in' : 'Unlock', style: ts(size: 15, w: w6))),
          if (!_showPassword && acc != null)
            GestureDetector(
              onTap: auth.logout,
              child: Text('Sign out', style: ts(size: 12.5, color: C.mute, deco: TextDecoration.underline)),
            ),
        ]),
        const VGap(10),
        if (!_showPassword && acc != null) ...[
          Text('Welcome back, ${acc.name.isEmpty ? acc.username : acc.displayName}', textAlign: TextAlign.center, style: ts(size: 13, color: C.mute)),
          const VGap(14),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 4; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                width: 14,
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _pin.length ? C.acc : Colors.transparent,
                  border: Border.all(color: i < _pin.length ? C.acc : C.line, width: 1.5),
                ),
              ),
          ]),
          const VGap(18),
          _PinPad(onDigit: _pinDigit, onBack: _pinBack),
          const VGap(12),
          GestureDetector(
            onTap: () => setState(() {
              _showPassword = true;
              _err = null;
            }),
            child: Center(child: Text('Use password instead', style: ts(size: 12.5, color: C.acc, deco: TextDecoration.underline))),
          ),
        ] else ...[
          Lbl('Username'),
          Field(_username, hint: 'username'),
          Lbl('Password'),
          Field(_password, hint: 'password', obscure: true, onSubmit: () => _submitPassword()),
          const VGap(14),
          Btn('Sign in', pri: true, full: true, onTap: _submitPassword),
          if (auth.lastAccount != null) ...[
            const VGap(10),
            GestureDetector(
              onTap: () => setState(() {
                _showPassword = false;
                _err = null;
                _pin = '';
              }),
              child: Center(child: Text('Back to PIN', style: ts(size: 12.5, color: C.acc, deco: TextDecoration.underline))),
            ),
          ],
        ],
        if (_err != null) ...[
          const VGap(12),
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: C.redl, borderRadius: BorderRadius.circular(8)), child: Text(_err!, style: ts(size: 12.5, color: C.red))),
        ],
      ]),
    )));
  }
}

class _PinPad extends StatelessWidget {
  final void Function(String) onDigit;
  final VoidCallback onBack;
  const _PinPad({required this.onDigit, required this.onBack});

  @override
  Widget build(BuildContext context) {
    Widget key(String label, [String? digit]) => Material(
          color: C.soft,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: digit == null ? onBack : () => onDigit(digit),
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 48,
              child: Center(child: digit == null ? Icon(Icons.backspace_outlined, size: 20, color: C.mute) : Text(label, style: ts(size: 18, w: w6))),
            ),
          ),
        );
    return Column(children: [
      Row(children: [
        Expanded(child: key('1', '1')),
        const HGap(10),
        Expanded(child: key('2', '2')),
        const HGap(10),
        Expanded(child: key('3', '3')),
      ]),
      const VGap(10),
      Row(children: [
        Expanded(child: key('4', '4')),
        const HGap(10),
        Expanded(child: key('5', '5')),
        const HGap(10),
        Expanded(child: key('6', '6')),
      ]),
      const VGap(10),
      Row(children: [
        Expanded(child: key('7', '7')),
        const HGap(10),
        Expanded(child: key('8', '8')),
        const HGap(10),
        Expanded(child: key('9', '9')),
      ]),
      const VGap(10),
      Row(children: [
        Expanded(child: SizedBox(height: 48)),
        const HGap(10),
        Expanded(child: key('0', '0')),
        const HGap(10),
        Expanded(child: key('', null)),
      ]),
    ]);
  }
}
