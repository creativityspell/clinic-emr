import 'dart:io';

/// Fallback key store for platforms where secure storage is unavailable.
Future<String?> readKeyFallback() async {
  try {
    final f = File('${Directory.current.path}${Platform.pathSeparator}clinic_data${Platform.pathSeparator}master.key');
    if (await f.exists()) return await f.readAsString();
  } catch (_) {}
  return null;
}

Future<void> writeKeyFallback(String v) async {
  try {
    final d = Directory('${Directory.current.path}${Platform.pathSeparator}clinic_data');
    await d.create(recursive: true);
    await File('${d.path}${Platform.pathSeparator}master.key').writeAsString(v);
  } catch (_) {}
}
