import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<String> saveTextFile(String filename, String content, String mime) async {
  try {
    if (Platform.isAndroid || Platform.isIOS) {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}${Platform.pathSeparator}$filename');
      await f.writeAsString(content, flush: true);
      await Share.shareXFiles([XFile(f.path, mimeType: mime)], subject: filename);
      return 'Choose where to save $filename';
    }
    Directory? dir;
    try {
      dir = await getDownloadsDirectory();
    } catch (_) {}
    dir ??= await getApplicationDocumentsDirectory();
    final f = File('${dir.path}${Platform.pathSeparator}$filename');
    await f.writeAsString(content, flush: true);
    return 'Saved to ${f.path}';
  } catch (e) {
    return 'The file could not be saved: $e';
  }
}
