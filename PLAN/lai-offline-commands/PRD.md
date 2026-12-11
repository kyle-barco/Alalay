# Lai Offline Command Engine: PRD

| | |
|---|---|
| **Status** | Approved |
| **Tier** | L + data |
| **PRD IDs** | CH-01, CH-02, CH-06, CH-10, CH-12, HO-01, SE-01, SU-03, SU-08, CC-01, CC-02, CC-06, CC-07, NF-01, NF-06, NF-07, NF-08, NF-09, NF-13, NF-14 |
| **Sprint / phase** | Phase 5 (offline coverage & integration; extends Phase 3 Lai) |
| **Code name** | `lai-offline-commands` |
| **Last updated** | 2026-12-11 |

## Overview

Make Lai a reliable offline-first voice and text command assistant for Alalay before expanding online AI capabilities. Seniors can wake Lai by saying "Lai", speak or type natural Filipino, English, or Taglish commands to navigate Alalay screens and adjust comfort settings (theme, text size, TTS volume, TTS speed), and issue short follow-up commands ("Lakihan mo pa", "Isa pa", "Balik tayo") — all without Gemini or internet access.

## Problem

Today, Lai's offline parser ([offline_intent_parser.dart](../../lib/services/nlp/offline_intent_parser.dart)) only handles basic regex-based navigation (`buksan ang ...`), cannot adjust any app settings, does not reuse [text_matcher.dart](../../lib/services/nlp/text_matcher.dart) for fuzzy/phonetic matching, lacks confidence scoring to distinguish commands from questions or negations, has no follow-up command context, has no wake-word activation, and sends every non-`LocalQuestions` utterance to Gemini first when online.

## Goals

- Execute all supported navigation and settings commands locally in airplane mode within 2 s (CC-07, NF-01, NF-08).
- Understand natural Filipino, English, and Taglish variations, synonyms, word orders, and STT mishearings without exact-sentence matching by reusing `TextMatcher`.
- Prevent accidental setting/navigation changes on questions, negations, or ambiguous speech through confidence tiering (high / medium / low).
- Support short conversational follow-ups ("Lakihan mo pa", "Isa pa", "Balik tayo") consistently across spoken and typed input (CH-06 extended offline).
- Provide local, privacy-preserving wake-word activation ("Lai", "Hey Lai", "Hello Lai") with one-utterance commands ("Lai, pumunta ka sa Paalala") and on-device STT where supported (CC-06, NF-09).
- Keep local app-control commands strictly local-first even when online AI is enabled; expand online AI only after offline command acceptance tests pass.

## Users

- **Senior (primary):** controls Alalay navigation and comfort settings hands-free or by typing, online or offline.
- **Helper:** may enable/disable wake-word monitoring in Settings and verify offline speech pack availability.
- **Researcher:** tests offline command accuracy across Filipino, English, and Taglish prompts.

## User stories

- As a senior, I can say or type natural Filipino, English, or Taglish commands to open Home, Paalala, Sanayin, Magsalita/Lai, or Settings without internet, so I do not have to hunt through menus (CC-07, HO-01).
- As a senior, I can ask Lai to switch between Light and Dark mode, make text bigger/smaller/normal, or adjust Lai's voice volume and speed without internet, and have those preferences saved across restarts (SE-01, SU-03, CC-07).
- As a senior, if I ask a question about a setting ("Ano ang ibig sabihin ng Light Mode?") or say a negation ("Huwag mong lakihan ang text"), Lai does not change my settings, and if my request is unclear ("Hindi ko makita nang maayos"), Lai asks what I want instead of guessing (CC-02).
- As a senior, I can say short follow-ups like "Lakihan mo pa", "Isa pa", or "Balik tayo", so I can fine-tune settings or go back naturally (CH-06).
- As a senior, I can say "Lai" (or "Lai, pumunta ka sa Paalala") to activate listening offline without tapping the screen, and I can turn wake-word monitoring on or off in Settings (CH-01, CC-06).

## Functional requirements

| ID | Summary | Priority |
|---|---|---|
| CC-01 | Every spoken command confirmation, clarification, or error shows a caption and vibrates | Must |
| CC-02 | All spoken replies use "po", at most 3 sentences, and support "Mas mabagal" | Must |
| CC-06 | No audio is saved; wake-word and offline STT never stream microphone audio to external APIs | Must |
| CC-07 | All supported navigation, settings, and follow-up commands work in airplane mode | Must |
| CH-01 | Push-to-talk and wake-word activation listen until a short silence | Must |
| CH-02 | Show "Narinig ko po: ..." before acting | Must |
| CH-06 | Follow-up commands resolve against recent command context (extended to work offline) | Should |
| CH-12 | Preserve all existing offline memory/recall/home-check/medicine-log phrases | Must |
| HO-01 | Magsalita and Lai navigation both reach the Lai voice/chat tab | Must |
| SE-01 | Text size, voice speed, theme mode, and TTS volume can be adjusted at any time and persist | Must |
| SU-03 | Volume and speech rate changes apply immediately to every spoken reply | Must |
| SU-08 | Detect and report when the offline Filipino speech pack is unavailable | Should |
| FR-1 | **Offline command engine:** Reusable local NLP pipeline using `TextMatcher` (normalization, Filipino phonetic normalization, synonym/phrase dictionaries, keyword overlap, fuzzy matching) producing intent, parameters, and confidence (high / medium / low) | Must |
| FR-2 | **Centralized local command registry:** Maps 17 supported intents (`NAVIGATE_HOME`, `NAVIGATE_PAALALA`, `NAVIGATE_SANAYIN`, `NAVIGATE_MAGSALITA`, `NAVIGATE_LAI`, `NAVIGATE_SETTINGS`, `SET_LIGHT_MODE`, `SET_DARK_MODE`, `INCREASE_TEXT_SIZE`, `DECREASE_TEXT_SIZE`, `RESET_TEXT_SIZE`, `INCREASE_TTS_VOLUME`, `DECREASE_TTS_VOLUME`, `RESET_TTS_VOLUME`, `INCREASE_TTS_SPEED`, `DECREASE_TTS_SPEED`, `RESET_TTS_SPEED`) plus `NAVIGATE_BACK` to real controller/navigation actions | Must |
| FR-3 | **Confidence-based execution:** High confidence executes action; medium confidence asks a clarifying question; low confidence falls through to normal conversation / `pakiulit`. Negations, questions about settings, and unrelated mentions never trigger actions | Must |
| FR-4 | **Follow-up context:** Track the most recent command subject (text size, volume, speed, navigation) to resolve short follow-ups ("Lakihan mo pa", "Isa pa", "Mas mabagal pa", "Balik tayo") without letting stale context override a new unrelated command | Must |
| FR-5 | **Offline wake-word & STT flow:** Local wake-word detection ("Lai", "Hey Lai", "Hello Lai"), single-utterance stripping ("Lai, pumunta ka sa Paalala"), on-device STT preference with clear fallback when offline Filipino pack is missing, TTS-playback mute coordination, single active listening session, and a persisted Settings toggle (`wake_word_enabled`, Schema v12) | Must |
| FR-6 | **Local-first priority over online AI:** High-confidence local commands execute locally without calling Gemini; online AI is only expanded after offline acceptance tests pass and shares the same registered actions | Must |

## Non-functional requirements

- **NF-01:** End of speech to start of spoken reply ≤ 2 s using offline command rules.
- **NF-06 / NF-07:** Any new Settings toggle (wake-word monitoring) meets ≥ 64 dp touch target height and does not overflow at 2.2× text scale on 360×740.
- **NF-08:** All 17+ local commands work with internet completely disabled.
- **NF-09:** All settings (including `wake_word_enabled`) persist locally in encrypted SQLite; no audio is stored.
- **NF-13:** Filipino with "po" by default; English supported.
- **NF-14:** Strict MVC enforced by `test/architecture/mvc_imports_test.dart`; zero `flutter analyze` issues; unit, controller, and widget tests.

## Scope

**In:**
- Phase 1: Offline command engine (intent enum, trigger/synonym dictionary, `TextMatcher`-based pipeline, negation/question/ambiguity guards, confidence scoring, centralized action registry).
- Phase 2: Real wiring to navigation (`ShellController`, `AppRoutes`, `LaiBubbleOverlay`) and settings (`SettingsController`, `AppSettings`, SQLCipher persistence) for theme, text size, TTS volume, and TTS speech speed.
- Phase 3: Local wake-word monitoring (`WakeWordService`), single-utterance wake-word stripping, on-device STT integration (`SpeechService`), microphone/TTS arbitration, and Settings toggle (Schema v12).
- Phase 4: Follow-up command context tracking, reference resolution, ambiguity clarification, and context expiration/reset.
- Phase 5: Online AI integration refinement (local-first routing, shared action registry, graceful online/offline transition) — **gated on Phases 1–4 passing all offline tests**.

**Out:**
- Physical Android system brightness or hardware media volume control (theme mode and `flutter_tts` volume only).
- Cloud wake-word detection or continuous audio streaming/recording (PRD §12 / CC-06).
- Unsupported TTS controls beyond what `flutter_tts` already supports (rate, volume, pitch).
- iOS support, user accounts, cloud sync, medical advice, or dose handling (PRD §12).

## Dependencies and constraints

- **Existing packages (`pubspec.yaml`):** `speech_to_text: 7.5.0`, `flutter_tts: 4.2.5`, `permission_handler: 13.0.2`, `provider: 6.1.5+1`, `sqflite_sqlcipher: 3.4.1`. Per CLAUDE.md, prefer installed packages and do not add dependencies unnecessarily.
- **Android permissions:** `RECORD_AUDIO` is already declared in `AndroidManifest.xml` and requested via `PermissionService`. No new dangerous permissions required.
- **Strict MVC:** Pure NLP engine & command matcher in `lib/services/nlp/`; models in `lib/models/`; wake-word service in `lib/services/`; action execution in controllers (`LaiController`, `SettingsController`, `ShellController`); navigation execution in `LaiBubbleOverlay` (views only).
- **Safety first:** `SafetyRules` (CH-11 urgent, CC-05 medical refusal) MUST continue to run before the offline command engine on every utterance.

## Technical considerations

- Reuse [text_matcher.dart](../../lib/services/nlp/text_matcher.dart) (normalization, `phoneticNormalize`, `wordsMatch`, `keywordRecall`, `levenshtein`).
- Reuse [speech_service.dart](../../lib/services/speech_service.dart) (`onDevice: true`, `hasFilipinoLocale()`, `SpeechResult.languageUnavailable`).
- Reuse [tts_service.dart](../../lib/services/tts_service.dart) (`applySettings`, `setVolume`, `setSpeechRate`, `speak`).
- Reuse [settings_controller.dart](../../lib/controllers/settings_controller.dart) and [app_settings.dart](../../lib/models/app_settings.dart) (`textPresets`, `speechRatePresets`, `volume`, `themeMode`).
- Reuse [lai_controller.dart](../../lib/controllers/lai_controller.dart), [shell_controller.dart](../../lib/controllers/shell_controller.dart), and [lai_bubble_overlay.dart](../../lib/views/widgets/lai_bubble_overlay.dart).
- Update [schema.dart](../../lib/services/database/schema.dart) to v12 (`settings.wake_word_enabled`).

## Assumptions

All assumptions confirmed by the user on 2026-12-11 (recorded as decisions in [AI_HANDOFF.md](AI_HANDOFF.md)):

- **Magsalita vs. Lai navigation:** In Alalay, "Magsalita" on Home opens `AppTab.lai` (`HO-01`; `LaiScreen` does not auto-listen on open). Both `NAVIGATE_MAGSALITA` and `NAVIGATE_LAI` open `AppTab.lai` (popping any pushed route on top of `MainShell`). `NAVIGATE_SETTINGS` opens `AppRoutes.settings` (`/settings`).
- **Step sizes for adjustments:**
  - Text size steps through `AppSettings.textPresets` (`0.85 → 1.0 → 1.4`) to stay in sync with Settings; `RESET_TEXT_SIZE` returns to `1.0`. When already at the largest or smallest size, Lai says so politely in Filipino with "po".
  - TTS speech speed steps through `AppSettings.speechRatePresets` (`0.3 → 0.45 → 0.6`); `RESET_TTS_SPEED` returns to `0.45`.
  - TTS volume steps in `0.2` increments between `0.2` and `1.0` (`[0.2, 0.4, 0.6, 0.8, 1.0]`); `RESET_TTS_VOLUME` returns to `1.0`.
- **Offline wake-word engine (behind `WakeWordService` interface):** Phase 3 implements foreground wake-word monitoring via Android's on-device `SpeechRecognizer` (`onDevice: true`, zero new native packages), behind an abstract `WakeWordService` interface so the engine is swappable. Default `wake_word_enabled` is `false`. **Exit criterion:** re-evaluate Sherpa-ONNX or Vosk if real-phone testing shows mic beeps on restart, frequent misses, or noticeable battery drain.
- **Immediate execution for settings & navigation:** Reversible navigation and comfort setting changes execute immediately on high confidence without an "Oo/Hindi" repeat-back, announcing the change in Filipino with "po" (CC-01, CC-02).

## Open questions

None (all 4 resolved on 2026-12-11).
