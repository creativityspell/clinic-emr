// Searchable medicine-directory picker (MIMS-like). Returns a MedEntry.
import 'package:flutter/material.dart';

import '../data/medicines.dart';
import 'widgets.dart';

Future<MedEntry?> showMedPicker(BuildContext context) {
  return showDialog<MedEntry>(
    context: context,
    builder: (_) => const _MedPickerDialog(),
  );
}

class _MedPickerDialog extends StatefulWidget {
  const _MedPickerDialog();
  @override
  State<_MedPickerDialog> createState() => _MedPickerDialogState();
}

class _MedPickerDialogState extends State<_MedPickerDialog> {
  final TextEditingController _q = TextEditingController();
  String? _cls; // selected therapeutic class (null = showing classes)

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final searching = q.isNotEmpty;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.of(context).size.height * .9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('Medicine directory', style: ts(size: 16, w: w65))),
                GestureDetector(onTap: () => Navigator.of(context).pop(), child: Icon(Icons.close, color: C.mute)),
              ]),
              const VGap(10),
              Field(_q, hint: 'Search generic, brand or class', onChanged: (_) => setState(() {})),
              const VGap(6),
              if (_cls != null && !searching)
                Row(children: [
                  TextButton(onPressed: () => setState(() => _cls = null), child: Text('← All classes', style: ts(size: 13, color: C.acc, w: w6))),
                  Expanded(child: Text(_cls!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(size: 12.5, color: C.mute))),
                ]),
              if (searching) Text('${_results().length} match(es)', style: ts(size: 12, color: C.faint)),
            ]),
          ),
          Divider(height: 1),
          Expanded(child: _body()),
          Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(child: Text('Not listed? Type the medicine name as free text instead.', style: ts(size: 12, color: C.faint))),
              const HGap(8),
              Btn('Free text', sm: true, onTap: () => Navigator.of(context).pop()),
            ]),
          ),
        ]),
      ),
    );
  }

  List<MedEntry> _results() {
    final q = _q.text.trim().toLowerCase();
    return kMedAllEntries.where((m) => m.g.toLowerCase().contains(q) || m.br.toLowerCase().contains(q) || m.cls.toLowerCase().contains(q) || m.form.toLowerCase().contains(q)).toList();
  }

  Widget _body() {
    final q = _q.text.trim().toLowerCase();
    final searching = q.isNotEmpty;
    if (searching) {
      final list = _results();
      if (list.isEmpty) return const Center(child: Text('No match', style: TextStyle(color: Colors.grey)));
      return ListView.builder(itemCount: list.length, itemBuilder: (c, i) => _medRow(list[i]));
    }
    if (_cls == null) {
      return ListView.builder(
        itemCount: kMedDirectory.length,
        itemBuilder: (c, i) => ListTile(
          dense: true,
          title: Text(kMedDirectory[i].title, style: ts(size: 14, w: w6)),
          subtitle: Text('${kMedDirectory[i].meds.length} medicine(s)', style: ts(size: 12, color: C.faint)),
          trailing: Icon(Icons.chevron_right, size: 18, color: C.faint),
          onTap: () => setState(() => _cls = kMedDirectory[i].title),
        ),
      );
    }
    final meds = kMedDirectory.firstWhere((c) => c.title == _cls, orElse: () => const MedClass('', [])).meds;
    return ListView.builder(itemCount: meds.length, itemBuilder: (c, i) => _medRow(meds[i]));
  }

  Widget _medRow(MedEntry m) {
    return ListTile(
      dense: true,
      title: Text('${m.g} ${m.st}', style: ts(size: 14)),
      subtitle: Text('${m.br} · ${m.form} · ~Rs ${m.mrp.toStringAsFixed(0)}', style: ts(size: 12, color: C.faint)),
      trailing: Icon(Icons.add_circle_outline, size: 18, color: C.acc),
      onTap: () => Navigator.of(context).pop(m),
    );
  }
}
