// Web stub: local file attachments are not available in the browser build.
import 'package:file_selector/file_selector.dart';

class AttachmentStore {
  AttachmentStore._();
  static final AttachmentStore i = AttachmentStore._();

  bool isImage(String name) {
    final n = name.toLowerCase();
    return n.endsWith('.png') || n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.gif') || n.endsWith('.webp') || n.endsWith('.bmp');
  }

  bool isPdf(String name) => name.toLowerCase().endsWith('.pdf');
  Future<XFile?> pick() async => null;
  Future<String> import(XFile file, int pid) async => '';
  Future<String> absPath(String rel) async => '';
  Future<void> delete(String rel) async {}
}
