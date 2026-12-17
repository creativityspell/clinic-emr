import 'package:flutter/material.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../io/remind.dart';
import '../widgets.dart';

Widget queueScreen(BuildContext context) {
  final P = app.todayQueue;
  final t = today();
  final w = P.where((p) => p.status == 'Waiting').length;
  final col = P.fold<double>(0, (a, p) => a + (p.bill.closed ? p.bill.pay.fold<double>(0, (x, y) => x + y.a) : 0));
  final ap = app.appts.where((a) => a.date == t && a.st == 'Booked').toList()..sort((a, b) => a.time.compareTo(b.time));
  final ap4 = ap.take(4).toList();
  final fu = app.patients.where((p) => p.fuDate.isNotEmpty && dayDiff(t, p.fuDate) <= 3).toList();
  final first = app.role == 'reception' ? 'bill' : app.role == 'lhv' ? 'rx' : 'consult';
  Widget tile(String l, String v, Color accent) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 22, height: 3, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(2))),
          const VGap(8),
          Hint(l),
          const VGap(2),
          Text(v, style: ts(size: 28, w: w65, ls: -.6, color: C.ink)),
        ]),
      );

  final queue = AppCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const H('Queue', info: 'queue'),
      if (P.isEmpty)
        const EmptyBox('Nobody in the queue yet. Register a patient or check in an appointment.')
      else
        AppTable(
          minWidth: 560,
          cols: const [TCol('Token', width: 56), TCol('Patient', flex: 3), TCol('Age', width: 60), TCol('Visit', flex: 1.2), TCol('Status', flex: 1.2), TCol('', width: 80, right: true)],
          rows: [
            for (final p in P)
              TRow([
                Text('${p.tok}', style: ts(w: w65)),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 6, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(p.displayName),
                    if (p.allergies.isNotEmpty) const AlgPill('Allergy', size: 11),
                    if (app.missing(p).isNotEmpty) Inc('incomplete', onTap: () => app.editRec(p.id)),
                  ]),
                  Text('${p.mr}${p.phones2.isNotEmpty ? ' · +${p.phones2.length} number(s)' : ''}', style: ts(size: 12, color: C.faint)),
                ]),
                Text(p.ageText),
                Text(p.visit),
                St(p.status),
                Btn('Profile', sm: true, onTap: () => app.openProfile(p.id)),
              ], onTap: () => app.startVisit(p.id, first)),
          ],
        ),
    ]),
  );

  final apCard = AppCard(
    margin: const EdgeInsets.only(bottom: 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const H('Next appointments', info: 'appts'),
      if (ap4.isEmpty) const Hint('None left today.'),
      for (var i = 0; i < ap4.length; i++)
        LineItem(
          first: i == 0,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [TextSpan(text: ap4[i].time, style: ts(w: w6)), TextSpan(text: '  ${ap4[i].pid != 0 ? (app.patientById(ap4[i].pid)?.displayName ?? ap4[i].name) : ap4[i].name}')])),
            Text(ap4[i].reason, style: ts(size: 12, color: C.faint)),
          ]),
        ),
    ]),
  );

  final fuCard = AppCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const H('Follow-ups due', info: 'queue'),
      if (fu.isEmpty) const Hint('Nobody due.'),
      for (var i = 0; i < fu.length; i++)
        LineItem(
          first: i == 0,
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(fu[i].displayName),
              Text(dayDiff(t, fu[i].fuDate) < 0 ? 'overdue' : 'due ${fu[i].fuDate}', style: ts(size: 12, color: C.faint)),
            ])),
            Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.end, children: [
              Btn('WhatsApp', sm: true, pri: true, onTap: fu[i].phone.isEmpty ? null : () => remindWhatsApp(fu[i], app.clinic.name)),
              Btn('SMS', sm: true, onTap: fu[i].phone.isEmpty ? null : () => remindSms(fu[i], app.clinic.name)),
            ]),
          ]),
        ),
    ]),
  );

  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    SectionHead('Today', sub: longToday(), right: Btn('New patient', pri: true, onTap: () {
      app.edit = null;
      app.pt = 'new';
      app.go('reg');
    })),
    TileRow([tile('Waiting', '$w', C.acc), tile('Seen today', '${P.length - w}', C.blue), tile('Collected', pkr(col), C.amb), tile('Appointments left', '${ap.length}', C.faint)]),
    const VGap(16),
    Cols([ColW(queue, flex: 1.8), ColW(Column(children: [apCard, fuCard]))], breakpoint: 800),
  ]);
}
