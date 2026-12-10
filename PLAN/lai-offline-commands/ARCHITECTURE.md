# Lai Offline Command Engine: architecture

| | |
|---|---|
| **Last updated** | 2026-12-11 |

## Components

| Layer | Class | File | New / existing | Responsibility |
|---|---|---|---|---|
| Model | `AppCommandIntent`, `CommandConfidence`, `CommandContextSubject`, `OfflineCommandMatch`, `CommandContext` | `lib/models/offline_command.dart` | New | Pure Dart value types for offline command intents, confidence tiers, follow-up context, and match results |
| Model | `AppScreen` | `lib/models/parsed_intent.dart` | Existing (edit) | Add `AppScreen.settings` for `/settings` route |
| Model | `AppSettings` | `lib/models/app_settings.dart` | Existing (edit) | Add `wakeWordEnabled` (default `false`), `volumePresets`, and `toMap`/`fromMap`/`copyWith` |
| Service (DB) | `Schema` | `lib/services/database/schema.dart` | Existing (edit) | Bump `version` 11 → 12; add `settings.wake_word_enabled` |
| Service (NLP) | `TextMatcher` | `lib/services/nlp/text_matcher.dart` | Existing (reuse) | Accent stripping, stop-words, Filipino phonetic normalization, Levenshtein fuzzy matching |
| Service (NLP) | `OfflineCommandDictionary` | `lib/services/nlp/offline_command_dictionary.dart` | New | Comprehensive Filipino, English, and Taglish trigger phrases, action/target synonyms, negation/question/ambiguity markers, and wake-word patterns |
| Service (NLP) | `OfflineCommandEngine` | `lib/services/nlp/offline_command_engine.dart` | New | Reusable offline pipeline: wake-word stripping, normalization via `TextMatcher`, negation/question/ambiguity guards, multi-signal scoring (phrase + token/synonym overlap + fuzzy), confidence evaluation, and follow-up context resolution |
| Service | `WakeWordService`, `SpeechWakeWordService` | `lib/services/wake_word_service.dart` | New | Abstract wake-word interface + local on-device `SpeechRecognizer` implementation (`onDevice: true`), with pause/resume for TTS and active STT |
| Controller | `LocalCommandRegistry` | `lib/controllers/local_command_registry.dart` | New | Centralized registry mapping every `AppCommandIntent` to real `SettingsController` / navigation actions and returning Filipino `ReplyTemplates` confirmations |
| Controller | `SettingsController` | `lib/controllers/settings_controller.dart` | Existing (edit) | Add `stepTextSize`, `resetTextSize`, `stepVolume`, `resetVolume`, `stepSpeechRate`, `resetSpeechRate`, and `setWakeWordEnabled` |
| Controller | `ProfileController` | `lib/controllers/profile_controller.dart` | Existing (edit) | Expose `setWakeWordEnabled` for Settings UI |
| Controller | `LaiController` | `lib/controllers/lai_controller.dart` | Existing (edit) | Run `OfflineCommandEngine` before Gemini (after `SafetyRules` & `LocalQuestions`); execute via `LocalCommandRegistry`; maintain `CommandContext`; expose `backRequest` and `wakeWordActive`; coordinate wake-word pause/resume with TTS & STT |
| View | `LaiBubbleOverlay` | `lib/views/widgets/lai_bubble_overlay.dart` | Existing (edit) | Handle `AppScreen.settings`, `AppScreen.lai`, popping routes back to tabs, `backRequest` (`NAVIGATE_BACK`), and lifecycle pause/resume of wake-word monitoring |
| View | `SettingsScreen` | `lib/views/screens/settings/settings_screen.dart` | Existing (edit) | Add "Pakinggan ang 'Lai'" wake-word switch row |

## Main flow

```mermaid
sequenceDiagram
    actor Senior
    participant WakeWord as WakeWordService
    participant Overlay as LaiBubbleOverlay
    participant Lai as LaiController
    participant Engine as OfflineCommandEngine
    participant Registry as LocalCommandRegistry
    participant Settings as SettingsController

    Senior->>WakeWord: "Lai, pakilakihan ang text"
    WakeWord->>Lai: onWakeWord(remainder: "pakilakihan ang text")
    Lai->>Lai: SafetyRules.check() -> none
    Lai->>Engine: evaluate(text, context)
    Engine-->>Lai: OfflineCommandMatch(increaseTextSize, high)
    Lai->>Registry: execute(match)
    Registry->>Settings: stepTextSize(+1)
    Settings-->>Registry: changed / atMax
    Registry-->>Lai: reply (ReplyTemplates)
    Lai->>Lai: update CommandContext(textSize)
    Lai-->>Overlay: say(reply) [caption + vibration + offline TTS]
```

## State

- `LaiController`:
  - `CommandContext? _commandContext` — remembers last command subject (`textSize`, `ttsVolume`, `ttsSpeed`, `navigation`), last intent, last direction, and timestamp (expires after idle window or on unrelated intent).
  - `AppScreen? _screenRequest` — screen to open (now includes `settings` and `lai`).
  - `bool _backRequest` — true when `NAVIGATE_BACK` ("Balik tayo") is triggered; cleared by `LaiBubbleOverlay` after popping or switching back to previous tab.
  - `bool _wakeWordMonitoring` — whether `WakeWordService` is currently active.
- `ShellController`:
  - `AppTab? _previousTab` — tracks last tab before a switch so "Balik tayo" can return to the previous tab when already on `MainShell`.

## DI wiring (`lib/app.dart`)

- **Services:**
  - `Provider<OfflineCommandEngine>(create: (c) => OfflineCommandEngine(c.read<TextMatcher>()))`
  - `Provider<WakeWordService>(create: (c) => wakeWord ?? SpeechWakeWordService(c.read<SpeechService>()))` (optional `wakeWord` param on `AlalayApp` for test fakes)
- **Controllers:**
  - `LaiController` receives `commandEngine: c.read<OfflineCommandEngine>()`, `wakeWord: c.read<WakeWordService>()`, `shell: c.read<ShellController>()`.
  - `LocalCommandRegistry` is instantiated with `SettingsController` and navigation callbacks inside `LaiController` (no circular provider dependencies).

## Navigation

- `AppScreen.settings` maps to `AppRoutes.settings` (`/settings`).
- `AppScreen.lai` (used by both `NAVIGATE_LAI` and `NAVIGATE_MAGSALITA`) pops any pushed routes back to `MainShell` (`popUntil((r) => r.isFirst)`) and selects `AppTab.lai`.
- Switching to any tab (`home`, `library`, `lai`, `features`, `profile`) from a pushed route pops back to `MainShell` first so the tab is actually visible.
- `NAVIGATE_BACK` pops the top route if `navigatorKey.currentState?.canPop() == true`, otherwise switches to `ShellController.previousTab` if available.

## External / platform integration

- Uses existing `speech_to_text: 7.5.0` (`onDevice: true`) and `flutter_tts: 4.2.5`.
- Uses existing `RECORD_AUDIO` permission in `AndroidManifest.xml`; no new permissions.
- `WakeWordService` is abstracted so the on-device `SpeechRecognizer` backend can be swapped for Sherpa-ONNX or Vosk if real-phone testing shows mic beeps on restart, frequent misses, or battery drain.
- **Privacy (CC-06, NF-09):** No audio is saved or uploaded; wake-word monitoring runs strictly with `onDevice: true`; local commands never send transcripts to Gemini.

## Decisions

- Keep `OfflineCommandEngine` in `lib/services/nlp/` (pure Dart, depends only on `TextMatcher`, `OfflineCommandDictionary`, and `lib/models/offline_command.dart`) so it complies strictly with `mvc_imports_test.dart`.
- Place `LocalCommandRegistry` in `lib/controllers/` because it invokes `SettingsController` methods (services cannot import controllers).
- Keep `SafetyRules` first in `LaiController._handle()` so urgent and medical safety guards can never be bypassed by a command match.
