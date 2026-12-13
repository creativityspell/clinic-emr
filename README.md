# Clinic EMR

A single-doctor private-clinic electronic medical record for **Windows** and **Android**
(also targets the web). Built with Flutter. Runs fully offline; data is stored encrypted
on the device.

## Features

- **Patients & visits** — registration with consent capture, queue, follow-up list, notes,
  vitals, investigation orders, procedure-based pricing.
- **ICD-10 diagnosis coding** — hierarchical picker (chapter → category → subcategory)
  with flexible depth, free-text fallback and **multiple diagnoses per visit**.
- **Prescriptions** — curated medicine directory (MIMS-style) with brand/generic/strength,
  dosage templates, Urdu dose and teaspoon/tablespoon text on prints.
- **Clinical safety** — allergy, duplicate-class, drug-interaction and daily-dose warnings.
- **Printing** — prescription, bill, receipt, discharge summary, medical/fitness
  certificate, referral letter, day report; A4 or 80 mm thermal. Per-print **component
  toggles**, **saved presets**, **QR code** on prescriptions, and cross-print mixing
  (e.g. Rx + diagnosis on a certificate).
- **Dispensary** — brand-level stock, batches, expiry, low-stock, purchasing.
- **Compliance** — consent (who/when), audit log, **FHIR-style export**
  (Patient + ICD-10 Condition resources).
- **Reminders** — WhatsApp / SMS click-to-chat for follow-ups.
- **Clinic profile** — PMDC/PHC/NTN, tariff, payment-QR screenshot attachment.
- **Dark mode**, lock-on-screen-off, 30-minute idle auto-lock, 4-digit PIN, user management.

## Security & privacy

- Patient data is encrypted at rest (AES-256-GCM). The key uses Windows DPAPI / Android
  Keystore, with a private-file fallback where the platform keystore is unavailable.
- Storage backend is SQLite (`clinic_state.db`), auto-migrated from older versions.
- Never commit the `clinic_data/` folder — it contains the encrypted database and key.

## Run locally

Requires Flutter (stable). Then:

```bash
flutter pub get
flutter run -d windows     # or -d android / -d chrome
flutter test
```

Build release binaries:

```bash
flutter build windows --release   # build/windows/x64/runner/Release/
flutter build apk --release       # build/app/outputs/flutter-apk/app-release.apk
```

## CI

`.github/workflows/build.yml` builds the Android APK and Windows zip on every push and
uploads them as artifacts (also downloadable from the workflow run).

## Default login

Seeded on first launch: user `drmujahidlatif`, password `Health@123`, PIN `1234`.
Change these from **Doctor's desk → Staff and access**.

## License

MIT — see [LICENSE](LICENSE).
