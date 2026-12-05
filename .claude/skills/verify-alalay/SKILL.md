---
name: verify-alalay
description: Launch and drive the real Alalay app (Flutter, Filipino voice-first memory assistant) to prove a user-facing change works, and capture evidence. Web lane = release web build in Chrome driven by the Playwright MCP through Flutter's ARIA semantics (proven); Android lane = adb + uiautomator on an emulator or test phone (documented, not yet proven). Use when asked to verify, demo, screenshot or "check in the app" any Alalay feature (Setup, Lai chat save/recall, Library, Paalala, Profile/Settings), or before telling the user a UI change works.
---

# verify-alalay

Alalay ships on Android only, but the same code runs as Flutter web against an unencrypted browser SQLite (`AppDatabase.openEncrypted` → `databaseFactoryFfiWeb` when `kIsWeb`). The **web lane** is the proven, scriptable stand-in. The **Android lane** is the real target and has not been run end to end yet: treat its steps as a draft until a device run confirms them.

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

The web lane differs from a phone in ways that matter. Each item stays unverified until an Android run covers it:
- Storage is unencrypted IndexedDB. SQLCipher, the Keystore key and `pm clear` / reinstall behaviour are not exercised.
- Permission checks fail silently (`UnimplementedError ... on web`). Setup step 7 shows six `Payagan` buttons and no system dialog ever appears.
- No alarms: `NotificationService` logs `Alarm not scheduled: web has no scheduled alarms.` Nothing fires, and notification taps cannot be tested.
- No mic: speech-to-text, the `MicBar` and the Home `Magsalita` voice path are not exercised. Use the `Mag-type` box.
- No camera or OCR (Basahin), no `tel:` dialer (Pamilya), no biometrics (Library lock fingerprint).
- TTS runs on the browser's `speechSynthesis`. It reports `interrupted` and may never report completion (see the Lai gotcha).
- Isolation comes from a new port rather than a new app install.

## Android lane (documented, not yet proven)

App id `com.alalayai.alalay` (from `android/app/build.gradle.kts`), minSdk 30, arm64 for the offline model.

**Data-loss guard.** Never run this lane on a senior's real phone. `pm clear` or reinstalling a debug build over another build wipes their memories, reminders and DB key for good. Use an emulator or a dedicated test phone only.

### Launch

1. Device: `adb devices -l` must list exactly one target. This machine had no emulator package and no AVD on 2026-12-05. None of these tools are on PATH, so use full paths (`$sdk = "$env:LOCALAPPDATA\Android\Sdk"`). To make one: `& "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" "emulator" "system-images;android-34;google_apis;x86_64"`, then `& "$sdk\cmdline-tools\latest\bin\avdmanager.bat" create avd -n alalay_verify -k "system-images;android-34;google_apis;x86_64"`, then start it in the background with `& "$sdk\emulator\emulator.exe" -avd alalay_verify -no-snapshot-save`. `adb` is on PATH.
2. Fresh data: `adb -s <serial> shell pm clear com.alalayai.alalay`. Run this only after Doctor passes.
3. Run: `flutter run -d <serial> --debug` (background). It is ready when `Flutter run key commands.` prints and `adb -s <serial> shell dumpsys activity activities | Select-String com.alalayai.alalay` shows the resumed activity.
4. For the rest, follow the same Setup choices as `complete_setup.js`, driven as below.

### Doctor

```powershell
adb -s <serial> shell getprop ro.kernel.qemu      # must print 1 (emulator), or <serial> is a named test phone
adb -s <serial> shell getprop ro.build.version.sdk  # must be >= 30
adb -s <serial> shell pm list packages com.alalayai.alalay
```
Refuse to go on if the target is not an emulator and the user has not named the serial as a test device.

### Drive

Flutter exposes the same semantics to Android accessibility, so the labels match the web lane's accessible names:
```powershell
adb -s <serial> shell uiautomator dump /sdcard/alalay-ui.xml
adb -s <serial> pull /sdcard/alalay-ui.xml build/verify-alalay/<run-id>/ui.xml
```
Find the node whose `content-desc` (or `text`) equals the label, such as `Susunod` or `Lai`. Take the centre of its `bounds="[x1,y1][x2,y2]"` and run `adb -s <serial> shell input tap <x> <y>`. Type with `adb -s <serial> shell input text "Nasaan%sang%ssalamin%sko?"` (`%s` is a space) after tapping the field.

### Evidence

Screenshots go through the device. PowerShell's `>` re-encodes binary output and breaks the PNG, so don't redirect `exec-out`:
```powershell
adb -s <serial> shell screencap -p /sdcard/alalay.png
adb -s <serial> pull /sdcard/alalay.png build/verify-alalay/<run-id>/<step>.png
```
Keep the pulled `ui.xml` next to each screenshot. Logs: `adb -s <serial> logcat -d -s flutter | Out-File -Encoding utf8 build/verify-alalay/<run-id>/logcat.txt`.

### Cleanup

Press `q` in the `flutter run` session, or stop that background task. Stop only an emulator you started: `adb -s <serial> emu kill`. Leave the evidence in place.
