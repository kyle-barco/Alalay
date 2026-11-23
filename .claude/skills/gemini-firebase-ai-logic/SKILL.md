---
name: gemini-firebase-ai-logic
description: Call Gemini from a Flutter Android app through Firebase AI Logic (firebase_ai 5.x) with App Check, with no API key in the app and no backend. Covers Firebase console setup without Android Studio, App Check debug and Play Integrity providers, structured JSON output with Schema, pinned model codes, timeouts, a daily request cap, failure-to-null fallback, response validation, prompt-injection-safe document prompts, privacy-minimal inputs, interaction logging, and testing with fakes. Use this whenever you touch Alalay's AI layer (GeminiService, AiService, AiJsonValidator, prompts.dart, app_config AI values, Firebase or App Check initialization in main.dart), start Alalay phase 3, debug a Gemini or App Check error, or add any online AI feature to a Flutter app, even if the user just says "hook up the chatbot to Gemini" or "the AI call fails in release".
---

# Gemini through Firebase AI Logic

Alalay uses Gemini as a **text-only helper that never acts**. It turns a spoken sentence into
a validated intent, answers a question from scanned text, and phrases a few short replies.
Everything else is on-device. Firebase is used **only** as the AI gateway: no Auth, Firestore,
Storage or FCM. That keeps the study's promise that no personal data is stored in the cloud.

This skill targets the pinned **firebase_ai 5.2.0, firebase_app_check 0.5.2 and
firebase_core 5.2.0**. The brief and many tutorials show an older API, so check against the
notes below.

## API differences from the brief (verified against the 5.2.0 source)

- `FirebaseAI.googleAI()` **has no `appCheck:` parameter** any more. It picks up App Check from
  the Firebase app automatically once `FirebaseAppCheck.instance.activate(...)` has run. Pass
  `useLimitedUseAppCheckTokens: true` for replay protection, which the Product Recommendation
  asks for.
- `GenerationConfig.temperature` is **`@Deprecated` and ignored for Gemini 3.x models**. Passing
  it produces a `flutter analyze` deprecation warning, which breaks NF-14 (zero analyze
  issues), and changes nothing. Do not pass it with a 3.x model. `AppConfig.aiTemperature`
  then has no effect. Tell the user, because Chapter III promises "temperature 0". The honest
  wording is that determinism comes from the pinned model code, the response schema, a fixed
  `promptVersion` and validation of every field. Remove the constant only after the user agrees.
- `candidateCount` is also deprecated. Use `ThinkingConfig.withThinkingLevel(...)` (Gemini 3.x)
  rather than `withThinkingBudget` (2.5 and earlier) to keep latency low. Start with
  `ThinkingLevel.minimal`. If the model rejects that level, use `low`.

## One-time setup (Windows, no Android Studio)

Give the user these as manual steps. You cannot do them yourself.

1. In the Firebase console, create a project (or reuse one), then go to **AI Logic → Get
   started → Gemini Developer API**. For the pilot, upgrade to the paid tier (Blaze). The
   PRD's risk table says free-tier data may be used by Google.
2. Add an Android app with package **`com.alalayai.alalay`**. Download `google-services.json`
   to `android/app/`. It is already gitignored and must never be committed.
3. Add the Google services Gradle plugin. In `android/settings.gradle.kts` under `plugins {}`,
   add `id("com.google.gms.google-services") version "<current>" apply false`. In
   `android/app/build.gradle.kts`, add `id("com.google.gms.google-services")`. Look up the
   current plugin version rather than guessing. This avoids needing `flutterfire` and Node.js.
4. **App Check → Apps → Android → Play Integrity.** Register the SHA-256 of the signing key:
   ```powershell
   cd android; .\gradlew signingReport; cd ..
   ```
5. **Debug token** for development phones. Run a debug build, then:
   ```powershell
   adb logcat | Select-String "DebugAppCheckProvider"
   ```
   Copy the token into App Check → Manage debug tokens.
6. Once calls work, turn on **Enforce** for AI Logic in App Check. Before enforcement, any
   client can use the quota.
7. In the Google Cloud console, set a **budget alert** (for example US$5 and US$10; NF-15) and
   a per-day quota on the Generative Language API.

**Distribution caveat (PRD open question).** Play Integrity attests apps installed from Google
Play. The internal testing track counts. A sideloaded release APK is likely to fail App Check
once enforcement is on, and every AI call then fails, falling back to offline rules. If the
group chooses direct APK installation, they must either register a debug token per pilot phone
and ship that build, or leave AI Logic unenforced. Both weaken the protection. Raise this with
the user before the pilot instead of discovering it on a respondent's phone.

## Initialization (main.dart)

```dart
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

await Firebase.initializeApp();                     // reads google-services.json
await FirebaseAppCheck.instance.activate(
  providerAndroid: kReleaseMode
      ? const AndroidPlayIntegrityProvider()
      : const AndroidDebugProvider(),
);
```

Wrap both calls in `try/catch`. If Firebase fails to start (no `google-services.json`, or no
network on first launch), the app must still start and work offline. In that case, inject an
`AiService` that always returns null. Order in `main.dart`: database → settings → Firebase and
App Check → notifications → `runApp`.

## Service design (MVC)

- `lib/services/ai/ai_service.dart` holds an **abstract** `AiService`, one of the five
  abstractions the brief allows, with one method per call. Every method returns **null on any
  failure**, so the controller has exactly one fallback path to the offline rules.
- `lib/services/ai/gemini_service.dart` implements it and builds three `GenerativeModel`s once,
  one per call, each with its own system instruction and schema.
- `lib/services/ai/ai_json_validator.dart` turns JSON into a `ParsedIntent` or a document answer,
  or rejects it.
- `lib/config/prompts.dart` holds the system instructions and `Schema`s. Bump
  `AppConfig.promptVersion` whenever any of them changes.
- `lib/config/app_config.dart` holds `geminiModel`, `aiTimeout` (8 s), `dailyAiRequestCap` (60)
  and `chatContextTurns` (3).
- A repository (for example `AiInteractionRepository`) writes `ai_interactions`, and the service
  gets it by constructor injection. Count today's `path = 'ai'` rows to enforce the daily cap, so
  restarting the app does not reset it.

`references/prompt-contracts.md` has the three schemas, draft system instructions, the
injection-safe document wrapper and the validator rules.

## Every call follows the same shape

```dart
Future<ParsedIntent?> extractIntent(IntentRequest req) async {
  if (await _log.aiCallsToday() >= AppConfig.dailyAiRequestCap) return null;
  final sw = Stopwatch()..start();
  try {
    final res = await _intentModel
        .generateContent([Content.text(Prompts.intentUserTurn(req))])
        .timeout(AppConfig.aiTimeout);
    final parsed = AiJsonValidator.intent(res.text, now: req.now); // throws on bad output
    await _log.record(task: AiTask.intent, path: AiPath.ai, intent: parsed.intent,
        latencyMs: sw.elapsedMilliseconds, success: true,
        content: _testMode ? req.transcript : null);
    return parsed;
  } catch (e, st) {          // TimeoutException, FirebaseAIException, FormatException, ...
    AppLogger.error('AI intent failed', e, st);
    await _log.record(task: AiTask.intent, path: AiPath.ai, latencyMs: sw.elapsedMilliseconds,
        success: false);
    return null;
  }
}
```

- Decide whether the phone is online **by trying with the timeout**, as the recommendation says.
  Do not trust a connectivity check, and do not add `connectivity_plus`.
- Do not retry inside the 8 s budget. NF-02 targets 5 s typical, and the offline fallback is the
  retry.
- While waiting, the controller says `ReplyTemplates.waitAMoment` and shows a progress cue.
- SafetyRules has already run before any of this (see `alalay-safety-and-voice`). The AI is the
  second layer, never the first.

## Privacy: what may be sent (CC-06, NF-10)

| Call | Sent | Never sent |
|---|---|---|
| Intent | transcript, last 3 turns, current date and time with offset | memory store, family phone, participant code |
| Document | OCR text (delimited), the question | the photo, other documents |
| Reply phrasing | only the records retrieved for this answer | anything else |

Never send images or audio, even though Gemini accepts them. Basahin's OCR stays on-device.

## Pinning the model

`AppConfig.geminiModel` must be an **exact stable code** from
https://ai.google.dev/gemini-api/docs/models. Never use a `-latest` alias or a `-preview` model,
because they change without notice and break reproducibility. Keep the existing `TODO(team)`
until the user confirms the code. If a different model is needed for one call (the upgrade path
is Flash-Lite → Flash for that call only), add a second constant rather than changing the
shared one, and record both codes and the `promptVersion` for the thesis.

## Testing

- Unit tests never touch the network. Use a `FakeAi implements AiService` in
  `test/helpers/fakes.dart` that returns queued results or null.
- `AiJsonValidator` gets the heaviest tests: unknown intent, missing required fields, invalid or
  past dates for reminders, a medicine name containing a dose, extra fields, non-JSON text,
  markdown-fenced JSON, and a `quotedLine` that is not in the OCR text.
- Controller tests cover the fallback: the AI returns null, then the offline parser answers,
  then `ReplyTemplates.needInternet` if no rule matches.
- RE-03 (the scripted command test) runs the same pipeline online on the phone and logs path
  (ai or rules), intent, entities and latency. That is the real accuracy measurement.
