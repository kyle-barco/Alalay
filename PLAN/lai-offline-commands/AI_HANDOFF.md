# Lai Offline Command Engine: AI handoff

| | |
|---|---|
| **Feature status** | In Progress |
| **Current phase** | Phase 1: Offline command engine |
| **Last session** | 2026-12-11 |

## Context

Builds an offline-first Filipino/English/Taglish command engine for Lai covering 17+ navigation and comfort-setting intents, confidence-based safety guards, conversational follow-up context, local wake-word activation, and local-first routing over Gemini. See [PRD.md](PRD.md), [ARCHITECTURE.md](ARCHITECTURE.md), [DATA_MODEL.md](DATA_MODEL.md), and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding

- [CLAUDE.md](../../CLAUDE.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`
- [text_matcher.dart](../../lib/services/nlp/text_matcher.dart), [lai_controller.dart](../../lib/controllers/lai_controller.dart), [settings_controller.dart](../../lib/controllers/settings_controller.dart)

## Progress

- **Done:** Discovery, PRD & Acceptance Criteria approved, Architecture, Data Model, and Implementation Plan written.
- **In progress:** Phase 1 (Offline command engine).
- **Remaining:** Phases 1–5 + phone check.

## Next recommended action

Start Phase 1 task 1.1: create `lib/models/offline_command.dart`, `lib/services/nlp/offline_command_dictionary.dart`, `lib/services/nlp/offline_command_engine.dart`, and unit tests.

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

## Validation

```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```
