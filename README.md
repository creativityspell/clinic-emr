# Clinic EMR (Flutter)

A single-doctor GP clinic record for Punjab, Pakistan: today's queue, appointments, patients and registration, visit notes, prescriptions, billing, dispensary with batch tracking, maternity and LHV workspace, ward chart, surgery list, reports, day close, printing (80 mm receipt and A4/PDF), backup and export.

One Flutter code base builds for **Android, Windows, iPad (iOS) and the web**.

## Getting the apps (no Flutter install needed)

1. Create a new private repository on GitHub and upload everything in this folder.
2. Open the **Actions** tab. The workflow "Build apps" runs on every push (or press **Run workflow**).
3. When it finishes, open the run and download the files under **Artifacts**:
   - `clinic-emr-android-apk`: install `app-release.apk` on a tablet or phone (allow installs from unknown sources).
   - `clinic-emr-windows`: unzip and run `gp_clinic_emr.exe`.
   - `clinic-emr-web`: upload the folder to any web host (Firebase Hosting, Netlify, GitHub Pages).
   - `clinic-emr-ios-unsigned`: an unsigned iPad build. Putting it on an iPad needs a Mac with Xcode and an Apple Developer account (or a service such as Codemagic) to sign it.

The workflow pins Flutter **3.27.4** and the package versions in `pubspec.yaml` so builds stay repeatable.

## Building yourself

```
flutter create . --platforms=android,windows,web,ios --project-name gp_clinic_emr
rm -rf test
flutter pub get
flutter run            # or: flutter build apk --release / windows / web / ios
```

## Where the data lives

Everything is saved on the device itself (browser storage on the web) and works offline.
**Cloud sync is not connected yet.** Until it is, use *Doctor's desk > Data and backup*:
- **Back up now** keeps the last three snapshots on the device.
- **Export all data** saves a JSON file you can keep somewhere else.
- **Restore** takes that text back.

Clearing the browser's site data (web) or uninstalling the app erases the on-device data, so export regularly.

## Known limits of this first version

- It was written without a Flutter compiler available, so the first build may show a few errors to fix. Send the build log and they can be fixed quickly.
- File attachments in a patient's profile keep a list of file names only (no camera or picker yet).
- Printed PDFs use a standard Latin font, so Urdu script will not print correctly yet. On-screen text is fine.
- Staff accounts are a list; sign-in with PINs is not built. The role switcher at the top sets what a person can open.
- "Remind" for follow-ups shows a prompt only; WhatsApp or SMS sending is not wired.
- The 30-day charts on the overview and the generated rows in reports are illustrative sample data, labelled as such. *Start a fresh clinic* removes the demo patients.
