# Lai Offline Command Engine: implementation plan

| | |
|---|---|
| **Status** | In Progress |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** (approved 2026-12-11) |
| **Last updated** | 2026-12-11 |

## Phase overview

| # | Phase | Status | Depends on | PRD IDs |
|---|---|---|---|---|
| 1 | Offline command engine | Done | none | FR-1, FR-3, CC-07, NF-01, NF-14 |
| 2 | Settings and navigation wiring | Done | 1 | FR-2, HO-01, SE-01, SU-03, CC-01, CC-02, NF-08 |
| 3 | Offline wake-word and STT | Not Started | 2 | FR-5, CH-01, CH-02, CC-06, SU-08, NF-06, NF-07, NF-09 |
| 4 | Contextual follow-up understanding | Done | 2 | FR-4, CH-06, CC-02 |
| 5 | Online AI local-first integration | Done (automated; phone check open) | 1–4 | FR-6, CH-10, CH-12 |

---

## Phase 1: Offline command engine

**Objective:** Build the pure-Dart offline command models, Filipino/English/Taglish synonym & trigger dictionary, and `TextMatcher`-based command engine with confidence scoring and negation/question/ambiguity guards.

**Files:**
- `lib/models/offline_command.dart` (new)
- `lib/services/nlp/offline_command_dictionary.dart` (new)
- `lib/services/nlp/offline_command_engine.dart` (new)
- `test/services/nlp/offline_command_engine_test.dart` (new)

**Tasks:**
- [x] 1.1 Create `lib/models/offline_command.dart` (`AppCommandIntent` with all 17 intents + `navigateBack`, `CommandConfidence`, `CommandContextSubject`, `CommandContext`, `OfflineCommandMatch`).
- [x] 1.2 Create `lib/services/nlp/offline_command_dictionary.dart` with comprehensive Filipino, English, and Taglish phrases, verb/target/modifier synonym groups, negation markers, question/explanation markers, ambiguity triggers, and wake-word prefixes.
- [x] 1.3 Create `lib/services/nlp/offline_command_engine.dart` reusing `TextMatcher` for normalization, phonetic normalization, fuzzy token matching, keyword overlap, confidence evaluation (high / medium / low), and wake-word stripping.
- [x] 1.4 Write thorough unit tests in `test/services/nlp/offline_command_engine_test.dart` covering Filipino, English, Taglish, unseen synonyms, word orders, STT phonetic misrecognitions, negations, setting questions, and ambiguous inputs.

**Architecture notes:** Pure Dart in `lib/models/` and `lib/services/nlp/`. No Flutter widget, repository, or controller imports.

**Tests / validation:**
- [x] `flutter test test/services/nlp/offline_command_engine_test.dart`
- [x] `flutter test test/architecture/`
- [x] `flutter analyze` clean

**Outcome:** Every supported intent, synonym variation, negation, question, and ambiguous input is accurately classified offline with confidence tiers.

---

## Phase 2: Settings and navigation wiring

**Objective:** Connect all 17+ offline intents to real `SettingsController` and navigation actions via `LocalCommandRegistry`, persist changes in SQLCipher, and add Filipino `ReplyTemplates` confirmations.

**Files:**
- `lib/models/parsed_intent.dart` (edit: add `AppScreen.settings`)
- `lib/models/app_settings.dart` (edit: add `volumePresets`, step helpers)
- `lib/controllers/settings_controller.dart` (edit: step/reset methods for text size, volume, speech rate)
- `lib/controllers/shell_controller.dart` (edit: track `previousTab` for `NAVIGATE_BACK`)
- `lib/controllers/local_command_registry.dart` (new)
- `lib/controllers/lai_controller.dart` (edit: wire `OfflineCommandEngine` & `LocalCommandRegistry`, expose `backRequest`)
- `lib/views/widgets/lai_bubble_overlay.dart` (edit: handle `settings`, `lai`, tab pop, and `backRequest`)
- `lib/utils/reply_templates.dart` (edit: polite Filipino confirmations, limit notices, and clarification prompts)
- `lib/app.dart` (edit: provide `OfflineCommandEngine` and wire into `LaiController`)
- `test/controllers/local_command_registry_test.dart` (new)
- `test/controllers/lai_offline_commands_test.dart` (new)

**Tasks:**
- [x] 2.1 Add `AppScreen.settings`, `AppSettings.volumePresets`, and `SettingsController` step/reset helpers (`stepTextSize`, `resetTextSize`, `stepVolume`, `resetVolume`, `stepSpeechRate`, `resetSpeechRate`) returning whether changed or at min/max.
- [x] 2.2 Add `previousTab` tracking in `ShellController` and update `LaiBubbleOverlay` to handle `AppScreen.settings`, `AppScreen.lai`, popping pushed routes when switching tabs, and `backRequest`.
- [x] 2.3 Add `ReplyTemplates` strings (with "po", ≤ 3 sentences) for every command confirmation, at-limit feedback, and ambiguity clarification; verify with `check_replies.py`.
- [x] 2.4 Implement `LocalCommandRegistry` and wire into `LaiController` + `app.dart`.
- [x] 2.5 Write controller and widget tests verifying real settings mutation, SQLite persistence across reload, navigation, typed == spoken parity, and zero AI calls offline.

**Tests / validation:**
- [x] `flutter test test/controllers/local_command_registry_test.dart test/controllers/lai_offline_commands_test.dart`
- [x] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` (all new `cmd*` replies pass)
- [x] `flutter analyze` clean · `flutter test` green

**Outcome:** All 17+ navigation and settings commands execute real app actions offline, persist across restart, and produce identical results for typed and spoken input.

---

## Phase 3: Offline wake-word and STT

**Objective:** Add `WakeWordService` interface + local on-device implementation, single-utterance wake-word handling, on-device STT preference with missing-pack fallback, TTS/mic coordination, and persisted Settings toggle (Schema v12).

**Files:**
- `lib/models/app_settings.dart` (edit: `wakeWordEnabled`, default `false`)
- `lib/services/database/schema.dart` (edit: v11 → v12 `settings.wake_word_enabled`)
- `lib/services/wake_word_service.dart` (new)
- `lib/services/speech_service.dart` (edit: expose on-device preference / offline pack reporting cleanly)
- `lib/controllers/settings_controller.dart` & `lib/controllers/profile_controller.dart` (edit: `setWakeWordEnabled`)
- `lib/controllers/lai_controller.dart` (edit: wake-word lifecycle, TTS mute coordination, single active session, offline STT fallback message)
- `lib/views/widgets/lai_bubble_overlay.dart` (edit: pause wake-word on app background, resume on foreground)
- `lib/views/screens/settings/settings_screen.dart` & `lib/utils/strings_fil.dart` (edit: wake-word switch row)
- `lib/app.dart` (edit: `WakeWordService` DI)
- `test/helpers/fakes.dart` & `test/helpers/pump_app.dart` (edit: `FakeWakeWordService`)
- `test/services/database/schema_migration_test.dart` (edit: v11 → v12 test)
- `test/controllers/wake_word_test.dart` (new)

**Tasks:**
- [ ] 3.1 Add `wakeWordEnabled` to `AppSettings` and Schema v11 → v12 migration + migration test.
- [ ] 3.2 Create `WakeWordService` interface and `SpeechWakeWordService` (strictly `onDevice: true`, pauses on TTS/active STT, prevents duplicate sessions).
- [ ] 3.3 Connect wake-word detection ("Lai", "Hey Lai", "Hello Lai" and combined "Lai, <command>") in `LaiController`, coordinate with `isSpeaking` and `listening`, and surface clear offline-pack-missing reply (`SpeechResult.languageUnavailable`).
- [ ] 3.4 Add wake-word switch to `SettingsScreen` (64 dp target, 2.2× text safe) and wire lifecycle pause/resume in `LaiBubbleOverlay`.
- [ ] 3.5 Write unit, controller, migration, and widget tests.

**Tests / validation:**
- [ ] `flutter test test/services/database/schema_migration_test.dart test/controllers/wake_word_test.dart`
- [ ] `flutter analyze` clean · `flutter test` green

**Outcome:** Local wake-word monitoring activates offline listening or executes combined utterances directly, never triggers on Lai's own TTS, and is toggleable in Settings.

---

## Phase 4: Contextual follow-up understanding

**Objective:** Enable natural short follow-up commands ("Lakihan mo pa", "Isa pa", "Mas mabagal pa", "Balik tayo") using recent command context with safe reset and ambiguity handling.

**Files:**
- `lib/services/nlp/offline_command_engine.dart` (edit: refine follow-up resolution & subject matching)
- `lib/controllers/lai_controller.dart` (edit: context update, expiration, and reset on unrelated intents / new session)
- `test/services/nlp/offline_command_engine_test.dart` (edit: follow-up & stale-context unit tests)
- `test/controllers/lai_offline_commands_test.dart` (edit: multi-turn follow-up controller tests across typed and spoken inputs)

**Tasks:**
- [x] 4.1 Maintain `CommandContext` in `LaiController` after every executed command and clear/expire on unrelated commands, `startNewSession`, `forget`, or idle timeout.
- [x] 4.2 Resolve follow-up expressions ("lakihan mo pa", "hinaan pa", "isa pa", "dagdagan pa", "bawasan pa", "balik tayo") using context, asking for clarification when context is empty or ambiguous.
- [x] 4.3 Verify identical follow-up behavior across typed (`send`) and spoken (`listen`) inputs.

**Tests / validation:**
- [x] `flutter test test/services/nlp/offline_command_engine_test.dart test/controllers/lai_offline_commands_test.dart`
- [x] `flutter analyze` clean · `flutter test` green

**Outcome:** Multi-turn follow-ups work seamlessly offline and never let stale context hijack an unrelated command.

---

## Phase 5: Online AI local-first integration

**Objective:** Ensure local app-control commands always take priority over Gemini when online, while general conversation and complex questions continue to use Gemini seamlessly and fall back cleanly offline.

**Files:**
- `lib/controllers/lai_controller.dart` (edit: local-first order + shared registry for any AI-returned `openScreen`)
- `test/controllers/lai_offline_commands_test.dart` (edit: online-enabled local-priority & fallback tests)

**Tasks:**
- [x] 5.1 Verify high-confidence local commands execute locally even when `onlineAi == true` and Gemini is configured, making zero `ai.extractIntent` calls.
- [x] 5.2 Verify questions about settings ("Ano ang ibig sabihin ng Light Mode?") and general conversation still route to Gemini when online, and fall back gracefully offline.
- [x] 5.3 Run full validation suite (`dart format`, `flutter analyze`, `flutter test`, `check_replies.py`) and update all `PLAN/lai-offline-commands/` docs.

**Tests / validation:**
- [ ] `dart format lib/ test/`
- [ ] `flutter analyze` (No issues found)
- [ ] `flutter test` (all green, including `test/architecture/`)
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py`

**Outcome:** Offline command engine is verified first; online AI complements it without overriding local commands.
