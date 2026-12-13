# Build & run guide

One Flutter codebase → Android APK + Windows desktop (and web/iPad later).

## Machine setup (this machine)

- **Flutter** 3.50.0 at `C:\Users\smile\flutter` (Dart 3.14.0).
- **JDK 17** (Corretto 17.0.21) at `C:\Users\smile\.jdks\jdk-17`. Flutter is already pointed at it:
  `flutter config --jdk-dir C:\Users\smile\.jdks\jdk-17`
- **Android SDK** at `C:\Users\smile\AppData\Local\Android\Sdk` (platforms 35/36, build-tools 36.0.0).
- **Visual Studio 2022 Build Tools** at `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools`
  — for the **Windows** desktop build you must also install the **"C++ ATL for latest v143 build tools"**
  individual component (open *Visual Studio Installer → Modify → Individual components*). Without it,
  `flutter_secure_storage_windows` fails with `C1083: Cannot open include file: 'atlstr.h'`.
  *Note: every version of `flutter_secure_storage_windows` (including 4.2.x) still compiles a C++ plugin
  that includes `atlstr.h`, so this component cannot be avoided while `flutter_secure_storage` is a
  dependency. It is only needed for Windows builds — the Android build is unaffected.*

## Android (primary target)

```powershell
cd gp_clinic_emr
flutter pub get
flutter build apk --release          # → build\app\outputs\flutter-apk\app-release.apk  (~53 MB)
flutter build apk --debug            # larger, for hot-reload
```

App identity: application id `com.gpclinic.emr`, `minSdk 23`, landscape-preference.

Install to WSA / a device / emulator:

```powershell
$adb = "C:\Users\smile\AppData\Local\Android\Sdk\platform-tools\adb.exe"
$adb devices                                  # expect e.g. 127.0.0.1:58526 (WSA)
$adb install -r app-release.apk
$adb shell am start -n com.gpclinic.emr/.MainActivity
```

A release build skips Android Lint (`lint { checkReleaseBuilds = false }` in
`android/app/build.gradle.kts`) because the bundled AGP lint crashes under this JDK
(`List.removeLast()` missing). That setting is intentional and safe.

## Windows desktop

```powershell
flutter build windows --release   # → build\windows\x64\runner\Release\gp_clinic_emr.exe
```

Requires the ATL component (see above). The window opens maximized.

## Tests

```powershell
flutter test    # 6 unit tests: hashing + AES-GCM round-trip / tamper rejection
```

## Outputs

- Android: `build/app/outputs/flutter-apk/app-release.apk`
- Windows: `build/windows/x64/runner/Release/` (keep all files together; run `gp_clinic_emr.exe`)
- `flutter analyze lib` → 0 errors, 0 warnings (only `info`-level lints).
