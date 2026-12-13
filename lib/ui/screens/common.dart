import 'package:flutter/material.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/constants.dart';
import '../../data/models.dart';
import '../attachment_panel.dart';
import '../widgets.dart';

Widget needPatient() => AppCard(
      child: Center(
        child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('Choose a patient from the ', style: ts(color: C.mute)),
          GestureDetector(onTap: () => app.go('queue'), child: Text('queue', style: ts(color: C.acc, w: w6))),
          Text(' first.', style: ts(color: C.mute)),
        ]),
      ),
    );

Widget statusPill(String s) => St(s);

class PatientBanner extends StatelessWidget {
  final Patient p;
  const PatientBanner(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final v = p.vitals;
    final m = app.missing(p);
    final chips = <Widget>[];
    final sys = v['sys'], dia = v['dia'], pulse = v['pulse'], temp = v['temp'], spo2 = v['spo2'];
    if (sys != null) chips.add(Vc('BP ${fmtNum(sys)}/${fmtNum(dia)}', bad: sys >= 140 || (dia ?? 0) >= 90));
    if (pulse != null) chips.add(Vc('Pulse ${fmtNum(pulse)}', bad: pulse < 60 || pulse > 100));
    if (temp != null) chips.add(Vc('Temp ${fmtNum(temp)}°C', bad: temp >= 38));
    if (spo2 != null) chips.add(Vc('SpO2 ${fmtNum(spo2)}%', bad: spo2 < 94));
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(p.displayName, style: ts(size: 17, w: w65)),
          Text('${p.mr} · ${p.ageText} · ${p.sex.isEmpty ? 'gender not recorded' : p.sex} · Token ${p.tok}', style: ts(size: 12.5, color: C.mute)),
        ]),
        if (p.allergies.isNotEmpty) AlgPill('Allergy: ${p.allergies.join(', ')}') else Pill(p.allRec ? 'No known allergies' : 'Allergies not recorded', bg: C.soft, fg: C.mute),
        if (p.chronic.isNotEmpty) Vc(p.chronic.join(', ')),
        ...chips,
        Btn('Profile', sm: true, onTap: () => app.openProfile(p.id)),
        if (m.isNotEmpty) Inc('${m.length} details missing', onTap: () => app.editRec(p.id)),
        St(p.status),
      ]),
    );
  }
}

/// Labs and imaging: order a test, record results.
class LabsPanel extends StatefulWidget {
  final Patient p;
  const LabsPanel(this.p, {super.key});
  @override
  State<LabsPanel> createState() => _LabsPanelState();
}

class _LabsPanelState extends State<LabsPanel> {
  int sel = 0;
  bool inHouse = true;
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final order = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Order a test', info: 'labs'),
        const Lbl('Test', top: 0),
        Drop(value: '$sel', items: [for (var i = 0; i < kLab.length; i++) '$i'], labels: [for (final x in kLab) '${x[0]} · ${pkr(x[1] as num)}'], onChanged: (v) => setState(() => sel = int.parse(v))),
        const VGap(12),
        Seg(items: const [['in', 'In-house'], ['out', 'Outside lab']], value: inHouse ? 'in' : 'out', onChanged: (v) => setState(() => inHouse = v == 'in')),
        const VGap(14),
        Btn('Order', pri: true, full: true, onTap: () => app.labAdd(p, kLab[sel][0] as String, (kLab[sel][1] as num).toDouble(), inHouse)),
        const VGap(8),
        const Hint('In-house tests are added to the bill.'),
      ]),
    );
    final results = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Results', info: 'labs'),
        if (p.labs.isEmpty) const Hint('No tests ordered.'),
        for (var i = 0; i < p.labs.length; i++) _LabRow(key: ValueKey('lab-${p.id}-$i'), p: p, i: i),
      ]),
    );
    final attachments = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Imaging and attachments', info: 'files'),
        AttachmentPanel(patient: p),
      ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Cols([ColW(order, fixed: 300), ColW(results)], breakpoint: 760),
      const VGap(16),
      attachments,
    ]);
  }
}

class _LabRow extends StatelessWidget {
  final Patient p;
  final int i;
  const _LabRow({super.key, required this.p, required this.i});
  @override
  Widget build(BuildContext context) {
    final l = p.labs[i];
    return LineItem(
      first: i == 0,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [Text(l.t, style: ts(w: w6)), Pill(l.place), Text(l.date, style: ts(size: 12, color: C.faint))])),
          if (l.res.isEmpty) Pill('Ordered') else Pill(l.flag, bg: l.flag == 'Abnormal' ? C.ambl : C.accl, fg: l.flag == 'Abnormal' ? C.amb : C.acc),
        ]),
        const VGap(6),
        Row(children: [
          Expanded(child: BField(value: l.res, hint: 'Result', dense: true, onChanged: (v) {
            l.res = v;
            app.quiet();
          })),
          const HGap(8),
          SizedBox(width: 120, child: Drop(dense: true, value: l.flag, items: const ['Normal', 'Abnormal'], onChanged: (v) {
            l.flag = v;
            app.touch();
          })),
        ]),
      ]),
    );
  }
}
