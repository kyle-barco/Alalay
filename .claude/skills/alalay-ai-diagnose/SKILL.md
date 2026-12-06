---
name: alalay-ai-diagnose
description: Find out why Alalay's Lai chat (or Basahin) gives no AI answers, and fix it — online Gemini or the offline on-device Gemma model. Checks whether the Gemini key was compiled into the build actually being tested, replays the real Gemini requests with timing, reads the device side (manifest, Online AI switch, daily cap, logcat), and sets up the offline model with a URL, SHA-256 and size taken from the installed flutter_edge_ai_litertlm catalog. Use whenever the user says Lai "doesn't answer online", "Gemini not working", "AI chat broken even with internet", Lai says "Hindi pa po naka-set ang online na sagot", "offline AI / Gemma not working", "set up the offline model", "LOCAL_MODEL_URL", or asks why Lai only gives rule-based or "Wala pong internet" answers — even if they never say "diagnose".
---

# Alalay AI diagnose

Lai's AI path: `LaiController._handle` → `AiService.extractIntent` (Gemini, intent JSON) → `_everyday` → `phraseEverydayReply` (Gemini reply) → on failure `_onPhoneAnswer` (`LocalLlmService`, on-device Gemma) → else a `ReplyTemplates` failure line. Every AI method returns null on failure and sets `lastFailure`; nothing throws into the UI.

Find the step that actually fails before you change code. In the 2026-12 investigation the code was fine and every build had simply been compiled without the key.

**Key privacy, every step:** never print, log or commit the Gemini key. Report only its length, its first 3 characters, or true/false match results. Send it only in the `x-goog-api-key` header, never in a URL.

Run commands from the repo root in PowerShell. `adb` may not be on PATH: use `& "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"`.

## 1. Was the key compiled into the build being tested?
`AppConfig.geminiApiKey` = `String.fromEnvironment('GEMINI_API_KEY')`, which only `--dart-define-from-file=secrets.json` fills in. A plain `flutter run` or `flutter build apk` builds without a key: `main.dart` passes `gemini: null`, `app.dart` picks `NullAiService`, and Lai says `ReplyTemplates.aiNotConfigured` ("Hindi pa po naka-set…") or answers with the rules only.

```powershell
powershell -File .claude/skills/alalay-ai-diagnose/scripts/check_build_key.ps1
```
For each APK and the web build it prints `control=` (the Gemini host string, proving the scan can see strings) and `key=`. Read it like this:
- control True, key False → that build has no key. Rebuild with the flag (step 8).
- control False → the scan proves nothing for that file.

A `flutter run` session loads fresh kernel code, so the APK on disk may not be what is running. In that case ask how they launched it. The VS Code launch configs "Alalay (with Gemini key)" and "(release, with Gemini key)" pass the flag; "(offline, no secrets)" does not.

## 2. Are the key and the model alive?
```powershell
powershell -File .claude/skills/alalay-ai-diagnose/scripts/gemini_replay.ps1
```
This GETs the model named in `AppConfig.geminiModel`, lists the available flash models, then times one intent request (with a JSON schema) and one everyday request. What the results mean:
- 400 `API_KEY_INVALID`, or 401 → bad key.
- 403 → the key is restricted. An "Android apps" restriction always fails here, because raw REST sends no `X-Android-Package` or `X-Android-Cert`. Restrict by API and quota instead.
- 404 on the model → the model code is retired. Pick a stable one from the list, then bump nothing else.
- 429 → quota.
- Over 8 s → `AppConfig.aiTimeout` gives up, and Lai shows `aiSlow`.

The script sends a trimmed prompt. For the real path (full `Prompts.intentSchema`, `AiJsonValidator`, name masking), run the live test, which is skipped when there is no key:
```powershell
flutter test test/services/ai/gemini_live_test.dart --dart-define-from-file=secrets.json
```

## 3. Device side
- `android/app/src/main/AndroidManifest.xml` has `INTERNET`. The debug and profile manifests don't count for release builds.
- Settings › "Gamitin ang online AI" (`settings.onlineAi`). When it is off, Lai reports "no internet" on purpose.
- Daily cap: `AppConfig.dailyAiRequestCap` (60) counts every `path=ai` row in `ai_interactions`, failures included. An everyday question uses 2 calls (intent + reply), so the real limit is about 30 questions a day. Hitting it gives `limited` → `aiBusy`.
- Logcat. Find the pid with `adb shell pidof com.alalayai.alalay`, then `adb logcat --pid <pid>`. Look for:
  - `Gemini online AI on (<model>)` vs `No GEMINI_API_KEY or web` at startup
  - `Lai turn: onlineAi=… intent=… path=… failure=…` for each turn
  - `AI <task> failed (<failure>) after N ms: <detail>`, or `AI <task> ok in N ms`

Which `AiFailure` produces which reply (`LaiController._failureReply`): `offline` → `offlineNeedInternet`, `timeout` → `aiSlow`, `notConfigured` → `aiNotConfigured`, `rejected` → `aiKeyProblem`, `limited` → `aiBusy`, `failed` → `aiFailed`. `serverReached` is true for rejected, limited and failed. Those mean the phone does have internet.

## 4. Web
`main.dart` skips Gemini when `kIsWeb` (`dart:io HttpClient` throws there), so the Chrome lane is always offline rules. That is by design (web is not shipped), not a bug.

## 5. Offline model (on-device Gemma)
If `LOCAL_MODEL_URL` or `LOCAL_MODEL_SHA256` is empty in `secrets.json`, `main.dart` uses `NullLocalLlmService`, the Settings "Offline na Lai" row is hidden, and offline Lai = rules only.

Get the model values **only** from the installed plugin's pinned, byte-checked catalog. Never guess a URL or a checksum:
```powershell
$cat = Get-ChildItem "$env:LOCALAPPDATA\Pub\Cache\hosted\pub.dev\flutter_edge_ai_litertlm-*\lib\src\catalog\generated\litert_catalog.g.dart" | Select-Object -Last 1
Select-String -Path $cat -Pattern "repo:|revision:|path:|sha256:|sizeBytes:|gated:|modelType:|license:" | Select-Object -First 80
```
URL = `https://huggingface.co/<repo>/resolve/<revision>/<path>`. Look for `gated: true` on the entry: a gated model needs a Hugging Face token, so the group would have to re-host the file, because the app sends no token. Prefer ungated models.

Check the phone's RAM before choosing (`adb shell cat /proc/meminfo`). The test phone, a Galaxy A12, has 3.7 GB with about 1 GB free.

**Measured on the Galaxy A12 (2026-12-06).** Each model was downloaded in Settings, SHA-256 checked, and asked everyday questions in airplane mode. "Warm" means the second and later answers; the first answer after app start also loads the model and compiles kernels.

| Model, file (HF `litert-community/…`) | Size | Backend | Warm answer | Filipino quality |
|---|---|---|---|---|
| Qwen3-0.6B `Qwen3-0.6B_dynamic_wi4b32_afp32` | 345 MB | GPU | 10–15 s (cold 28 s) | unusable: echoes the question ("Po, inaasul ang langit. Po, inaasul ang langit.") |
| Qwen3-1.7B `Qwen3-1.7B_dynamic_wi4b32_afp32` | 977 MB | CPU | 80–104 s | not seen (too slow); GPU was slower still |
| Qwen3.5-0.8B `Qwen3.5-0.8B_mixed48_h1024` | 487 MB | CPU / GPU | 43–98 s / 19–30 s | unusable ("Ang mga panahon ay hindi sa Pilipino"); repeats one answer from the 3rd turn (hybrid recurrent state) |
| Gemma 4 E2B `gemma-4-E2B-it` | 2.59 GB | — | not tried: needs about 6 GB+ RAM | likely good, untested |

Result: **no on-device model gave usable Filipino on a 3.7 GB phone.** `LOCAL_MODEL_*` is left empty, so offline Lai uses the rules. Gated Gemma 3 1B/270M need an HF token and re-hosting, and are mostly English. Before enabling any model, check it on a target phone and add an echo guard (drop a reply that repeats the question or the previous turn). The "po" check alone let echoes through.

Exact URL, SHA-256 and size for each file: `curl -s https://huggingface.co/api/models/litert-community/<repo>/tree/main` (`oid` = SHA-256 for LFS files), confirmed with `X-Linked-ETag` on a HEAD. Use a `resolve/<commit>/` URL so the file can't change underneath you.

`lib/services/ai/edge_ai_engine.dart` hardcodes two things that must match the configured file:
- `modelType` selects the chat template. Use `qwen3`, `qwen35` or `gemma4`, taken from the catalog or the model card. For Qwen3 it also makes the plugin add ` /no_think`; `<think>` text arrives as `ThinkingResponse`, which `generate` ignores.
- `preferredBackend`: the GPU was faster for the small models on the A12, and the CPU for 1.7B.

`maxOutputTokens: 160` keeps answers short. Without a cap, the engine kept running long after the timeout, and the leftover generations piled up.
Engine timing is logged as `Offline engine done in N ms`, even when `AppConfig.localAiTimeout` (now 45 s) has already fired. `Offline model answer dropped …` means it failed the `AiJsonValidator.reply` check (usually no "po").
After changing `LOCAL_MODEL_URL`, remove the old model in Settings ("Burahin ang model") first. The app treats any installed model as "Handa na po".

Check the file independently on Windows before trusting it (resumable, stored outside the repo):
```powershell
curl.exe -sIL <URL> | Select-String "content-length|x-linked-etag|x-linked-size"   # x-linked-etag = LFS SHA-256
New-Item -ItemType Directory -Force "$HOME\models" | Out-Null
curl.exe -L -C - -o "$HOME\models\<file>" <URL>
(Get-FileHash "$HOME\models\<file>" -Algorithm SHA256).Hash.ToLower()
```
Then put `LOCAL_MODEL_URL`, `LOCAL_MODEL_SHA256` and `LOCAL_MODEL_BYTES` in `secrets.json` and rebuild with the flag. The phone downloads the file itself from Settings (background_downloader, app-private storage, SHA-256 checked, deleted on mismatch). The model is never bundled into the APK.

## 6. Fix
Most often the fix is the build command, not code:
```powershell
flutter build apk --release --dart-define-from-file=secrets.json
& "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe" install -r build\app\outputs\flutter-apk\app-release.apk
```
Re-run `check_build_key.ps1`; it should show key True. Change code only when steps 2–5 point at a real code fault, and then follow `alalay-mvc`.

## 7. Phone test matrix
Use `.claude/skills/verify-alalay/scripts/adb_ui.ps1` for taps and screenshots and `adb logcat` for evidence. Toggle airplane mode with `adb shell cmd connectivity airplane-mode enable|disable`.

| Case | Expect |
|---|---|
| Wi-Fi / mobile data, "Ano ang kabisera ng Japan?" | Gemini answer, no "Offline na sagot" tag; logcat `AI intent ok`, `AI reply ok` |
| 5 messages in a row + 1 follow-up | All answered; the follow-up uses context |
| Settings › Offline na Lai › download | Progress shown, no "checksum mismatch" in logcat |
| Airplane mode, 10 everyday questions | Gemma replies tagged "Offline na sagot"; note latency (limit `AppConfig.localAiTimeout`, 15 s) and how many lack "po" (`AiJsonValidator.reply` drops those) |
| Force-stop, reopen offline | Model still installed, answers without re-downloading |
| Airplane mode off | Next answer is from Gemini again |
| Any failure | Failure reply with "Subukan ulit"; never stuck on "Nag-iisip po" |

Report what was actually run on the phone. A green build, or a script passing on the PC, does not prove the phone works.
