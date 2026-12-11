# Lai Offline Command Engine: AI handoff

| | |
|---|---|
| **Feature status** | In Progress (Phases 1, 2, 4, 5 done; Phase 3 wake-word & phone check remaining) |
| **Current phase** | Phase 3: Offline wake-word and STT |
| **Last session** | 2026-12-11 |

## Context

Builds an offline-first Filipino/English/Taglish command engine for Lai covering 17+ navigation and comfort-setting intents, confidence-based safety guards, conversational follow-up context, local wake-word activation, and local-first routing over Gemini. See [PRD.md](PRD.md), [ARCHITECTURE.md](ARCHITECTURE.md), [DATA_MODEL.md](DATA_MODEL.md), and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding

- [CLAUDE.md](../../CLAUDE.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`
- [text_matcher.dart](../../lib/services/nlp/text_matcher.dart), [lai_controller.dart](../../lib/controllers/lai_controller.dart), [settings_controller.dart](../../lib/controllers/settings_controller.dart)

## Progress

- **Done:**
  - Discovery, PRD & Acceptance Criteria approved, Architecture, Data Model, and Implementation Plan written.
  - **Phase 1:** `OfflineCommandEngine`, `OfflineCommandDictionary`, `offline_command.dart`, and engine unit tests (fixed hyphen normalization, opposite-pair fuzzy collisions for `light`/`night` and `increase`/`decrease`, `removeVerbs` polarity, and `mabasa`/`read` text targets).
  - **Phase 2:** `LocalCommandRegistry` wired into `LaiController`, `SettingsController` step/reset helpers (`textSize`, `volume`, `speechRate`) + `AppSettings.volumePresets`, `AppScreen.settings`, `ShellController.previousTab`, `LaiBubbleOverlay` route/tab/back handling, `ReplyTemplates` Filipino confirmations, and `app.dart` DI wiring.
  - **Phase 4:** `CommandContext` maintained in `LaiController` for follow-ups (`"Isa pa"`, `"Lakihan mo pa"`) and cleared on unrelated turns/new session/forget.
  - **Phase 5:** Local-first execution order in `LaiController._handle()` (SafetyRules → LocalQuestions → OfflineCommandEngine/LocalCommandRegistry → Gemini → OfflineIntentParser) verified for both typed and STT input, online and offline, with zero Gemini calls on local commands.
- **Remaining:**
  - **Phase 3:** Continuous hands-free `WakeWordService` + Schema v12 `wake_word_enabled` toggle in Settings.
  - Real Android device verification (offline STT Filipino pack + live TTS/UI checks).

## Next recommended action

Verify on an Android device (typed + STT, online + airplane mode), then implement Phase 3 (`WakeWordService` + Schema v12 `wake_word_enabled` toggle in Settings) if continuous wake-word monitoring is needed.

## Decisions

- 2026-12-11 (user): Put wake-word monitoring behind an abstract `WakeWordService` interface; start with foreground on-device `SpeechRecognizer` (`onDevice: true`), and **re-evaluate Sherpa-ONNX or Vosk** if real-phone testing shows mic beeps on restart, frequent misses, or battery drain.
- 2026-12-11 (user): Text-size voice adjustments step through the 3 existing Settings presets (`0.85 → 1.0 → 1.4`) to stay in sync; Lai must explicitly inform the senior when already at the largest (or smallest) size.
- 2026-12-11 (user): `wake_word_enabled` defaults to `false` (safer for privacy and battery; opt-in in Settings).
- 2026-12-11 (user): `NAVIGATE_MAGSALITA` opens the Lai tab only (verified `LaiScreen.initState` does not auto-listen on open, matching the Home "Magsalita" button).

## Blockers and open questions

None.

## Known issues

- On-device Filipino STT (`fil-PH`) depends on the Google Speech Services offline Filipino language pack being downloaded on the test device (`SU-08`).

## Files touched

- `PLAN/lai-offline-commands/PRD.md`
- `PLAN/lai-offline-commands/ACCEPTANCE_CRITERIA.md`
- `PLAN/lai-offline-commands/ARCHITECTURE.md`
- `PLAN/lai-offline-commands/DATA_MODEL.md`
- `PLAN/lai-offline-commands/IMPLEMENTATION_PLAN.md`
- `PLAN/lai-offline-commands/AI_HANDOFF.md`
- `PLAN/README.md`
- `lib/models/offline_command.dart`
- `lib/models/parsed_intent.dart`
- `lib/models/app_settings.dart`
- `lib/services/nlp/offline_command_dictionary.dart`
- `lib/services/nlp/offline_command_engine.dart`
- `lib/controllers/settings_controller.dart`
- `lib/controllers/shell_controller.dart`
- `lib/controllers/local_command_registry.dart`
- `lib/controllers/lai_controller.dart`
- `lib/utils/reply_templates.dart`
- `lib/views/widgets/lai_bubble_overlay.dart`
- `lib/app.dart`
- `test/services/nlp/offline_command_engine_test.dart`
- `test/controllers/local_command_registry_test.dart`
- `test/controllers/lai_offline_commands_test.dart`
- `test/controllers/lai_controller_test.dart`

## Validation

```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```
