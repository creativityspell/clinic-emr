import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/util.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/reports.dart';
import '../../io/export.dart';
import '../widgets.dart';

class ReportsPanel extends StatefulWidget {
  const ReportsPanel({super.key});
  @override
  State<ReportsPanel> createState() => _ReportsPanelState();
}

class _ReportsPanelState extends State<ReportsPanel> with FormCtls<ReportsPanel> {
  static const _sur = ['Surprise me: ', 'Here is one worth a look: ', 'Have you checked this? '];
  final math.Random _rnd = math.Random();

  @override
  void dispose() {
    disposeCtls();
    super.dispose();
  }

  void _set(void Function() f) {
    f();
    app.touch();
  }

  String _cell(String k, Object? v) {
    if (v is List) return v.join(', ');
    if (v == null) return '';
    if (kMoney.contains(k) && v.toString().isNotEmpty) return pkr(v is num ? v : (double.tryParse(v.toString()) ?? 0));
    if (k == 'daysLeft' && v is num) return v < 0 ? 'expired ${-v}d' : '$v d';
    return v.toString();
  }

  @override
  Widget build(BuildContext context) {
    final c = app.rb;
    final D = dsOf(c.ds);
    final R = rbRun(app, c);
    final cols = (c.cols != null && c.cols!.isNotEmpty) ? c.cols! : D.f.map((x) => x.k).take(6).toList();
    String lbl(String k) => D.f.firstWhere((x) => x.k == k, orElse: () => FieldDef(k, k, 'text')).label;
    final nums = D.f.where((x) => x.type == 'num').toList();
    final groupable = D.f.where((x) => x.type == 'text' || x.type == 'tags').toList();
    final nonTag = D.f.where((x) => x.type != 'tags').toList();
    String? barKey = R.grouped ? 'value' : (ftype(c.ds, c.sort) == 'num' ? c.sort : (nums.isEmpty ? null : nums.first.k));
    final presets = reportPresets();
    final note = R.total > 0 ? '${R.rows.length} of ${R.total} ${R.grouped ? 'groups' : 'rows'}' : 'No rows match';
    String top = '';
    if (R.rows.isNotEmpty) {
      final r = R.rows.first;
      top = R.grouped ? 'Top: ${r['group']} (${c.met == 'count' ? r['value'] : pkr((r['value'] as num?) ?? 0)})' : 'First: ${r[cols.first]}';
    }

    final starts = Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text('Start from', style: ts(w: w65)),
        for (var i = 0; i < presets.length; i++) TagChip(presets[i].n, on: app.rbName == presets[i].n, onTap: () => rbPresetIndex(app, i)),
        TagChip('Surprise me', on: false, onTap: () {
          final i = _rnd.nextInt(presets.length);
          app.rbFun = _sur[_rnd.nextInt(_sur.length)];
          rbPresetIndex(app, i, keepFun: true);
        }),
        for (final s in app.saved)
          TagChip('★ ${s.n}', on: app.rbName == s.n, onTap: () {
            app.rbName = s.n;
            rbApply(app, s.c);
            app.rbFun = '';
            app.touch();
          }),
      ]),
    );

    final builder = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const H('Build a report', info: 'reports'),
        Seg(items: [for (final e in kDs.entries) [e.key, e.value.label]], value: c.ds, onChanged: (k) {
          rbApply(app, ReportCfg(ds: k));
          app.rbName = '';
          app.touch();
        }),
        const Lbl('Filters', info: 'reports'),
        for (var i = 0; i < c.f.length; i++) _filterRow(c, i, nonTag),
        Align(alignment: Alignment.centerLeft, child: Btn('+ Add filter', sm: true, onTap: () {
          final d = nonTag.first;
          _set(() => c.f.add(RFilter(d.k, (kOps[d.type] ?? kOps['text']!).first[0], '')));
        })),
        if (D.tags) ...[
          const Lbl('Tags (must have all)', info: 'tags', top: 16),
          Chips([for (final t in kReportTags) TagChip(t, on: c.tags.contains(t), onTap: () => _set(() => c.tags.contains(t) ? c.tags.remove(t) : c.tags.add(t)))]),
        ],
        const Lbl('Group by', info: 'reports', top: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          SizedBox(width: 150, child: Drop(value: c.grp, items: ['', ...groupable.map((x) => x.k)], labels: ['No grouping', ...groupable.map((x) => x.label)], onChanged: (v) => _set(() => c.grp = v))),
          if (c.grp.isNotEmpty) SizedBox(width: 120, child: Drop(value: c.met, items: const ['count', 'sum', 'avg'], labels: const ['Count', 'Total of', 'Average of'], onChanged: (v) => _set(() => c.met = v))),
          if (c.grp.isNotEmpty && c.met != 'count' && nums.isNotEmpty) SizedBox(width: 150, child: Drop(value: c.mf, items: nums.map((x) => x.k).toList(), labels: nums.map((x) => x.label).toList(), onChanged: (v) => _set(() => c.mf = v))),
        ]),
        const Lbl('Sort and limit', info: 'reports', top: 16),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (c.grp.isEmpty) SizedBox(width: 150, child: Drop(value: c.sort, items: nonTag.map((x) => x.k).toList(), labels: nonTag.map((x) => x.label).toList(), onChanged: (v) => _set(() => c.sort = v))),
          Seg(items: const [['asc', 'Low first'], ['desc', 'High first']], value: c.dir, onChanged: (v) => _set(() => c.dir = v)),
          SizedBox(width: 80, child: Drop(value: '${c.lim}', items: const ['10', '20', '50', '100'], onChanged: (v) => _set(() => c.lim = int.parse(v)))),
        ]),
        if (c.grp.isEmpty) ...[
          const Lbl('Columns', info: 'reports', top: 16),
          Chips([
            for (final x in D.f)
              TagChip(x.label, on: cols.contains(x.k), onTap: () {
                final all = D.f.map((y) => y.k).toList();
                var cc = List<String>.from(cols);
                cc = cc.contains(x.k) ? cc.where((y) => y != x.k).toList() : all.where((y) => y == x.k || cc.contains(y)).toList();
                _set(() => c.cols = cc.isEmpty ? [x.k] : cc);
              }),
          ]),
        ],
        const VGap(16),
        Btn('Reset', onTap: () {
          rbApply(app, ReportCfg(ds: c.ds));
          app.rbName = '';
          app.touch();
        }),
      ]),
    );

    Widget results;
    if (R.rows.isEmpty) {
      results = const EmptyBox('Nothing matches these filters.');
    } else if (c.view == 'bars' && barKey != null) {
      final moneyBar = kMoney.contains(barKey) || (R.grouped && c.met != 'count' && kMoney.contains(c.mf));
      results = BarRows(
        [for (final r in R.rows) [R.grouped ? '${r['group']}' : '${r[cols.first]}', (r[barKey] is num ? r[barKey] as num : (double.tryParse('${r[barKey]}') ?? 0))]],
        fmt: (v) => moneyBar ? pkr(v) : fmtNum(v),
      );
    } else {
      final heads = R.grouped ? [lbl(c.grp), c.met == 'count' ? 'Count' : '${c.met == 'sum' ? 'Total ' : 'Average '}${lbl(c.mf)}'] : cols.map(lbl).toList();
      results = AppTable(
        dense: true,
        minWidth: math.max(420, heads.length * 110).toDouble(),
        cols: [for (final h in heads) TCol(h)],
        rows: [
          for (final r in R.rows)
            TRow(R.grouped
                ? [Text('${r['group']}'), Text(c.met != 'count' && kMoney.contains(c.mf) ? pkr((r['value'] as num?) ?? 0) : '${r['value']}')]
                : [
                    for (final k in cols)
                      if (r[k] is List)
                        Wrap(spacing: 4, runSpacing: 2, children: [for (final t in (r[k] as List)) Pill('$t')])
                      else if (k == 'daysLeft' && r[k] is num && (r[k] as num) < 0)
                        St('expired ${-(r[k] as num)}d', kind: 'Waiting')
                      else
                        Text(_cell(k, r[k]))
                  ]),
        ],
      );
    }

    final out = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 8, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            H(app.rbName.isEmpty ? D.label : app.rbName, info: 'reports'),
            Transform.translate(offset: const Offset(0, -6), child: Hint('$note${D.tags || c.ds != 'batches' ? ' · demo data is a mix of live records and a generated sample' : ''}')),
          ]),
          Seg(items: const [['table', 'Table'], ['bars', 'Bars']], value: c.view, onChanged: (v) => _set(() => c.view = v)),
        ]),
        if (app.rbFun.isNotEmpty && R.rows.isNotEmpty) noteText('${app.rbFun}$top'),
        const VGap(8),
        results,
        const VGap(16),
        const Divider1(),
        const VGap(14),
        Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 240, child: Field(ctl('rbn', app.rbName), hint: 'Name this report')),
          Btn('Save', onTap: () {
            final n = val('rbn').isEmpty ? (app.rbName.isEmpty ? 'My report' : app.rbName) : val('rbn');
            app.saved.add(SavedReport(n, c.clone()));
            app.rbName = n;
            app.addAudit('Saved report: $n');
            app.touch();
            app.toast('Report saved');
          }),
          Btn('Export CSV', onTap: () async {
            final keys = R.grouped ? ['group', 'value'] : cols;
            final rows = [for (final r in R.rows) <String, Object?>{for (final k in keys) k: r[k] is List ? (r[k] as List).join('; ') : r[k]}];
            app.addAudit('Exported report: ${app.rbName.isEmpty ? D.label : app.rbName}');
            final msg = await saveTextFile('report.csv', rowsToCsv(keys, rows), 'text/csv');
            app.toast(msg);
          }),
        ]),
      ]),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      starts,
      Cols([ColW(builder, fixed: 320), ColW(out)], breakpoint: 900),
    ]);
  }

  Widget _filterRow(ReportCfg c, int i, List<FieldDef> nonTag) {
    final x = c.f[i];
    final t = ftype(c.ds, x.k);
    final ops = kOps[t] ?? kOps['text']!;
    if (!ops.any((o) => o[0] == x.op)) x.op = ops.first[0];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(width: 130, child: Drop(dense: true, value: x.k, items: nonTag.map((y) => y.k).toList(), labels: nonTag.map((y) => y.label).toList(), onChanged: (v) => _set(() {
              x.k = v;
              x.op = (kOps[ftype(c.ds, v)] ?? kOps['text']!).first[0];
            }))),
        SizedBox(width: 120, child: Drop(dense: true, value: x.op, items: ops.map((o) => o[0]).toList(), labels: ops.map((o) => o[1]).toList(), onChanged: (v) => _set(() => x.op = v))),
        SizedBox(width: 90, child: BField(key: ValueKey('rf-$i-${x.k}'), value: x.v, dense: true, hint: t == 'date' ? 'YYYY-MM-DD' : '', onChanged: (v) => _set(() => x.v = v))),
        GestureDetector(onTap: () => _set(() => c.f.removeAt(i)), child: Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close, size: 18, color: C.mute))),
      ]),
    );
  }
}
