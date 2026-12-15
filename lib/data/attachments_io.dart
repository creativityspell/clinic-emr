// Copies picked files (images, PDFs, reports) into the app's private
// attachments folder and resolves/deletes them. Paths are stored relative to the
// attachments root so records remain portable across devices and backups.
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';

class AttachmentStore {
  AttachmentStore._();
  static final AttachmentStore i = AttachmentStore._();

  static const List<String> _imageExt = ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'];
  static const List<String> _pdfExt = ['pdf'];
  static const List<String> _allExt = ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp', 'pdf', 'heic', 'tif', 'tiff', 'txt'];

  Future<Directory> _root() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}attachments');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> _patientDir(int pid) async {
    final root = await _root();
    final d = Directory('${root.path}${Platform.pathSeparator}p$pid');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  bool isImage(String name) => _imageExt.contains(_ext(name));
  bool isPdf(String name) => _pdfExt.contains(_ext(name));

  String _ext(String name) {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }

  String _safeName(String n) => n.replaceAll(RegExp(r'[^\w.\- ]'), '_');

  /// Opens the native picker and returns the chosen file (null if cancelled).
  Future<XFile?> pick() async {
    const group = XTypeGroup(
      label: 'Images and documents',
      extensions: _allExt,
    );
    return openFile(acceptedTypeGroups: [group]);
  }

  /// Copies the picked file into the patient's folder; returns the relative path.
  Future<String> import(XFile file, int pid) async {
    final dir = await _patientDir(pid);
    final name = _safeName(file.name);
    final ts = DateTime.now().millisecondsSinceEpoch;
    final dest = '${dir.path}${Platform.pathSeparator}$ts-$name';
    await File(file.path).copy(dest);
    return 'p$pid${Platform.pathSeparator}$ts-$name';
  }

  /// Absolute path of a stored attachment, for Image.file / sharing.
  Future<String> absPath(String rel) async {
    final root = await _root();
    return '${root.path}${Platform.pathSeparator}${rel.replaceAll('/', Platform.pathSeparator)}';
  }

  Future<void> delete(String rel) async {
    try {
      final f = File(await absPath(rel));
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
