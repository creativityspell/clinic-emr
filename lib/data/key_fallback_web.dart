/// No file-system fallback on the web (secure storage / localStorage handles it).
Future<String?> readKeyFallback() async => null;

Future<void> writeKeyFallback(String v) async {}
