import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr/qr.dart';

import 'paper.dart';

pw.TextAlign _al(PLine l) => l.center ? pw.TextAlign.center : (l.right ? pw.TextAlign.right : pw.TextAlign.left);

pw.Widget _block(PB b, bool thermal, pw.Font? urdu) {
  final fs = thermal ? 8.5 : 10.5;
  if (b is PLine) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: b.top),
      child: pw.SizedBox(
        width: double.infinity,
        child: pw.RichText(
          textAlign: _al(b),
          text: pw.TextSpan(
            style: pw.TextStyle(fontSize: fs),
            children: [
              for (final s in b.spans)
                pw.TextSpan(
                  text: s.t,
                  style: pw.TextStyle(
                    fontSize: fs,
                    font: s.ur ? urdu : null,
                    fontWeight: s.b ? pw.FontWeight.bold : pw.FontWeight.normal,
                    fontStyle: s.i ? pw.FontStyle.italic : pw.FontStyle.normal,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  if (b is PHr) {
    return pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 5), child: pw.Divider(thickness: 0.6, height: 1, color: PdfColors.grey700));
  }
  if (b is PSec) {
    return pw.Padding(padding: const pw.EdgeInsets.only(top: 2), child: pw.Text(b.text.toUpperCase(), style: pw.TextStyle(fontSize: fs - 1, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)));
  }
  if (b is PGap) return pw.SizedBox(height: b.h);
  if (b is PQr) {
    final qr = QrImage(QrCode.fromData(data: b.data, errorCorrectLevel: QrErrorCorrectLevel.L));
    final n = qr.moduleCount;
    final module = b.size / n;
    return pw.Center(
      child: pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10),
        child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
          for (var r = 0; r < n; r++)
            pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [
              for (var c = 0; c < n; c++)
                pw.Container(width: module, height: module, color: qr.isDark(r, c) ? PdfColors.black : PdfColors.white),
            ]),
        ]),
      ),
    );
  }
  if (b is PTable) {
    pw.Widget cell(String t, int i, bool head) => pw.Expanded(
          flex: (b.flex[i] * 10).round(),
          child: pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: pw.Text(t, textAlign: b.rightCols.contains(i) ? pw.TextAlign.right : pw.TextAlign.left, style: pw.TextStyle(fontSize: head ? fs - 1 : fs, fontWeight: head ? pw.FontWeight.bold : pw.FontWeight.normal)),
          ),
        );
    return pw.Column(children: [
      pw.Container(decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.8))), child: pw.Row(children: [for (var i = 0; i < b.head.length; i++) cell(b.head[i], i, true)])),
      for (final r in b.rows)
        pw.Container(
          decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.3, color: PdfColors.grey500))),
          child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [for (var i = 0; i < r.length; i++) cell(r[i], i, false)]),
        ),
    ]);
  }
  return pw.SizedBox();
}

Future<Uint8List> renderPdf(PaperDoc d) async {
  pw.Font? urdu;
  try {
    final data = await rootBundle.load('assets/fonts/NotoNastaliqUrdu.ttf');
    urdu = pw.Font.ttf(data);
  } catch (_) {}
  final doc = pw.Document(title: d.title);
  if (d.thermal) {
    final roll = d.paper == '58' ? PdfPageFormat.roll57 : PdfPageFormat.roll80;
    final fmt = roll.copyWith(marginLeft: 6, marginRight: 6, marginTop: 8, marginBottom: 8);
    doc.addPage(pw.Page(pageFormat: fmt, build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [for (final b in d.blocks) _block(b, true, urdu)])));
  } else {
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (ctx) => [for (final b in d.blocks) _block(b, false, urdu)],
    ));
  }
  return doc.save();
}
