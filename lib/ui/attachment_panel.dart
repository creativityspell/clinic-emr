// Reusable attachments UI: a picker button plus a grid of stored files with
// image preview, full-screen viewer and delete. Used in patient profile and visit.
import 'dart:io';

import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/attachments.dart';
import '../data/models.dart';
import 'widgets.dart';

class AttachmentPanel extends StatefulWidget {
  final Patient patient;
  const AttachmentPanel({super.key, required this.patient});
  @override
  State<AttachmentPanel> createState() => _AttachmentPanelState();
}

class _AttachmentPanelState extends State<AttachmentPanel> {
  bool _busy = false;
  String? _viewing;

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final f = await AttachmentStore.i.pick();
      if (f == null) return;
      final rel = await AttachmentStore.i.import(f, widget.patient.id);
      final type = AttachmentStore.i.isImage(f.name)
          ? 'Image'
          : AttachmentStore.i.isPdf(f.name)
              ? 'Report'
              : 'Other';
      app.fileAdd(widget.patient, f.name, type, rel);
      app.toast('Attached: ${f.name}');
    } catch (_) {
      app.toast('Could not attach that file.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(FileRec f) async {
    if (f.p.isEmpty) return;
    final abs = await AttachmentStore.i.absPath(f.p);
    if (!mounted) return;
    if (AttachmentStore.i.isImage(f.n)) {
      setState(() => _viewing = abs);
    } else {
      await showDialog<void>(
        context: context,
        builder: (c) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Icon(Icons.description_outlined, color: C.mute), const HGap(8), Expanded(child: Text(f.n, style: ts(w: w6)))]),
                const VGap(10),
                Text('${f.t} · ${f.d}', style: ts(size: 13, color: C.mute)),
                const VGap(8),
                Text('This file type is stored on the device. Preview for PDFs and documents is added in a later update.', style: ts(size: 12.5, color: C.faint)),
                const VGap(14),
                Align(alignment: Alignment.centerRight, child: Btn('Close', sm: true, onTap: () => Navigator.of(c).pop())),
              ]),
            ),
          ),
        ),
      );
    }
  }

  Future<void> _remove(int i) async {
    final ok = await confirmBox(context, 'Remove file?', 'This deletes the file from this device. Back it up elsewhere first if you may need it.', yes: 'Remove');
    if (!ok) return;
    app.fileRemove(widget.patient, i);
  }

  Widget _thumb(FileRec f) {
    if (f.p.isEmpty || !AttachmentStore.i.isImage(f.n)) {
      return Container(
        height: 92,
        width: double.infinity,
        color: C.soft,
        child: Center(child: Icon(Icons.description_outlined, size: 34, color: C.mute)),
      );
    }
    return FutureBuilder<String>(
      future: AttachmentStore.i.absPath(f.p),
      builder: (c, s) {
        if (!s.hasData) return Container(height: 92, width: double.infinity, color: C.soft, child: const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))));
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
          child: Image.file(File(s.data!), height: 92, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(height: 92, width: double.infinity, color: C.soft, child: Center(child: Icon(Icons.broken_image_outlined, color: C.mute)))),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final files = widget.patient.files;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 10, runSpacing: 8, children: [
        Btn('Add image / file', pri: true, onTap: _busy ? null : _pick),
      ]),
      const VGap(6),
      const Hint('Files are kept in the app\u2019s private storage on this device and included in encrypted backups.'),
      const VGap(8),
      if (files.isEmpty)
        const Hint('No files yet.')
      else
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < files.length; i++)
            Container(
              width: 160,
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
              clipBehavior: Clip.antiAlias,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                InkWell(onTap: () => _open(files[i]), child: _thumb(files[i])),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(files[i].n, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(size: 12.5, w: w6)),
                    const VGap(2),
                    Text('${files[i].t} · ${files[i].d}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(size: 11, color: C.faint)),
                    const VGap(6),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      InkWell(onTap: () => _open(files[i]), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), child: Text('View', style: ts(size: 12, w: w6, color: C.acc)))),
                      InkWell(onTap: () => _remove(i), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), child: Text('Remove', style: ts(size: 12, color: C.red)))),
                    ]),
                  ]),
                ),
              ]),
            ),
        ]),
      if (_viewing != null)
        Dialog(
          insetPadding: const EdgeInsets.all(12),
          backgroundColor: Colors.black,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960, maxHeight: 720),
            child: Stack(children: [
              Positioned.fill(child: InteractiveViewer(child: Image.file(File(_viewing!), fit: BoxFit.contain))),
              Positioned(top: 8, right: 8, child: GestureDetector(onTap: () => setState(() => _viewing = null), child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: Icon(Icons.close, color: Colors.white, size: 22)))),
            ]),
          ),
        ),
    ]);
  }
}
