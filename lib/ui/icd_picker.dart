// Searchable + drill-down ICD-10 picker. Returns an IcdCode (code + title).
import 'package:flutter/material.dart';

import '../data/icd10.dart';
import 'widgets.dart';

Future<IcdCode?> showIcdPicker(BuildContext context, {void Function(IcdCode)? onPick}) {
  return showDialog<IcdCode>(
    context: context,
    builder: (_) => _IcdPickerDialog(onPick: onPick),
  );
}

class _IcdPickerDialog extends StatefulWidget {
  /// When set, the picker stays open and calls this for every selection
  /// (multi-add mode). Otherwise it closes and returns the picked code.
  final void Function(IcdCode)? onPick;
  const _IcdPickerDialog({this.onPick});
  @override
  State<_IcdPickerDialog> createState() => _IcdPickerDialogState();
}

class _IcdPickerDialogState extends State<_IcdPickerDialog> {
  final TextEditingController _q = TextEditingController();
  final List<IcdCode> _path = []; // breadcrumb of nodes drilled into
  int _added = 0;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _select(IcdCode c) {
    final onPick = widget.onPick;
    if (onPick != null) {
      onPick(c);
      setState(() => _added++);
      return; // stay open for the next diagnosis
    }
    Navigator.of(context).pop(c);
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final searching = q.isNotEmpty;

    final List<IcdCode> items;
    if (searching) {
      items = kIcdAllCodes.where((c) => c.title.toLowerCase().contains(q) || c.code.toLowerCase().contains(q)).toList();
    } else if (_path.isEmpty) {
      items = [for (final ch in kIcdChapters) IcdCode('', ch.title, ch.codes)];
    } else {
      items = _path.last.children;
    }

    final crumbs = StringBuffer();
    for (final p in _path) {
      if (crumbs.isNotEmpty) crumbs.write(' › ');
      crumbs.write(p.code.isEmpty ? p.title : p.code);
    }

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.of(context).size.height * .9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('Diagnosis code (ICD-10)', style: ts(size: 16, w: w65))),
                GestureDetector(onTap: () => Navigator.of(context).pop(), child: Icon(Icons.close, color: C.mute)),
              ]),
              const VGap(10),
              Field(_q, hint: 'Search by name or code, e.g. pharyngitis or J02', onChanged: (_) => setState(() {})),
              const VGap(6),
              if (_path.isNotEmpty && !searching)
                Row(children: [
                  TextButton(onPressed: () => setState(() => _path.removeLast()), child: Text('← Back', style: ts(size: 13, color: C.acc, w: w6))),
                  Expanded(child: Text(crumbs.toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(size: 12.5, color: C.mute))),
                ]),
              if (searching) Text('${items.length} match(es)', style: ts(size: 12, color: C.faint)),
            ]),
          ),
          Divider(height: 1),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('No match', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (c, i) => _row(items[i]),
                  ),
          ),
          Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: Text(
                  widget.onPick != null
                      ? (_added > 0 ? '$_added added — keep picking, or press Done.' : 'Pick as many diagnoses as you need.')
                      : 'You can also type a free-text diagnosis instead of picking a code.',
                  style: ts(size: 12, color: C.faint),
                ),
              ),
              const HGap(8),
              if (widget.onPick != null)
                Btn('Done', sm: true, pri: true, onTap: () => Navigator.of(context).pop())
              else
                Btn('Use free text only', sm: true, onTap: () => Navigator.of(context).pop()),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _row(IcdCode c) {
    final isChapter = c.code.isEmpty;
    final hasChildren = c.children.isNotEmpty;
    return ListTile(
      dense: true,
      title: Text(isChapter ? c.title : '${c.code} · ${c.title}', style: ts(size: 14, w: isChapter ? w6 : FontWeight.w400)),
      subtitle: (!isChapter && hasChildren) ? Text('Open for the 4th digit, or Select to keep ${c.code}', style: ts(size: 11.5, color: C.faint)) : null,
      trailing: (!isChapter && hasChildren)
          ? TextButton(onPressed: () => _select(c), child: Text('Select', style: ts(size: 12.5, color: C.acc, w: w6)))
          : (hasChildren ? Icon(Icons.chevron_right, size: 18, color: C.faint) : Icon(Icons.add_circle_outline, size: 18, color: C.faint)),
      onTap: hasChildren ? () => setState(() => _path.add(c)) : () => _select(c),
    );
  }
}
