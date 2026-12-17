import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/app_state.dart';
import 'data/auth.dart';
import 'data/cloud_sync.dart';
import 'ui/auth_screen.dart';
import 'ui/shell.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  app = AppState();
  auth = AuthController();
  await Future.wait([app.init(), auth.init()]);
  runApp(const EmrApp());
}

class EmrApp extends StatefulWidget {
  const EmrApp({super.key});
  @override
  State<EmrApp> createState() => _EmrAppState();
}

class _EmrAppState extends State<EmrApp> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _dark = app.dark;
    _zoom = app.zoom;
    WidgetsBinding.instance.addObserver(this);
    app.onToast = _toast;
    app.onAutoCloud = CloudSync.backup;
    app.addListener(_onLook);
    auth.addListener(_syncRole);
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
    _startAutoSync();
  }

  bool _dark = false;
  double _zoom = 1;

  /// Theme and zoom only. Everyday edits must not rebuild the whole app.
  void _onLook() {
    if (!mounted) return;
    if (app.dark == _dark && (app.zoom - _zoom).abs() < 0.001) return;
    setState(() {
      _dark = app.dark;
      _zoom = app.zoom;
    });
  }

  @override
  void dispose() {
    app.removeListener(_onLook);
    _syncTimer?.cancel();
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    auth.removeListener(_syncRole);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Global zoom shortcuts: Ctrl + / Ctrl - / Ctrl 0.
  bool _onHardwareKey(KeyEvent e) {
    if (e is! KeyDownEvent) return false;
    if (!HardwareKeyboard.instance.isControlPressed) return false;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.equal || k == LogicalKeyboardKey.add || k == LogicalKeyboardKey.numpadAdd) {
      app.setZoom(app.zoom + 0.1);
      return true;
    }
    if (k == LogicalKeyboardKey.minus || k == LogicalKeyboardKey.numpadSubtract) {
      app.setZoom(app.zoom - 0.1);
      return true;
    }
    if (k == LogicalKeyboardKey.digit0 || k == LogicalKeyboardKey.numpad0) {
      app.setZoom(1.0);
      return true;
    }
    return false;
  }

  bool _synced = false;
  Timer? _syncTimer;

  void _startAutoSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      if (!auth.locked && !app.demoMode && app.cloudAuto) CloudSync.syncNow();
    });
  }

  /// Fix the app role to the signed-in account's role (and swap demo data in/out).
  void _syncRole() {
    final u = auth.current;
    if (u != null && !auth.locked) {
      app.roleLocked = true;
      if (app.role != u.role) {
        app.role = u.role;
        app.normalise();
      }
      if (u.demo && !app.demoMode) app.enterDemo();
      if (!u.demo && app.demoMode) app.exitDemo();
      // Pull/push once per unlock so phone and desktop converge.
      if (app.cloudAuto && !_synced) {
        _synced = true;
        Future.delayed(const Duration(milliseconds: 1200), () async {
          final r = await CloudSync.syncNow();
          if (r.startsWith('Pulled')) app.toast(r);
        });
      }
    } else {
      app.roleLocked = false;
      _synced = false;
      if (app.demoMode) app.exitDemo();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive || state == AppLifecycleState.detached) {
      app.saveNow();
      auth.lock();
    } else if (state == AppLifecycleState.resumed) {
      auth.resetIdle();
      if (app.cloudAuto) CloudSync.syncNow();
    }
  }

  void _toast(String m) {
    final s = messengerKey.currentState;
    final ctx = messengerKey.currentContext;
    if (s == null) return;
    final wide = ctx != null && MediaQuery.of(ctx).size.width > 520;
    s.hideCurrentSnackBar();
    s.showSnackBar(SnackBar(
      content: Text(m, style: ts(color: C.bg)),
      backgroundColor: C.ink,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(milliseconds: 2800),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      width: wide ? 460 : null,
      margin: wide ? null : const EdgeInsets.fromLTRB(14, 0, 14, 24),
    ));
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Clinic EMR',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(dark: _dark),
        scaffoldMessengerKey: messengerKey,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(_zoom)),
          child: child ?? const SizedBox(),
        ),
        home: Focus(
          autofocus: true,
          child: ListenableBuilder(
            listenable: auth,
            builder: (context, _) {
              if (!auth.ready) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              if (auth.locked) return const LockScreen();
              // Reset the 30-minute idle countdown on any tap/click inside the app.
              return Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => auth.resetIdle(),
                child: const Shell(),
              );
            },
          ),
        ),
      );
}
