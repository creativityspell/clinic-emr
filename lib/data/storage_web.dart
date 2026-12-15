import 'crypto.dart';
import 'storage_service.dart';

/// On the web, use SharedPreferences (localStorage) with the same encrypted blob.
StorageService makeStorage(CryptoService crypto) => JsonStorageService(crypto);
