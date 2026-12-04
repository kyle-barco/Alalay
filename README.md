# Alalay

A voice-first Android assistant for Filipino senior citizens: it reads printed text aloud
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
  `flutter_secure_storage` (Android Keystore).
* The schema version lives in `PRAGMA user_version`. Migrations go in
  `lib/services/database/schema.dart`.
* Android backup and device transfer are turned off, so the database never leaves the phone.
* Tests run the same schema on plain in-memory SQLite (`sqflite_common_ffi`).

## Privacy

* No accounts, no login, no cloud database, no audio storage, no photo upload.
* Never commit `google-services.json` or signing keys; `.gitignore` already excludes them.
