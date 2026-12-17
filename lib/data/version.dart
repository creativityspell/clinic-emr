// App versioning and changelog. Bump [kAppVersion] on every release and add an
// entry to [kChangelog] (newest first).
const String kAppVersion = '1.3';

class ChangeLogEntry {
  final String version;
  final String date;
  final List<String> notes;
  const ChangeLogEntry(this.version, this.date, this.notes);
}

const List<ChangeLogEntry> kChangelog = [
  ChangeLogEntry('1.3', '2026-12-17', [
    'The side menu highlight follows the page you open.',
    'Prescription print writes the instruction in Urdu, after the dose.',
  ]),
  ChangeLogEntry('1.2', '2026-12-16', [
    'Smoother screens: the open page is no longer rebuilt on every save.',
    'Teal primary buttons, softer cards, and a short fade when you change section.',
  ]),
  ChangeLogEntry('1.1', '2026-12-16', [
    'Wiping the clinic also replaces the cloud backup, so the old records are not synced back.',
    'MR numbers stay unique when records arrive from another device.',
    'ICD-10 picker opens a 4th digit for the common GP diagnoses.',
    'Each print (prescription, bill, letter, ward) keeps its own paper size and components.',
  ]),
  ChangeLogEntry('1.0', '2026-12-15', [
    'First stable release (v1.0) of Clinic EMR.',
    'Cross-device sync: shared key, per-record merge (uid + timestamp), auto-sync every 45 s.',
    'Web app (GitHub Pages) plus Windows and Android builds.',
    'Private and public builds: private embeds the cloud sync; public ships a demo account only.',
    'Dispenser (reception) account for private builds; doctor, demo and public-demo accounts.',
    'ICD-10 multi-add picker, recent-diagnosis quick add, investigations linked to Labs.',
    'Vitals auto entered-by with timestamp; medicine cost ledger; no medicine charges on bills.',
    'Urdu dose text with bundled Nastaliq font, print presets, 58 mm thermal, QR on prescriptions.',
    'Save-state icons, zoom (Ctrl +/−/0), dark mode, registration draft kept across lock.',
    'Cloudflare Worker for encrypted cloud backup (R2) — free tier.',
  ]),
];
