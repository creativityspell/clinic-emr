// Build-time configuration.
//
// The cloud URL/secret and the private account are injected at build time with
// --dart-define, so they are embedded in the binary but never committed to the
// public repository.
//
//   flutter build windows --release \
//     --dart-define=PRIVATE_BUILD=true \
//     --dart-define=CLOUD_URL=https://clinic-sync.example.workers.dev \
//     --dart-define=CLOUD_SECRET=...
//
// A public build (no flags) seeds a demo admin account and leaves cloud sync
// empty. Every account created on a private build inherits the embedded sync
// settings automatically (they are app-wide, not per-account).
const bool kPrivateBuild = bool.fromEnvironment('PRIVATE_BUILD');
const String kCloudUrl = String.fromEnvironment('CLOUD_URL');
const String kCloudSecret = String.fromEnvironment('CLOUD_SECRET');
const String kPrivateUser = String.fromEnvironment('PRIVATE_USER', defaultValue: 'drmujahidlatif');
const String kPrivatePass = String.fromEnvironment('PRIVATE_PASS', defaultValue: 'Health@123');
const String kPrivateName = String.fromEnvironment('PRIVATE_NAME', defaultValue: 'Dr. Mujahid Latif');
