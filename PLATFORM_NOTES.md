# Cross-platform notes (Windows ↔ Android)

This app is written to build on **Windows and Android** (and web/iPad later) from one codebase.
Below is what is platform-neutral today and what will need attention when we move from the
Windows build to the Android build.

## Works unchanged on both

| Concern | Windows backing | Android backing |
|---|---|---|
| Encrypted DB | `flutter_secure_storage` → DPAPI (CryptProtectData) | `flutter_secure_storage` → Keystore / EncryptedSharedPreferences |
| Master key storage | DPAPI, per-user | Android Keystore, app-private |
| Password/PIN hashing | pure Dart `crypto` (SHA-256 + salt) | identical |
| AES-GCM encryption | pure Dart `cryptography` | identical |
| Attachments folder | `path_provider` app-support dir | `path_provider` app documents dir (app-private) |
| Local JSON persistence | `shared_preferences` | identical |
| File/image picking | `file_picker` → `file_selector_windows` | `file_picker` → Storage Access Framework |
| App lifecycle lock | `didChangeAppLifecycleState` inactive/paused | identical (screen-off → paused) |
| Idle lock | 30-min timer reset on pointer events | identical |

## Needs a platform-specific path later (Android)

1. **Thermal / 80 mm printing.** The `printing` package routes A4/PDF through the system print
   dialog on both platforms, but it does **not** drive a raw ESC/POS thermal printer over
   Bluetooth/USB/WiFi on Android. To print receipts on Android we will add a thermal printer
   plugin (e.g. `esc_pos_utils` + a BT/USB print plugin, or `flutter_pos_printer_platform`).
   Windows can keep using the system dialog / saved PDF.
   *Decision deferred:* confirm the exact thermal printer model first.

2. **Cloud sync (R2/B2).** There is no single official Flutter S3 client that covers desktop +
   mobile cleanly. Recommended approach: a tiny serverless function (Cloudflare Worker) that
   issues presigned PUT/GET URLs, and the app does plain HTTPS upload/download — works
   identically on Windows and Android. Avoid mobile-only S3 packages.

3. **Android manifest & permissions** (not present yet — we have not run `flutter create` for
   Android). When we add the Android platform:
   - `INTERNET` permission (cloud sync).
   - `CAMERA` only if we add camera capture for photos (optional).
   - `READ_MEDIA_IMAGES` / `READ_EXTERNAL_STORAGE` only if we read from shared storage;
     the SAF file picker needs no storage permission on Android 13+.
   - `minSdkVersion` ≥ 23 (flutter_secure_storage requirement).
   - Landscape preference: `screenOrientation="sensorLandscape"` or `landscape` on the main
     activity (the doctor uses a tablet in landscape).

4. **Attachments on Android are app-private**, so users can't browse them in a file manager.
   To share an attachment we copy it to cache and hand it to `share_plus` (already a dependency).

5. **Backup/export on Android** should use `share_plus` (save-to-Files / Share) rather than
   trying to write to a public folder.

6. **keytool / signing** for release APK: a keystore must be generated; Windows uses no signing
   for the standalone exe.

## Key security invariant (same on both)

The encryption master key never leaves the device keystore/DPAPI. Cloud uploads contain only
**client-side-encrypted ciphertext**, so the storage provider cannot read patient data.
If the device key is lost (uninstall + no exported backup), encrypted backups cannot be
recovered — the plan must include a safe, offline key/backup strategy (e.g. an encrypted
recovery phrase printed once at setup).
