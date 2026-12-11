# 2026-12-11 · Filipino speech recognition detection and voice input fix (tier S)

| Field | Value |
|---|---|
| Status | Built, check pending (phone check open) |
| Last updated | 2026-12-11 |
| PRD IDs | SU-08 (voice and speech pack check), CH-01 (push-to-talk) |

## Confirmed root causes

### Issue 1: "Pagkilala sa Filipinong pananalita" always returned "Wala"
1. `SpeechToTextService.hasFilipinoLocale()` relied solely on `speech_to_text.locales()`.
2. On Android 13+ (API 33+), `speech_to_text` (`7.5.0`, `SpeechToTextPlugin.kt`) only queries `createOnDeviceSpeechRecognizer(...).checkRecognitionSupport(...)` and returns `supportedOnDeviceLanguages`, ignoring `onlineLanguages` and `installedOnDeviceLanguages`.
3. On Android 11–12 (API 30–32), `speech_to_text.locales()` uses `ACTION_GET_LANGUAGE_DETAILS` broadcast, which was missing from `AndroidManifest.xml` `<queries>` and often returns empty extras (leaving only `Locale.getDefault()`, typically `en_US`).

### Issue 2: "Subukan magsalita" repeatedly replied "Andyan pa po ba kayo?"
1. `SetupController.testSpeech()` hardcoded `onDevice: true` with no fallback when the offline Filipino pack was absent, preventing online Filipino speech recognition from running.
2. `SpeechResult.noMatch` merged `error_speech_timeout` (silence) and `error_no_match` (unmatched speech), `_finishWithLastWords()` mapped empty results to `error_no_match`, and `SetupController.testSpeech()` mapped all `result.noMatch` outcomes to `ReplyTemplates.stillThere` ("Andyan pa po ba kayo?").
3. `SpeechToTextService._onError()` checked `!error.permanent`, which is always `false` on Android because `SpeechToTextPlugin.kt` hardcodes `permanent = true` on every error.
4. `SpeechToTextPlugin.kt` emits `doneNoResult` (`doneStatus`) synchronously inside `stopListening()` before `onResults`/`onError` arrives, and `_listenSingle()` did not cancel stale native `isListening` sessions before retries.

## Changes implemented
- [`android/app/src/main/AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml): added `<action android:name="android.speech.action.GET_LANGUAGE_DETAILS" />` to `<queries>`.
- [`android/app/src/main/kotlin/com/alalayai/alalay/MainActivity.kt`](../android/app/src/main/kotlin/com/alalayai/alalay/MainActivity.kt): added `checkSpeechSupport` on the `com.alalayai.alalay/system` channel to query Android 13+ `SpeechRecognizer.checkRecognitionSupport` for `onlineLanguages`, `installedOnDeviceLanguages`, and `supportedOnDeviceLanguages` with a 4 s timeout guard.
- [`lib/services/speech_service.dart`](../lib/services/speech_service.dart):
  - Added `FilipinoSpeechSupport` and `SpeechService.checkFilipinoSupport()` (native Android 13+ check with `locales()` fallback and strict BCP-47 `fil`/`tl` matching; never returns a false positive on error).
  - Separated `SpeechResult.timedOut` (`error_speech_timeout`) from `SpeechResult.speechNotUnderstood` (`error_no_match`).
  - Fixed `_listenSingle()` to cancel stale listening sessions, resolve preferred Filipino locale tags, and guard stalled turns with `safetyTimeout`.
  - Fixed `_onError()` and `_onStatus()` to preserve partial words on trailing no-match/timeout errors and wait `finalWait` on premature empty `doneStatus`.
- [`lib/controllers/setup_controller.dart`](../lib/controllers/setup_controller.dart):
  - Updated `runVoiceCheck()` to populate both `filipinoRecognizer` and `offlinePack` from `checkFilipinoSupport()`.
  - Updated `testSpeech()` to use online recognition (`onDevice: false`) when `offlinePack` is known `false` (without falsely marking `offlinePack: true`), stop TTS cleanly before listening, map only `result.timedOut` to `ReplyTemplates.stillThere`, map `error_no_match` / recognizer errors to `ReplyTemplates.speechNotHeard`, and always reset `_testingSpeech` in `finally`.
- [`test/helpers/fakes.dart`](../test/helpers/fakes.dart), [`test/services/speech_service_test.dart`](../test/services/speech_service_test.dart), [`test/controllers/setup_controller_test.dart`](../test/controllers/setup_controller_test.dart): added unit and controller tests for all detection, lifecycle, timeout, error, permission, and retry scenarios.

## Validation results
- `dart format` on modified files: 0 issues.
- `flutter analyze`: **No issues found!**
- `flutter test test/services/speech_service_test.dart test/controllers/setup_controller_test.dart test/architecture/`: **45 passed, 0 failed.**
- Full `flutter test`: **726 passed, 6 skipped, 4 failed** — all 4 failures are pre-existing in `test/views/settings_pages_test.dart` (from commit `c52e2fe`, unrelated to speech/setup).

## Required real-device verification (open)
- [ ] On a real Android phone (with internet on, offline Filipino pack not installed): open Setup → **Boses at Pananalita** → tap **Suriin**. Confirm `Pagkilala sa Filipinong pananalita` shows **Mayroon** (and check logcat for `Speech support (native): ...`).
- [ ] Tap **Subukan magsalita** and say *"Magandang umaga"*. Confirm live partial text appears and Alalay replies *"Narinig ko po: Magandang umaga."* without falsely setting `Offline na Filipinong pananalita` to **Mayroon**.
- [ ] Tap **Subukan magsalita** and stay completely silent until timeout. Confirm Alalay replies *"Andyan pa po ba kayo?"* and the button resets so you can retry.
- [ ] With airplane mode on (no offline Filipino pack): tap **Subukan magsalita** and confirm Alalay reports an error / missing pack instead of hanging or falsely reporting success.
- [ ] If the offline Filipino speech pack is installed on the test phone: confirm **Suriin** reports both `Pagkilala sa Filipinong pananalita: Mayroon` and `Offline na Filipinong pananalita: Mayroon`, and **Subukan magsalita** works in airplane mode.
