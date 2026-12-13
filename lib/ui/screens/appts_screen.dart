import 'package:flutter/material.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../widgets.dart';

class ApptsScreen extends StatefulWidget {
  const ApptsScreen({super.key});
  @override
  State<ApptsScreen> createState() => _ApptsScreenState();
}

class _ApptsScreenState extends State<ApptsScreen> with FormCtls<ApptsScreen> {
  String pid = '';
  String time = '18:00';

  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  String _who(Appt a) => a.pid != 0 ? (app.patientById(a.pid)?.displayName ?? a.name) : a.name;
  String _ph(Appt a) => a.pid != 0 ? (app.patientById(a.pid)?.phone ?? '') : a.phone;

  @override
  Widget build(BuildContext context) {
    final d = addDays(today(), app.ad);
    final list = app.appts.where((a) => a.date == d).toList()..sort((a, b) => a.time.compareTo(b.time));
    final nav = Row(mainAxisSize: MainAxisSize.min, children: [
      Btn('←', sm: true, onTap: () {
        app.ad--;
        app.touch();
      }),
      const HGap(6),
      Btn('Today', sm: true, onTap: () {
        app.ad = 0;
        app.touch();
      }),
      const HGap(6),
      Btn('→', sm: true, onTap: () {
        app.ad++;
        app.touch();
      }),
    ]);

    final schedule = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Schedule', info: 'appts'),
        if (list.isEmpty)
          const Hint('No appointments.')
        else
          AppTable(
            dense: true,
            minWidth: 600,
            cols: const [TCol('Time', width: 56), TCol('Patient', flex: 2.4), TCol('Reason', flex: 2), TCol('Status', flex: 1.2), TCol('', flex: 3.4, right: true)],
            rows: [
              for (final a in list)
                TRow([
                  Text(a.time, style: ts(w: w6)),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_who(a)), Text(_ph(a), style: ts(size: 12, color: C.faint))]),
                  Text(a.reason),
                  a.st == 'Booked' ? St(a.st, kind: 'Waiting') : a.st == 'Arrived' ? St(a.st, kind: 'Consulted') : a.st == 'Done' ? St(a.st, kind: 'Billed') : St(a.st),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.end, children: [
                      if (a.st == 'Booked') Btn('Check in', sm: true, pri: true, onTap: () => app.apIn(a)),
                      SizedBox(
                        width: 120,
                        child: Drop(
                          dense: true,
                          value: a.st,
                          items: const ['Booked', 'Arrived', 'Done', 'No-show', 'Cancelled'],
                          onChanged: (v) => app.apSet(a, v),
                        ),
                      ),
                    ]),
                  ),
                ]),
            ],
          ),
      ]),
    );

    final book = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Book', info: 'appts'),
        const Lbl('Patient', info: 'appts', top: 0),
        Drop(
          value: pid,
          items: ['', ...app.patients.map((p) => '${p.id}')],
          labels: ['New or walk-in', ...app.patients.map((p) => '${p.displayName} · ${p.mr}')],
          onChanged: (v) => setState(() => pid = v),
        ),
        if (pid.isEmpty) ...[
          const Lbl('Name', info: 'appts'),
          Field(ctl('n')),
          const Lbl('Phone', info: 'appts'),
          Field(ctl('ph'), keyboard: TextInputType.phone),
        ],
        const Lbl('Time', info: 'appts'),
        TimeField(value: time, onChanged: (v) => setState(() => time = v)),
        const Lbl('Reason', info: 'appts'),
        Field(ctl('r')),
        const VGap(14),
        Btn('Book', pri: true, full: true, onTap: () {
          final before = app.appts.length;
          app.apBook(pid: int.tryParse(pid) ?? 0, name: val('n'), phone: val('ph'), time: time, reason: val('r'));
          if (app.appts.length > before) {
            clearCtl(['n', 'ph', 'r']);
            setState(() => pid = '');
          }
        }),
      ]),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead('Appointments', sub: d == today() ? 'Today' : d, right: nav),
      Cols([ColW(schedule, flex: 1.6), ColW(book)], breakpoint: 800),
    ]);
  }
}
