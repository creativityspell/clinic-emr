import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/auth.dart';
import '../core/util.dart';
import 'screens/registry.dart';
import 'widgets.dart';

const Map<String, IconData> _icons = {
  'queue': Icons.today_outlined,
  'appts': Icons.event_outlined,
  'reg': Icons.people_outline,
  'visit': Icons.medical_services_outlined,
  'maternity': Icons.pregnant_woman,
  'ward': Icons.bed_outlined,
  'surgery': Icons.content_cut,
  'dispensary': Icons.medication_outlined,
  'desk': Icons.dashboard_outlined,
};

class Shell extends StatelessWidget {
  const Shell({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (ctx, _) {
          if (!app.ready0) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          final narrow = narrowOf(ctx);
          final body = Container(
            color: C.bg,
            child: SingleChildScrollView(
              key: PageStorageKey('scroll-${app.screen}'),
              padding: EdgeInsets.fromLTRB(narrow ? 14 : 32, narrow ? 16 : 26, narrow ? 14 : 32, 60),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    switchInCurve: Curves.easeOut,
                    // Fade the incoming page only. Keeping the outgoing page
                    // mounted doubles the work for no visible gain.
                    layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
                    child: KeyedSubtree(
                      key: ValueKey(app.screen),
                      child: KeyedSubtree(key: ValueKey('${app.screen}-${app.dataRev}'), child: buildScreen(ctx, app.screen)),
                    ),
                  ),
                ),
              ),
            ),
          );
          if (narrow) {
            return Scaffold(
              backgroundColor: C.bg,
              body: SafeArea(child: Column(children: [_Header(), Expanded(child: body), _BottomNav()])),
            );
          }
          return Scaffold(
            backgroundColor: C.bg,
            body: Row(children: [
              RepaintBoundary(child: _Sidebar(app.screen)),
              Expanded(child: Column(children: [_Header(), Expanded(child: body)])),
            ]),
          );
        },
      );
}

class _Sidebar extends StatelessWidget {
  final String screen;
  const _Sidebar(this.screen);
  @override
  Widget build(BuildContext context) {
    final ok = app.allowed;
    return Container(
      width: 184,
      decoration: BoxDecoration(color: C.card, border: Border(right: BorderSide(color: C.line))),
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(10, 14, 10, 14), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 14),
            child: Row(children: [
              Container(width: 28, height: 28, decoration: BoxDecoration(color: C.acc, borderRadius: BorderRadius.circular(8)), child: Icon(Icons.add, color: C.bg, size: 20)),
              const HGap(9),
              Expanded(child: Text(app.clinic.name.isEmpty ? 'Clinic' : app.clinic.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(size: 13, w: w65, height: 1.2))),
            ]),
          ),
          for (var g = 0; g < kGroupScreens.length; g++) ...[
            if (kGroupScreens[g].any(ok.contains)) ...[
              if (kGroupTitles[g].isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(10, 14, 10, 4), child: Text(kGroupTitles[g].toUpperCase(), style: ts(size: 10.5, w: w6, color: C.faint, ls: .8))),
              for (final k in kGroupScreens[g].where(ok.contains)) _NavItem(k, screen),
            ],
          ],
        ]),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String k;
  final String screen;
  const _NavItem(this.k, this.screen);
  @override
  Widget build(BuildContext context) {
    final on = screen == k;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        decoration: BoxDecoration(color: on ? C.accl : Colors.transparent, borderRadius: BorderRadius.circular(10)),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => app.go(k),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  width: 3,
                  height: on ? 16 : 4,
                  decoration: BoxDecoration(color: on ? C.acc : Colors.transparent, borderRadius: BorderRadius.circular(2)),
                ),
                const HGap(8),
                Icon(_icons[k], size: 18, color: on ? C.acc : C.mute),
                const HGap(9),
                Expanded(child: Text(kScreenName[k]!, style: ts(size: 13.5, w: on ? w6 : w5, color: on ? C.acc : C.ink))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav();
  @override
  Widget build(BuildContext context) {
    final ok = app.allowed;
    return Container(
      decoration: BoxDecoration(color: C.card, border: Border(top: BorderSide(color: C.line))),
      height: 58,
      child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 4), children: [
        for (final k in ok)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => app.go(k),
            child: SizedBox(
              width: 78,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  width: 70,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(color: app.screen == k ? C.accl : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(_icons[k], size: 20, color: app.screen == k ? C.acc : C.mute),
                    const VGap(2),
                    Text(kScreenName[k]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(size: 10.5, w: app.screen == k ? w6 : w5, color: app.screen == k ? C.acc : C.mute)),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    final narrow = narrowOf(context);
    final n = app.notes();
    final preset = app.modSurg ? 'OPD + Maternity + Surgery' : app.modMat ? 'OPD + Maternity' : 'OPD only';
    final roleDrop = SizedBox(
      width: narrow ? 150 : 200,
      child: Drop(dense: true, value: app.role, items: kRoleName.keys.toList(), labels: kRoleName.values.toList(), onChanged: app.setRole),
    );
    final whoLabel = auth.current?.displayName ?? auth.lastUser ?? 'Staff';
    final accountChip = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!narrow) ...[
          Icon(Icons.person_outline, size: 15, color: C.mute),
          const HGap(5),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 150),
            child: Text(whoLabel, overflow: TextOverflow.ellipsis, style: ts(size: 12.5, color: C.mute, w: w5)),
          ),
          const HGap(10),
        ],
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: auth.lock,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(border: Border.all(color: C.line), borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.lock_outline, size: 14, color: C.mute),
              const HGap(5),
              Text('Lock', style: ts(size: 12, w: w6, color: C.mute)),
            ]),
          ),
        ),
      ],
    );
    return Container(
      height: 56,
      padding: EdgeInsets.symmetric(horizontal: narrow ? 12 : 24),
      decoration: BoxDecoration(color: C.card, border: Border(bottom: BorderSide(color: C.line))),
      child: SafeArea(
        bottom: false,
        child: Row(children: [
          Expanded(
            child: Text(narrow ? (app.clinic.name.isEmpty ? 'Clinic' : app.clinic.name) : longToday(), overflow: TextOverflow.ellipsis, style: ts(size: 13, color: C.mute, w: w5)),
          ),
          if (!narrow && app.isDoc)
            Padding(padding: const EdgeInsets.only(right: 10), child: Pill(preset, bg: C.soft, fg: C.mute, onTap: () => app.goTo('desk', 'svc'))),
          if (!narrow)
            ListenableBuilder(
              listenable: app.chrome,
              builder: (bc, _) {
              final s = app.saveState;
              final icon = switch (s) {
                0 => Icons.cloud_off,
                1 => Icons.check_circle_outline,
                2 => Icons.cloud_outlined,
                _ => Icons.cloud_done,
              };
              final color = switch (s) {
                0 => C.amb,
                1 => C.acc,
                2 => C.blue,
                _ => C.acc,
              };
              final label = switch (s) {
                0 => 'Not saved',
                1 => 'Saved on this device',
                2 => 'Saved online',
                _ => 'Saved on device and online',
              };
              final chip = switch (s) {
                0 => C.ambl,
                2 => C.bluel,
                _ => C.accl,
              };
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showInfo(bc, 'sync'),
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: chip, borderRadius: BorderRadius.circular(99)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icon, size: 14, color: color),
                      const HGap(4),
                      Text(label, style: ts(size: 12, w: w5, color: color)),
                    ]),
                  ),
                ),
              );
            }),
          Builder(
            builder: (bc) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _bell(bc, n),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Stack(clipBehavior: Clip.none, children: [
                  Icon(Icons.notifications_none, size: 22, color: C.ink),
                  if (n.isNotEmpty)
                    Positioned(
                      right: -5,
                      top: -4,
                      child: Container(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1), decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(99)), child: Text('${n.length}', style: ts(size: 10, w: w6, color: Colors.white))),
                    ),
                ]),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              app.dark = !app.dark;
              app.touch();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Tooltip(message: app.dark ? 'Light mode' : 'Dark mode', child: Icon(app.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20, color: C.mute)),
            ),
          ),
          const HGap(6),
          app.roleLocked ? accountChip : roleDrop,
        ]),
      ),
    );
  }

  void _bell(BuildContext anchor, List<NoteItem> n) {
    showAnchoredPopover(
      anchor,
      width: 340,
      alignRight: true,
      estHeight: 260,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text('Notifications', style: ts(size: 13.5, w: w65)),
        const VGap(6),
        if (n.isEmpty) Text('Nothing needs attention right now.', style: ts(size: 13, color: C.mute)),
        for (final x in n)
          InkWell(
            onTap: () {
              Navigator.of(anchor, rootNavigator: true).pop();
              x.go();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(x.title, style: ts(size: 13, w: w6)),
                Text(x.body, style: ts(size: 12.5, color: C.mute)),
              ]),
            ),
          ),
      ]),
    );
  }
}
