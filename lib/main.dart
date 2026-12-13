import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/app_state.dart';
import 'data/auth.dart';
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
    WidgetsBinding.instance.addObserver(this);
    app.onToast = _toast;
    auth.addListener(_syncRole);
  }

  @override
  void dispose() {
    auth.removeListener(_syncRole);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Fix the app role to the signed-in account's role (and swap demo data in/out).
  void _syncRole() {
    final u = auth.current;
    if (u != null) {
      app.roleLocked = true;
      if (app.role != u.role) {
        app.role = u.role;
        app.normalise();
      }
      if (u.demo && !app.demoMode) app.enterDemo();
      if (!u.demo && app.demoMode) app.exitDemo();
    } else {
      app.roleLocked = false;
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
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => MaterialApp(
          title: 'Clinic EMR',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(dark: app.dark),
          scaffoldMessengerKey: messengerKey,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(app.zoom)),
            child: child ?? const SizedBox(),
          ),
          home: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.equal, control: true): () => app.setZoom(app.zoom + 0.1),
              const SingleActivator(LogicalKeyboardKey.add, control: true): () => app.setZoom(app.zoom + 0.1),
              const SingleActivator(LogicalKeyboardKey.numpadAdd, control: true): () => app.setZoom(app.zoom + 0.1),
              const SingleActivator(LogicalKeyboardKey.minus, control: true): () => app.setZoom(app.zoom - 0.1),
              const SingleActivator(LogicalKeyboardKey.numpadSubtract, control: true): () => app.setZoom(app.zoom - 0.1),
              const SingleActivator(LogicalKeyboardKey.digit0, control: true): () => app.setZoom(1.0),
              const SingleActivator(LogicalKeyboardKey.numpad0, control: true): () => app.setZoom(1.0),
            },
            child: Focus(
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
          ),
        ),
      );
}
