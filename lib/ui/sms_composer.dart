import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../data/sms_content.dart';
import '../io/sms.dart';
import 'widgets.dart';

Future<void> showSmsComposer(BuildContext context, Patient p) => showDialog(context: context, builder: (_) => _SmsComposer(p));

class _SmsComposer extends StatefulWidget {
  final Patient p;
  const _SmsComposer(this.p);
  @override
  State<_SmsComposer> createState() => _SmsComposerState();
}

class _SmsComposerState extends State<_SmsComposer> {
  static const List<List<String>> _comps = [
    ['greeting', 'Greeting'],
    ['clinic', 'Clinic name'],
    ['doctor', 'Doctor'],
    ['pmdc', 'PMDC'],
    ['phc', 'PHC'],
    ['patient', 'Patient'],
    ['dx', 'Diagnosis'],
    ['rx', 'Prescription'],
    ['dose', 'Dose instructions'],
    ['follow', 'Follow-up'],
    ['fee', 'Fee'],
    ['contact', 'Phone'],
  ];
  String _preset = '';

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
              Text('Save message preset', style: ts(size: 16, w: w65)),
              const VGap(12),
              Field(c, hint: 'Preset name, e.g. Full prescription'),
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
      app.saveSmsPreset(name);
      setState(() => _preset = name);
      app.toast('Preset "$name" saved');
    }
    c.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = buildSmsText(widget.p);
    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: MediaQuery.of(context).size.height * 0.92),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Message · ${widget.p.displayName}', style: ts(size: 16, w: w65))),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).pop()),
            ]),
            const VGap(4),
            Text('Components', style: ts(size: 12, w: w6, color: C.mute)),
            const VGap(6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final c in _comps)
                TagChip(c[1], on: app.smsComp[c[0]] == true, onTap: () => setState(() {
                  app.smsComp[c[0]] = !(app.smsComp[c[0]] ?? false);
                  _preset = '';
                  app.quiet();
                })),
            ]),
            const VGap(10),
            Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('Presets', style: ts(size: 12, w: w6, color: C.mute)),
              if (app.smsPresets.isNotEmpty)
                SizedBox(
                  width: 160,
                  child: Drop(dense: true, value: _preset, items: ['', ...app.smsPresets.keys], labels: ['Current', ...app.smsPresets.keys], onChanged: (v) => setState(() {
                    _preset = v;
                    if (v.isEmpty) {
                      app.resetSmsComp();
                    } else {
                      app.applySmsPreset(v);
                    }
                  })),
                ),
              Btn('Save', sm: true, onTap: _savePreset),
              Btn('Reset', sm: true, onTap: () => setState(() {
                app.resetSmsComp();
                _preset = '';
              })),
            ]),
            const VGap(12),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 280),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.line)),
              child: SingleChildScrollView(child: SelectableText(text, style: ts(size: 13, height: 1.5))),
            ),
            const VGap(14),
            Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.end, children: [
              Btn('Close', onTap: () => Navigator.of(context).pop()),
              Btn('Copy', onTap: () {
                Clipboard.setData(ClipboardData(text: text));
                app.toast('Copied');
              }),
              Btn('WhatsApp / SMS', onTap: () => openWhatsAppThenSms(widget.p, text)),
              Btn('Send via gateway', pri: true, onTap: () async {
                final r = await sendViaGateway(widget.p.phone, text);
                app.toast(r == 'sent' ? 'Sent' : r);
              }),
            ]),
          ]),
        ),
      ),
    );
  }
}
