---
name: alalay-android-build-fix
description: Diagnose and fix Android build or launch failures for the Alalay Flutter app on Windows - Gradle "Unable to delete directory", locked or 0-byte app-debug.apk, "Could not find EOCD", ":app:packageDebug" failures, "Failed to install the following SDK components", hanging or duplicate Gradle builds, flutter_tts Kotlin Gradle Plugin warnings, and emulator Bluetooth hci_layer errors. Use whenever flutter run or flutter build apk fails, the app won't start on the emulator, or the user says "build error", "gradle failed", "app failed to start" or "debug error".
---

# Alalay Android build fix

Environment: Windows, PowerShell, Flutter 3.47 / Dart 3.13, Gradle 9.3.1, AGP 9.1.0, JDK 17, emulator `emulator-5554`. `adb` is NOT on PATH; use `& "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"`. Run commands from the repo root.

**Diagnose before changing anything. Do not assume a warning is the cause.**

## 1. Find the primary failure

Read the line after `* What went wrong:` in the error. Everything above it is usually a warning.

Known harmless warnings (never the cause):
- `flutter_tts ... apply Kotlin Gradle Plugin (KGP)`: flutter_tts 4.2.5 is the latest and `android.builtInKotlin=false` is set in `android/gradle.properties`. Future-deprecation notice only. Keep `builtInKotlin=false`: flutter_tts and flutter_timezone apply KGP (flutter_timezone behind a guard, so it isn't flagged), and local_auth_android and flutter_edge_ai rely on the Flutter Gradle plugin applying `kotlin-android` for them. Re-check `flutter pub outdated` for a newer flutter_tts; upgrade only if one exists.
- `F/bluetooth ... hci_layer ... Hardware Error Event 0x42`: emulator virtual Bluetooth, unrelated to Gradle.
- `SDK XML versions up to 3 ... version 4`: cmdline-tools older than SDK metadata, cosmetic.
- `flutter doctor`: missing cmdline-tools / licenses / Visual Studio do not block Android debug builds.

## 2. Common root cause: two Gradle builds at once

Symptoms: `Unable to delete directory ...\apk\debug`, `Could not find EOCD in ...app-debug.apk`, `Failed to install the following SDK components` (two builds installing the same SDK platform), app-debug.apk is 0 bytes, `:app:compileDebugJavaWithJavac` failing with `GeneratedPluginRegistrant.java ... cannot find symbol ...<Name>Plugin` (a plugin's Kotlin output was left half-written; seen with `LocalAuthPlugin` on 2026-12-05, fixed by `--stop` + `flutter clean`).

Cause: VS Code Run, a terminal, or an agent started a second build, or a killed `flutter` left its `gradlew` child running (orphan).

Confirm (read-only):
```powershell
Get-CimInstance Win32_Process -Filter "Name='java.exe'" | % { "{0} | parent {1} | {2}" -f $_.ProcessId,$_.ParentProcessId,$_.CommandLine.Substring(0,[Math]::Min(300,$_.CommandLine.Length)) }
$f="$PWD\build\app\outputs\apk\debug\app-debug.apk"
try { $s=[IO.File]::Open($f,'Open','Read','None'); $s.Close(); 'not locked' } catch { 'LOCKED: '+$_.Exception.Message }
```
Also check `~\.gradle\daemon\9.3.1\daemon-<pid>.out.log` for the timeline of each build. A `GradleWrapperMain` process whose parent `flutter` is gone is an orphan.

## 3. Fix

1. Try `android\gradlew.bat --stop` first (stops idle daemons).
2. If the lock remains, stop ONLY the orphan tree: the `GradleWrapperMain` client, its `GradleDaemon`, and the `kotlin-build-tools` Java process. Re-verify each PID's command line before `Stop-Process`. Never kill the emulator, adb, VS Code Dart/Flutter processes, or an idle daemon.
3. Confirm the APK lock is gone (exclusive open succeeds).
4. `flutter clean` (removes the corrupt APK and partial build). Do not wipe `~\.gradle\caches` unless a new error points to cache corruption.

## 4. Verify (in order; stop and investigate any new error, don't loop cleanups)

```powershell
flutter pub get
flutter analyze
flutter build apk --debug      # expect build\app\outputs\flutter-apk\app-debug.apk, ~320 MB (all ABIs)
flutter devices
flutter run -d emulator-5554 --no-resident
& "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe" -s emulator-5554 shell pidof com.alalayai.alalay
```
Optionally `flutter doctor -v`.

## 5. Other failures

- Different `What went wrong` (Kotlin/AGP/compileSdk/plugin): read `android/settings.gradle.kts`, `android/app/build.gradle.kts`, `android/gradle.properties`. Notable: compileSdk 37 with `android.suppressUnsupportedCompileSdk=37`, `android.newDsl=false`, `android.builtInKotlin=false`, desugaring enabled for flutter_local_notifications. Don't change these without a concrete error pointing at them.
- Dart compile errors: run `flutter analyze`, fix in `lib/` following the `alalay-mvc` skill.
- Do not modify app functionality to work around a build config issue, and avoid unnecessary dependency upgrades.

## 6. Report

Root cause, files changed, processes stopped, each command run and its result, and remaining unrelated warnings. Do not say it is fixed unless `flutter build apk --debug` succeeded.

Prevention: run one Android build at a time; run `android\gradlew.bat --stop` after killing a `flutter` process.
