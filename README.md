# Clinic EMR

A single-doctor private-clinic electronic medical record for **Windows** and **Android**
(also targets the web). Built with Flutter. Runs fully offline; data is stored encrypted
on the device, with optional encrypted cloud backup.

## Features

- **Patients & visits** — registration with consent capture, queue, follow-up list, notes,
  vitals, investigation orders, procedure-based pricing.
- **ICD-10 diagnosis coding** — hierarchical picker (chapter → category → subcategory)
  with flexible depth, free-text fallback and **multiple diagnoses per visit**.
- **Prescriptions** — curated medicine directory with brand/generic/strength,
  dosage templates, Urdu dose and teaspoon/tablespoon text on prints.
- **Clinical safety** — allergy, duplicate-class, drug-interaction and daily-dose warnings.
- **Printing** — prescription, bill, receipt, discharge summary, medical/fitness
  certificate, referral letter, day report; A4 or 80 mm thermal. Per-print **component
  toggles**, **saved presets**, **QR code** on prescriptions, and cross-print mixing.
- **Messaging** — SMS/WhatsApp composer with component toggles and presets
  (WhatsApp-first with SMS fallback; automatic sending through a gateway).
- **Dispensary** — brand-level stock, batches, expiry, low-stock, purchasing.
- **Compliance** — consent (who/when), audit log, **FHIR-style export**.
- **Cloud backup** — AES-encrypted snapshot to a free Cloudflare Worker + R2 bucket.
- **Clinic profile** — PMDC/PHC/NTN, tariff, payment-QR screenshot attachment.
- **Dark mode**, lock on screen-off, 30-minute idle auto-lock, 4-digit PIN, user management.

## Security & privacy

- Patient data is encrypted at rest (AES-256-GCM). The key uses Windows DPAPI / Android
  Keystore, with a private-file fallback where the platform keystore is unavailable.
- Storage backend is SQLite (`clinic_state.db`), auto-migrated from older versions.
- Cloud backups are encrypted **before** upload; the cloud only ever sees ciphertext.
- Never commit the `clinic_data/` folder — it contains the encrypted database and key.

## Run locally

Requires Flutter (stable):

```bash
flutter pub get
flutter run -d windows     # or -d android / -d chrome
flutter test
```

Release builds:

```bash
flutter build windows --release   # build/windows/x64/runner/Release/
flutter build apk --release       # build/app/outputs/flutter-apk/app-release.apk
```

## Default login (public build)

User **`admin`**, password **`Clinic@123`**, PIN **`1234`**.
Change it after first login from **Doctor's desk → Staff and access**.

## Private build (embedded cloud sync + owner account)

Credentials are injected at build time so they never appear in the repository:

```bash
flutter build windows --release ^
  --dart-define=PRIVATE_BUILD=true ^
  --dart-define=CLOUD_URL=https://your-worker.workers.dev ^
  --dart-define=CLOUD_SECRET=your-secret ^
  --dart-define=PRIVATE_USER=drmujahidlatif ^
  --dart-define=PRIVATE_PASS=your-password
```

A build without those flags seeds the demo `admin` account and leaves cloud sync empty.
Any account created on a private build inherits the embedded sync settings, because the
cloud configuration is app-wide rather than per-account.

## Cloud backup setup

See [`cloud/README.md`](cloud/README.md) — a free Cloudflare Worker + R2 bucket.

## CI

`.github/workflows/build.yml` builds the Android APK and Windows zip on every push and
uploads them as run artifacts.

## License

MIT — see [LICENSE](LICENSE).
