# Alalay

A voice-first Android and iOS (iPhone, iPad) assistant for Filipino senior citizens: it reads printed text aloud
(Basahin), remembers what the senior tells it (Usapan), reminds at the right time (Paalala)
and offers short recall practice (Sanayin). It is a capstone research project.

The app is offline-first. All data stays in an encrypted SQLite database on the phone. The only
cloud call is a text-only request to the Gemini REST API, made with a developer key that is set at
build time (see "Secrets" below).

## One-time setup (Windows, no Android Studio)

1. **JDK 17.** Gradle 9 and the Android Gradle Plugin 9 need JDK 17 or newer, but this laptop only has Java 8.
   ```powershell
   winget install EclipseAdoptium.Temurin.17.JDK
   # Use the folder winget created:
   flutter config --jdk-dir "C:\Program Files\Eclipse Adoptium\jdk-17.<version>-hotspot"
   ```
2. **Android command-line tools.** Download "Command line tools only" for Windows from
   https://developer.android.com/studio#command-line-tools-only, then extract it so this file
   exists:
   `%LOCALAPPDATA%\Android\sdk\cmdline-tools\latest\bin\sdkmanager.bat`
3. **Licenses and adb on PATH.**
   ```powershell
   flutter doctor --android-licenses
   [Environment]::SetEnvironmentVariable('Path', $env:Path + ";$env:LOCALAPPDATA\Android\sdk\platform-tools", 'User')
   ```
   Open a new terminal, then run `flutter doctor`. The Android toolchain line should show a check mark.
4. **Phone.** Turn on Developer options and USB debugging, connect it with USB, accept the prompt
   on the phone, then check that it shows up:
   ```powershell
   flutter devices
   ```
5. **Secrets file.** Create your local `secrets.json` (see "Secrets" below).

## Secrets (Gemini key, offline model)

Build-time values are passed with `--dart-define-from-file=secrets.json` and read through
`String.fromEnvironment` in `lib/config/app_config.dart`. `secrets.json` is gitignored and must
never be committed. Each machine creates its own copy from the template:

```powershell
Copy-Item secrets.example.json secrets.json
```

| Key | Value | If left empty |
|-----|-------|---------------|
| `GEMINI_API_KEY` | Your Gemini developer API key (Google AI Studio). Restrict it to the Generative Language API, with a quota. | Lai and Basahin use offline rules only. |
| `LOCAL_MODEL_URL` | HTTPS link to the hosted Gemma `.litertlm` file. | The offline-model row in Settings is hidden. |
| `LOCAL_MODEL_SHA256` | 64-character hex SHA-256 of that file. | Same as above. |
| `LOCAL_MODEL_BYTES` | File size in bytes, as a string (for example `"1000000000"`). | `"0"` |

If the template is copied without changes, the app still builds and runs offline.

**IDE launch.** VS Code: `.vscode/launch.json` has "Alalay (with Gemini key)" (the default),
"Alalay (offline, no secrets)" (works without `secrets.json`) and a release config. Android
Studio: under Run > Edit Configurations > main.dart, set **Additional run args** to
`--dart-define-from-file=secrets.json`. `.idea/` is not committed, so do this once on each machine.

## Everyday commands

```powershell
flutter pub get
flutter analyze
flutter test                      # unit, controller, widget and architecture tests
flutter run --dart-define-from-file=secrets.json            # debug build on the connected phone
flutter run --release --dart-define-from-file=secrets.json  # release build on the phone
flutter build apk --release --split-per-abi --dart-define-from-file=secrets.json
```

A plain `flutter run` without the flag also works, but builds offline only (no Gemini key).

## iPhone and iPad (needs a Mac)

iOS builds need macOS with Xcode 16 or newer and CocoaPods (`sudo gem install cocoapods` or
`brew install cocoapods`). Minimum iOS is 15.0. Windows can edit `ios/` but cannot build it; CI
builds it on every PR (`build-ios` job, unsigned simulator build). The `iOS Smoke` workflow also
starts the app on an iPhone simulator; its `ios-smoke` artifact has a screenshot, the log and the
simulator app. Those builds have no Gemini key, so Lai uses offline rules.

One-time setup on the Mac:

1. `flutter pub get`, then `bash ios/scripts/fetch_mlkit_bundle.sh` (ML Kit's OCR model for
   Basahin; the Xcode build also runs it when the bundle is missing).
2. `open ios/Runner.xcworkspace`. Under Runner > Signing & Capabilities pick the team (paid Apple
   Developer Program). The bundle id is `com.alalayai.alalay`. The entitlements file asks for Time
   Sensitive Notifications (reminders break through Focus) and the increased memory limit
   (offline model); Xcode adds them to the App ID when signing is automatic.
3. On the iPhone: Settings > Privacy & Security > Developer Mode on (iOS 16+), then trust the
   developer under Settings > General > VPN & Device Management after the first install.

```bash
flutter devices                                             # find the iPhone or a simulator
flutter run -d <device-id> --dart-define-from-file=secrets.json
flutter build ios --simulator --debug --no-codesign         # what CI checks
flutter build ipa --release --dart-define-from-file=secrets.json   # App Store / TestFlight
```

`flutter build ipa` writes `build/ios/ipa/*.ipa`; upload it with Transporter or Xcode Organizer,
then submit it in App Store Connect. On iOS:

* Reminders are local notifications. iOS keeps only 64 pending ones, so Paalala schedules the
  soonest 60 and tops up on every open; there are no custom vibration patterns or alarm channels.
* Speech uses Apple's recognizer and voice. Whether Filipino is offered depends on the iOS version
  and region; Setup's voice check reports it like on Android.

### Test iOS from Windows (no Mac)

**Quick look in the browser.** In GitHub, open Actions > `iOS Smoke` > Run workflow and pick your
branch. Download the `ios-smoke` artifact, unzip it, and upload the `AlalAi-simulator.zip` inside
to <https://appetize.io/upload>. The free plan gives 30 minutes a month, 3 minutes per session.

**Full session with hot reload.** `codemagic.yaml` builds the app on a Codemagic Mac and opens it
in the iOS Simulator. A free personal account has 250 minutes a month; one session is 60 at most.

1. Once: install RealVNC Viewer, sign up at <https://codemagic.io> with a personal account, and
   add this repository by its HTTPS URL.
2. Start new build > your branch > `iOS live session` > tick **Enable SSH/VNC access**.
3. While it builds, open "Explore build machine via SSH or VNC/RDP client" and connect VNC Viewer
   to `<host>:<port>`. Connect at the latest 10 minutes after the build ends.
4. For hot reload, in the Mac's Terminal:

   ```bash
   cd ~/clone && export PATH="$HOME/programs/flutter/bin:$PATH"
   flutter run -d iPhone
   ```

5. Push a change from Windows, then get it in a second Terminal tab on the Mac and press `r` in
   the first one:

   ```bash
   cd ~/clone && git fetch origin <branch> && git reset --hard FETCH_HEAD
   ```

6. Cancel the build in Codemagic when you are done, so it stops using minutes.

A simulator has no camera, and neither tool lets you test Lai's voice: listening and speaking
need a real iPhone.

## Architecture (strict MVC)

| Part | Folders | Rule |
|------|---------|------|
| Model | `lib/models/`, `lib/repositories/`, `lib/services/` | No widgets. Only repositories run SQL. |
| View | `lib/views/screens/`, `lib/views/widgets/` | Widgets only. Views talk to controllers. |
| Controller | `lib/controllers/` | One `ChangeNotifier` per screen. No widgets, no SQL. |

Everything is wired once in `lib/app.dart` (services, then repositories, then controllers).
`test/architecture/mvc_imports_test.dart` fails the build if a file breaks the import rules.

### Database

* `sqflite_sqlcipher`. The key is a random 256-bit key created on first launch and stored in
  `flutter_secure_storage` (Android Keystore; iOS Keychain, this device only).
* The schema version lives in `PRAGMA user_version`. Migrations go in
  `lib/services/database/schema.dart`.
* Android backup and device transfer are turned off, and on iOS the database file is excluded
  from iCloud and computer backups, so the database never leaves the phone.
* Tests run the same schema on plain in-memory SQLite (`sqflite_common_ffi`).

## Privacy

* No accounts, no login, no cloud database, no audio storage, no photo upload.
* Never commit `google-services.json` or signing keys; `.gitignore` already excludes them.
