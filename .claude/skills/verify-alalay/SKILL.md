---
name: verify-alalay
description: Launch and drive the real Alalay app (Flutter, Filipino voice-first memory assistant) to prove a user-facing change works, and capture evidence. Web lane = release web build in Chrome driven by the Playwright MCP through Flutter's ARIA semantics (proven); Android lane = debug APK on a USB phone driven with adb + uiautomator through scripts/adb_ui.ps1 (proven). Use when asked to verify, demo, screenshot or "check in the app" any Alalay feature (Setup, Lai chat save/recall, Library, Paalala, Profile/Settings), or before telling the user a UI change works.
---

# verify-alalay

Alalay ships on Android only, but the same code runs as Flutter web against an unencrypted browser SQLite (`AppDatabase.openEncrypted` → `databaseFactoryFfiWeb` when `kIsWeb`). Both lanes are proven (2026-12-05). The **Android lane** is the real target: prefer it whenever a phone is plugged in (`adb devices -l`). The **web lane** is a quicker, fully scriptable stand-in for UI and logic. See "What the web lane does not cover" for what only a phone can prove.

Read [features/README.md](features/README.md) before driving, then the matching feature file. All paths below are relative to the repo root. Shell examples are PowerShell (this machine's primary shell).

## Web lane

### Launch

1. **Build** (about 3 min; skip if Doctor reports the build is fresh):
   ```powershell
   flutter build web --release
   ```
   Build without `--dart-define-from-file=secrets.json`. With no key, Lai answers with offline rules, so the expected replies below hold.
2. **Serve on a new port.** Port `0` makes the OS pick a free one, so every run gets a new origin and a new, empty database. Start it as a background command (`run_in_background: true`):
   ```powershell
   dart .claude/skills/verify-alalay/scripts/serve_web.dart 0
   ```
   Use `dart <file>`, not `dart run <file>`: `dart run` runs the package's build hooks first and takes about 30 s. Read the background output for the ready line, then keep the `pid` and port for Doctor and Cleanup:
   `SERVING http://127.0.0.1:<port> pid=<pid> root=...`
3. **Open the page at phone size**:
   `browser_resize` 390×844, then `browser_navigate` to `http://127.0.0.1:<port>/`.
4. **Complete Setup** with the shipped script. It turns on Flutter's semantics tree, walks all eight steps with the seed choices and lands on Home:
   `browser_run_code_unsafe` with `filename: .claude/skills/verify-alalay/scripts/complete_setup.js`

**Ready** means the script returns a `log` ending in `home http://127.0.0.1:<port>/` and an `home` ARIA tree with the greeting containing `Rosa`, plus buttons `Home`, `Library`, `Lai`, `Mga Gamit`, `Profile`. If it throws `Not a fresh origin`, the port was reused: restart the server with port `0`.

### Doctor

Run this first, and again whenever something looks off. It is read-only.
```powershell
dart .claude/skills/verify-alalay/scripts/doctor.dart <port> <pid>
```
Every line must be `OK` and the exit code `0`. It checks that `build/web` is newer than every `lib/**.dart` and `pubspec.yaml` (otherwise you are verifying old code), that no Gemini key is compiled in (otherwise Lai's answers vary), and that the port is served by *this run's* pid. Never drive a server whose pid you did not start.

### Drive

Drive through ARIA roles and accessible names. Flutter web draws to a canvas; only the semantics tree is in the DOM.

- **Semantics must be on.** After every navigation or reload, click `flt-semantics-placeholder` (both shipped scripts do this). Without it, the snapshot shows only `generic`.
- **Tap with the pointer, fall back to a DOM click.** Some semantics nodes cover others: the Setup bottom bar fails a pointer click with `... intercepts pointer events`, and there `el.click()` works. The tab bar is the opposite: its buttons ignore `el.click()` because they have no semantics tap action, so they need a pointer click. Use this helper in ad-hoc `browser_run_code_unsafe` code:
  ```js
  const tap = async (loc) => { try { await loc.click({ timeout: 2000 }); } catch { await loc.evaluate(el => el.click()); } };
  const button = (name) => page.getByRole('button', { name, exact: true }).last();
  ```
- **Text fields** are real `<input>`/`<textarea>` elements: `page.getByRole('textbox', { name: 'Mag-type dito' }).fill('...')`.
- **Wait on what the user would see**, not on time: `page.getByText('Hakbang 3 sa 8').waitFor()`, `button('Oo').waitFor()`. Right after a route change the semantics tree is briefly empty, so a `getByRole('button').allInnerTexts()` taken at once can return `[]`.
- **Duplicate names exist** (`Katamtaman` twice on the voice step; a reply's `Ulitin` under every bubble). Use `exact: true` plus `.last()`, or scope to a parent group.
- **Routes** are hash URLs: `#/setup`, `/` (shell), `#/paalala`. Navigate by tapping, not by typing URLs: the user path is the proof.
- **Reload keeps data** (same origin): `browser_run_code_unsafe` with `filename: .claude/skills/verify-alalay/scripts/reopen.js`.

### Evidence

Put everything for one run in `build/verify-alalay/<run-id>/` (git-ignored by `/build/`, and outside the folder Cleanup touches). Use a run id like `2026-12-05-lai-save`.

- ARIA tree: `browser_snapshot` with `filename: build/verify-alalay/<run-id>/<step>.aria.yml`.
- Screenshot: `browser_take_screenshot` with `filename: build/verify-alalay/<run-id>/<step>.png`, `scale: css`. Take both, because the screenshot is the only view of the canvas pixels and the ARIA tree is the only text you can assert on.
- Console: `browser_console_messages` with `level: info`, `all: true` and `filename: build/verify-alalay/<run-id>/console.log`. `all: true` keeps lines from before a reload, but it also includes every earlier origin the browser session visited. Keep only this run's lines afterwards: `$f='build/verify-alalay/<run-id>/console.log'; Set-Content -Encoding utf8 $f ((Get-Content $f) -match '127\.0\.0\.1:<port>/')`. App lines start with `[alalay]`. `Lai turn: ... intent=<x> path=<rules|gemini|local>` shows which path answered.

Proof standards:
- Exercise the real user path: tabs, buttons and the `Mag-type` box. No test-only endpoints, no reaching into IndexedDB to read or write rows.
- Capture the action and the resulting state (before and after), not only the final screen.
- Prove side effects from a **second user-facing view**: something saved in Lai must show in the Library tab, and still be there after `reopen.js`.
- Record the feature ID and entry point with every artifact name.
- If an entry point cannot be reached on this lane (mic, camera, alarms, dialer), report it as not verified with the reason. Never report it verified through a different path.

### Cleanup

Kill what you started, by pid, never by process name. Keep the evidence.
1. `browser_run_code_unsafe` with `filename: .claude/skills/verify-alalay/scripts/wipe_origin.js` while still on the run's origin. Expect `result: "deleted"` and `left: []`. This keeps Alalay data out of the persistent Playwright profile.
2. `browser_close`.
3. `Stop-Process -Id <pid>` (the server pid from the ready line), then confirm the port is free: `Get-NetTCPConnection -LocalPort <port> -State Listen -ErrorAction SilentlyContinue` returns nothing.
4. Confirm the evidence survived: `Get-ChildItem build/verify-alalay/<run-id>`.

Run this cleanup after a failed attempt too, before retrying.

The Playwright MCP also drops its own auto-snapshots into `.playwright-mcp/` in the repo root. They are not evidence, so never cite them. The folder is git-ignored.

### What the web lane does not cover

The web lane differs from a phone in ways that matter. Prove these on the Android lane:
- Storage is unencrypted IndexedDB. SQLCipher and the Keystore key are not exercised (the Android run covers save-and-restart).
- Permission checks fail silently (`UnimplementedError ... on web`). Setup step 7 shows six `Payagan` buttons and no system dialog ever appears.
- No alarms: `NotificationService` logs `Alarm not scheduled: web has no scheduled alarms.` Nothing fires, and notification taps cannot be tested.
- No mic: speech-to-text, the `MicBar` and the Home `Magsalita` voice path are not exercised. Use the `Mag-type` box.
- No camera or OCR (Basahin), no `tel:` dialer (Pamilya), no biometrics (Library lock fingerprint).
- TTS runs on the browser's `speechSynthesis`. It reports `interrupted` and never reports completion, so anything that waits for speech to finish stalls. Lai stays `busy`, and `Wala akong gamot` doesn't advance by itself. On the phone both work.
- Isolation comes from a new port rather than a new app install.

## Android lane

Proven on 2026-12-05 on a Galaxy A12 (SM-A127F, Android 13, arm64): a fresh install, the whole Setup, Lai save and recall, then a force-stop and relaunch with the Library row and chat history intact. App id `com.alalayai.alalay` (from `android/app/build.gradle.kts`), minSdk 30.

**Data-loss guard.** On a phone that already has Alalay, `pm clear`, `adb uninstall`, or installing a build with a different signature (which makes you uninstall first) wipes the senior's memories, reminders and DB key for good. Before installing, check `adb -s <serial> shell pm list packages com.alalayai.alalay`:
- Empty: a fresh install is safe, and that install *is* the clean state.
- Listed: stop and ask the user whether this device's Alalay data is disposable. Never assume.

### Launch

1. Device: `adb devices -l` must show the target as `device` (not `unauthorized`). If there is no phone, see "No phone" below.
2. Build (about 3.5 min; Gradle prints a Built-in Kotlin warning about plugins, which is harmless):
   ```powershell
   flutter build apk --debug
   ```
3. Install and launch:
   ```powershell
   adb -s <serial> install build\app\outputs\flutter-apk\app-debug.apk
   adb -s <serial> shell input keyevent KEYCODE_WAKEUP
   adb -s <serial> logcat -c
   adb -s <serial> shell am start -n com.alalayai.alalay/.MainActivity
   ```
   `am start -W` reports `Status: timeout` on this app even when the launch works. Don't treat that as a failure; use the ready check.
4. **Ready** means the helper finds the first Setup screen (fresh install) or Home (returning):
   ```powershell
   .\.claude\skills\verify-alalay\scripts\adb_ui.ps1 -Serial <serial> -WaitFor 'Magpatuloy' -Timeout 30   # fresh
   .\.claude\skills\verify-alalay\scripts\adb_ui.ps1 -Serial <serial> -WaitFor 'Profile' -Timeout 30   # set up
   ```
5. Setup on a fresh install (same seed as the web script; note where the phone differs):
   ```powershell
   $ui = '.\.claude\skills\verify-alalay\scripts\adb_ui.ps1'; $s = '<serial>'
   & $ui -Serial $s -Tap 'Filipino'; & $ui -Serial $s -Tap 'Magpatuloy'; & $ui -Serial $s -WaitFor 'Hakbang 1 sa 8'
   & $ui -Serial $s -Tap 'Ako lang po'; & $ui -Serial $s -Tap 'Susunod'; & $ui -Serial $s -WaitFor 'Hakbang 2 sa 8'
   & $ui -Serial $s -Tap 'Susunod'; & $ui -Serial $s -WaitFor 'Hakbang 3 sa 8'
   & $ui -Serial $s -Tap 'Malinaw na po'; & $ui -Serial $s -WaitFor 'Hakbang 4 sa 8'
   & $ui -Serial $s -Tap 'Wala akong gamot'; & $ui -Serial $s -WaitFor 'Hakbang 5 sa 8'   # advances by itself on a phone
   & $ui -Serial $s -Tap 'Susunod'; & $ui -Serial $s -WaitFor 'Hakbang 6 sa 8'
   & $ui -Serial $s -Field 2 -Text 'Rosa'; adb -s $s shell input keyevent KEYCODE_BACK     # own-name field; BACK hides the keyboard
   & $ui -Serial $s -Tap 'Susunod'; & $ui -Serial $s -WaitFor 'Hakbang 7 sa 8'
   & $ui -Serial $s -Tap 'Susunod'; & $ui -Serial $s -WaitFor 'Camera'                 # permissions screen
   & $ui -Serial $s -Tap 'Susunod'; & $ui -Serial $s -WaitFor 'Hakbang 8 sa 8'
   & $ui -Serial $s -Tap 'Sa phone ko'; & $ui -Serial $s -Tap 'Naintindihan ko at sumasang-ayon po ako.'
   & $ui -Serial $s -Tap 'Sumasang-ayon po ako'; & $ui -Serial $s -WaitFor 'Handa na po, Rosa!'
   & $ui -Serial $s -Tap 'Pumunta sa Home'; & $ui -Serial $s -WaitFor 'Profile'
   ```
   This skips every permission on purpose. Granting them changes the phone's settings for this app, so do it only when the feature under test needs it.

### Doctor

```powershell
adb -s <serial> get-state                               # device
adb -s <serial> shell getprop ro.build.version.sdk     # >= 30
adb -s <serial> shell getprop ro.product.cpu.abi       # arm64-v8a for the offline model
adb -s <serial> shell pm list packages com.alalayai.alalay
adb -s <serial> shell dumpsys window | Select-String mCurrentFocus   # com.alalayai.alalay/...MainActivity while driving
```
Check that the APK is newer than `lib/`, the same way the web doctor does: `(Get-Item build\app\outputs\flutter-apk\app-debug.apk).LastWriteTime` against the newest `lib\**\*.dart`. If it isn't, rebuild and reinstall; `adb install -r` keeps the data.

### Drive

Flutter exposes the same labels to Android accessibility as on web. [scripts/adb_ui.ps1](scripts/adb_ui.ps1) wraps `uiautomator dump` + `input tap`:
```powershell
.\.claude\skills\verify-alalay\scripts\adb_ui.ps1 -Serial <s>                         # list on-screen labels with centre x,y (x = disabled)
.\.claude\skills\verify-alalay\scripts\adb_ui.ps1 -Serial <s> -Tap 'Susunod'          # exact label, or the first line of a multi-line one; last match wins
.\.claude\skills\verify-alalay\scripts\adb_ui.ps1 -Serial <s> -Field 0 -Text 'Nasaan ang salamin ko?'   # n-th text box on screen
.\.claude\skills\verify-alalay\scripts\adb_ui.ps1 -Serial <s> -WaitFor 'Hakbang 2 sa 8' -Timeout 15
.\.claude\skills\verify-alalay\scripts\adb_ui.ps1 -Serial <s> -Shot build/verify-alalay/<run-id>/<step>   # .png + .ui.xml
```
- uiautomator lists only nodes **on screen**. `-Tap` swipes the page up and retries (up to 4 times) when a label isn't visible. `-WaitFor` does not scroll.
- Text fields have no label in the dump: Flutter puts it in the hint, which uiautomator leaves out. They are listed as `field:0`, `field:1`, ... in screen order. Pick them with `-Field n`, and check the order with a plain listing first.
- `-Text` drops shell-special characters (`" ' $ & | ; < > ( )` and backslash) and sends spaces as `%s`. Commas, periods and `?` go through. `adb input text` cannot type non-ASCII; use ASCII fixtures (`n` for `ñ`).
- Mid-transition the dump can fail with `null root node`. The helper treats that as "nothing on screen" and keeps waiting.
- Restart = `adb -s <s> shell am force-stop com.alalayai.alalay` then `am start -n com.alalayai.alalay/.MainActivity`. Data persists; use it to prove saves.
- The theme follows the phone (the A12 was in dark mode). Assert on labels, never on colours.

### Evidence

`-Shot` saves the screenshot and UI tree side by side. Don't redirect `adb exec-out screencap` with `>` in PowerShell: it re-encodes the bytes and breaks the PNG. Logs:
```powershell
adb -s <serial> logcat -d -s flutter | Out-File -Encoding utf8 build/verify-alalay/<run-id>/logcat.txt
```
App lines contain `[alalay]`; `Lai turn: ... path=rules` shows the offline path answered.

### Cleanup

```powershell
adb -s <serial> shell am force-stop com.alalayai.alalay
adb -s <serial> shell rm -f /sdcard/alalay.png /sdcard/alalay-ui.xml
```
Leave the evidence in `build/verify-alalay/<run-id>/`. Leave the app installed unless it was not there before the run **and** the user agrees to remove it (`adb -s <serial> uninstall com.alalayai.alalay` deletes its data too).

### Not yet covered on Android

Permission grants and their system screens, alarms firing with the app closed, notification-tap routing, the mic and speech-to-text, camera and OCR, the dialer, biometrics, and the offline Gemma model. Each needs its own run.

### No phone

This machine has no emulator package or AVD (checked 2026-12-05), and the CPU check showed no hypervisor, so an x86_64 emulator may run unaccelerated. If you need one anyway, use full paths (`$sdk = "$env:LOCALAPPDATA\Android\Sdk"`): `& "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" "emulator" "system-images;android-34;google_apis;x86_64"`, then `& "$sdk\cmdline-tools\latest\bin\avdmanager.bat" create avd -n alalay_verify -k "system-images;android-34;google_apis;x86_64"`, then start it in the background with `& "$sdk\emulator\emulator.exe" -avd alalay_verify -no-snapshot-save`. Emulator setup has not been proven.
