# 2026-12-05: Lai said "Pakiulit po?" on a phone with internet (tier S)

PRD: CH-01, CH-10, CH-11, CH-12, CC-05. Follows [2026-12-03-lai-online-fix.md](2026-12-03-lai-online-fix.md).

## What the phone showed (Galaxy A12, Android 13, debug APK with the key)
Chat history: "Saket ulo", "Ulo ko masakit" and "Ulo" were all answered "Pakiulit po?" while the header said Online. The key, the model and the app's prompts all work from a PC (about 1 s per call).

## Causes
1. **Gemini's safety intents were dropped.** When Gemini returned `medical_advice` or `urgent`, `LaiController` answered "Pakiulit po?". Only the keyword rules (`SafetyRules`) led to the refusal or urgent sheet, and they miss misspellings like "saket". Confirmed in logcat: `intent=medical_advice path=ai failure=none`, then "Pakiulit po?".
2. **No logs on a phone.** `AppLogger` used `dart:developer` only, which never reaches logcat.
3. **Speech turns ended too early.** `SpeechToTextService` finished the turn 300 ms after `notListening`. speech_to_text sends `done` only after the final words, and waits up to 2 s for them. A slow online recognizer lost the words and Lai said "Pakiulit po?".
4. **No release APK could be built.**
   - R8 failed on the optional ML Kit script recognizers (Chinese, Japanese, Korean, Devanagari).
   - A stale debug `GeneratedPluginRegistrant.java` (it lists `integration_test`) also broke one release build. The likely cause is the IDE running `pub get` mid-build; rebuilding fixes it.
5. The first Gemini call after launch timed out (8 s) on the debug APK.

## Fix
- `LaiController`: `IntentType.medicalAdvice` gets the guard refusal; `IntentType.urgent` gets the urgent alert (`_urgentAlert`, shared with `SafetyVerdict.urgent`).
- `AppLogger` also writes to logcat via `debugPrint`. Errors are logged by type only, because their text may echo the senior's words. Lai logs one text-free line per turn and per speech result; `GeminiAiService` logs latency and the failure reason.
- `SpeechToTextService`: the turn ends on `done`. After `notListening` there is a 2.5 s fallback, bound to its own turn.
- `android/app/proguard-rules.pro`: `-dontwarn` for the unbundled ML Kit recognizers, referenced from the release build type.

## Not changed
- Online/offline switching: each message's real request decides (2026-12-03 fix).
- Offline Gemma model: still unconfigured (`LOCAL_MODEL_*` empty); offline Lai uses rules only.
- 8 s `aiTimeout`, unless release-build timings on the phone show it is too short.

## Device results (Galaxy A12, release APK, arm64, 2026-12-05)
| Test | Result |
|---|---|
| Wi-Fi, typed "Saket ulo" / "Ulo ko masakit" | Pass: Gemini `urgent`, urgent reply (was "Pakiulit po?") |
| Wi-Fi, typed everyday question | Pass: online answer, intent ~1.2–2.8 s, reply ~1 s |
| Wi-Fi, spoken (2 questions) | Pass: both heard and answered online |
| Mobile data | Not tested: no SIM in the phone |
| Wi-Fi without internet (hotspot without data) | Pass: offline in 17 ms (DNS fails), rules answer |
| Airplane mode | Pass: offline in ~30 ms, header "Offline", "Offline na sagot" tag |
| Internet back | Pass: next message online with no restart. One reply call timed out at 8 s right after reconnecting; the next was fine |
| Restart (force-stop) | Pass: history reloads, header Online, messages answered |

Voice note: on this phone the words were already there when the mic stopped, so the speech fix is hardening; it did not cause these failures.
