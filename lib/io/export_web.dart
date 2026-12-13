import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<String> saveTextFile(String filename, String content, String mime) async {
  final blob = web.Blob(<JSAny>[content.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  final a = web.document.createElement('a') as web.HTMLAnchorElement;
  a.href = url;
  a.download = filename;
  web.document.body!.append(a);
  a.click();
  a.remove();
  web.URL.revokeObjectURL(url);
  return 'Downloaded $filename';
}
