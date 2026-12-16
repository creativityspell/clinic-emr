import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:qr/qr.dart';

import '../data/app_state.dart';
import '../ui/widgets.dart';
import 'paper.dart';
import 'pdf_render.dart';

Future<void> printDoc(PaperDoc d) async {
  try {
    await Printing.layoutPdf(name: d.title, onLayout: (format) => renderPdf(d));
  } catch (e) {
    app.toast('Could not open the print dialog: $e');
  }
}

Future<void> sharePdf(PaperDoc d) async {
  try {
    final bytes = await renderPdf(d);
    await Printing.sharePdf(bytes: bytes, filename: '${d.title.replaceAll(' ', '_')}.pdf');
  } catch (e) {
    app.toast('Could not create the PDF: $e');
  }
}

/// On-screen preview of the same blocks that go to the printer.
class PaperView extends StatelessWidget {
  final PaperDoc doc;
  const PaperView(this.doc, {super.key});

  Widget _b(PB b) {
    final fs = doc.thermal ? 12.0 : 13.0;
    if (b is PLine) {
      return Padding(
        padding: EdgeInsets.only(top: b.top),
        child: SizedBox(
          width: double.infinity,
          child: Text.rich(
            TextSpan(children: [
              for (final s in b.spans)
                TextSpan(
                  text: s.t,
                  style: TextStyle(
                    fontWeight: s.b ? FontWeight.w700 : FontWeight.w400,
                    fontStyle: s.i ? FontStyle.italic : FontStyle.normal,
                    fontFamily: s.ur ? 'NotoNastaliqUrdu' : null,
                    fontSize: s.ur ? fs * 1.15 : null,
                  ),
                ),
            ]),
            textAlign: b.center ? TextAlign.center : (b.right ? TextAlign.right : TextAlign.left),
            style: ts(size: fs, color: Colors.black, height: 1.35),
          ),
        ),
      );
    }
    if (b is PHr) return const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider(height: 1, thickness: 1, color: Color(0xFF999999)));
    if (b is PSec) return Padding(padding: const EdgeInsets.only(top: 2), child: Text(b.text.toUpperCase(), style: ts(size: 10.5, w: w6, color: const Color(0xFF555555))));
    if (b is PGap) return SizedBox(height: b.h);
    if (b is PQr) {
      final qr = QrImage(QrCode.fromData(data: b.data, errorCorrectLevel: QrErrorCorrectLevel.L));
      return Center(child: CustomPaint(size: Size.square(b.size), painter: _QrPainter(qr)));
    }
    if (b is PTable) {
      Widget cell(String t, int i, bool head) => Expanded(
            flex: (b.flex[i] * 10).round(),
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2), child: Text(t, textAlign: b.rightCols.contains(i) ? TextAlign.right : TextAlign.left, style: ts(size: head ? 11 : 12.5, w: head ? w6 : FontWeight.w400, color: Colors.black))),
          );
      return Column(children: [
        Container(decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black))), child: Row(children: [for (var i = 0; i < b.head.length; i++) cell(b.head[i], i, true)])),
        for (final r in b.rows)
          Container(decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFCCCCCC)))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (var i = 0; i < r.length; i++) cell(r[i], i, false)])),
      ]);
    }
    return const SizedBox();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: doc.paper == '58' ? 214 : (doc.thermal ? 300 : 620),
          padding: EdgeInsets.all(doc.paper == '58' ? 10 : (doc.thermal ? 14 : 30)),
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: C.line), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final b in doc.blocks) _b(b)]),
        ),
      );
}

/// Preview dialog with a paper-size switch and Print / Save PDF buttons.
/// [loc] selects that place's saved paper size and components.
Future<void> showPaper(BuildContext context, PaperDoc Function(bool thermal) make, {String loc = 'rx'}) {
  return showDialog<void>(
    context: context,
    builder: (c) => _PaperDialog(make: make, loc: loc),
  );
}

/// Builds a document with one location's component defaults.
PaperDoc withPrintLoc(String loc, PaperDoc Function() make) {
  app.beginPrint(loc);
  try {
    return make();
  } finally {
    app.endPrint();
  }
}

class _PaperDialog extends StatefulWidget {
  final PaperDoc Function(bool thermal) make;
  final String loc;
  const _PaperDialog({required this.make, required this.loc});
  @override
  State<_PaperDialog> createState() => _PaperDialogState();
}

class _PaperDialogState extends State<_PaperDialog> {
  static const List<List<String>> _comps = [
    ['clinic', 'Clinic name'],
    ['doctor', "Doctor's name"],
    ['pmdc', 'PMDC'],
    ['phc', 'PHC'],
    ['ntn', 'NTN'],
    ['address', 'Address'],
    ['patient', 'Patient'],
    ['mr', 'MR no.'],
    ['age', 'Age'],
    ['sex', 'Gender'],
    ['allergies', 'Allergies'],
    ['vitals', 'Vitals'],
    ['dx', 'Diagnosis'],
    ['signature', 'Signature'],
    ['qr', 'QR code'],
    ['letterRx', 'Rx on letter'],
    ['letterDx', 'Dx on letter'],
  ];
  bool thermal = false;
  String _fmt = 'a4';
  String _preset = '';
  @override
  void initState() {
    super.initState();
    app.applyPrintLocation(widget.loc);
    final paper = app.paperFor(widget.loc);
    _fmt = paper == '58' ? '58' : (paper == 'a4' ? 'a4' : '80');
    thermal = _fmt != 'a4';
  }

  Future<void> _savePreset() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Save print preset', style: ts(size: 16, w: w65)),
              const VGap(12),
              Field(c, hint: 'Preset name, e.g. Certificate with diagnosis'),
              const VGap(14),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Btn('Cancel', sm: true, onTap: () => Navigator.of(ctx).pop()),
                const HGap(8),
                Btn('Save', sm: true, pri: true, onTap: () => Navigator.of(ctx).pop(c.text.trim())),
              ]),
            ]),
          ),
        ),
      ),
    );
    if (name != null && name.isNotEmpty) {
      app.savePrintPreset(name);
      app.rememberPrintLocation(widget.loc);
      setState(() => _preset = name);
      app.toast('Preset "$name" saved');
    }
    c.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = withPrintLoc(widget.loc, () => widget.make(thermal));
    d.paper = _fmt;
    return Dialog(
      backgroundColor: const Color(0xFFF4F4F3),
      insetPadding: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 720, maxHeight: MediaQuery.of(context).size.height * .94),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(children: [
              Expanded(child: Text(d.title, style: ts(size: 16, w: w65))),
              Seg(items: const [['a4', 'A4'], ['80', '80mm'], ['58', '58mm']], value: _fmt, onChanged: (v) => setState(() {
                    _fmt = v;
                    thermal = v != 'a4';
                    final stored = v == 'a4' ? 'a4' : (v == '58' ? '58' : 'thermal');
                    app.pdef[widget.loc] = stored;
                    if (widget.loc == 'rx') app.fmt = stored;
                    app.quiet();
                  })),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Text('Components', style: ts(size: 12, w: w6, color: C.mute)), const HGap(6), const InfoIcon('pfmt')]),
              const VGap(5),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final c in _comps)
                  TagChip(c[1], on: app.printComp[c[0]] != false, onTap: () => setState(() {
                    app.printComp[c[0]] = !(app.printComp[c[0]] ?? true);
                    app.rememberPrintLocation(widget.loc);
                    _preset = '';
                    app.quiet();
                  })),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('Presets', style: ts(size: 12, w: w6, color: C.mute)),
              if (app.printPresets.isNotEmpty)
                SizedBox(
                  width: 170,
                  child: Drop(dense: true, value: _preset, items: ['', ...app.printPresets.keys], labels: ['Current', ...app.printPresets.keys],                   onChanged: (v) => setState(() {
                    _preset = v;
                    if (v.isEmpty) {
                      app.resetPrintComp();
                    } else {
                      app.applyPrintPreset(v);
                    }
                    app.rememberPrintLocation(widget.loc);
                  })),
                ),
              Btn('Save', sm: true, onTap: _savePreset),
              Btn('Reset', sm: true, onTap: () => setState(() {
                    app.resetPrintComp();
                    app.rememberPrintLocation(widget.loc);
                    _preset = '';
                  })),
            ]),
          ),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: PaperView(d))),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.end, children: [
              Btn('Close', onTap: () => Navigator.of(context).pop()),
              Btn('Save as PDF', onTap: () => sharePdf(d)),
              Btn('Print', pri: true, onTap: () => printDoc(d)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final QrImage qr;
  _QrPainter(this.qr);
  @override
  void paint(Canvas canvas, Size size) {
    final n = qr.moduleCount;
    final module = size.shortestSide / n;
    final paint = Paint()..color = Colors.black;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (qr.isDark(r, c)) canvas.drawRect(Rect.fromLTWH(c * module, r * module, module, module), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter old) => old.qr != qr;
}
