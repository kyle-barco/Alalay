# Custom human voice: AI handoff

| | |
|---|---|
| **Feature status** | In Progress |
| **Current phase** | Phase 3: only task 3.6 is left, and it waits for the adviser, like phase 1 tasks 1.3 and 1.4 |
| **Last session** | 2026-12-23 |

## Context
Replaces the phone's text-to-speech with one consenting team member's voice: recordings for fixed sentences, an on-phone model for the rest. Start with [PRD.md](PRD.md) and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md), [ARCHITECTURE.md](ARCHITECTURE.md), [RECORDING_SCRIPT.md](RECORDING_SCRIPT.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`; for phase 4 also `flutter-android-reminders`

## Progress
- **Done:** codebase audit; documents; script of 452 lines (422 played in the app), checked against the source text.
- **Done (phase 1):** 1.1, 1.2, 1.5, with tests in `paalala_controller_test.dart` ("suggested reminder"), `pakinggan_controller_test.dart` and `reply_templates_test.dart`.
- **Done (phase 3):** 3.1–3.5, 3.7 and 3.8, with tests in `test/services/voice/`, `test/services/nlp/` and `recording_script_test.dart`. The app uses `RecordedVoiceTtsService`; `manifest.json` lists one test clip, `listening_sample` (S1-07); the phone voice still says everything else.
- **In progress (2.1):** S1-07 is a temporary clip copied unprocessed from a phone M4A (not trimmed, loudness not matched). Replace it from a WAV master. S3-10, S5-02, S8-06 and the listening check with two seniors remain.
- **Remaining:** 0.3, 1.3, 1.4, phase 2, 3.6, phases 4 to 6.

## Next recommended action
Ask for the adviser's answers (PRD questions 1 and 2) to finish phase 1 and task 3.6. Then record the other three test clips and a WAV master of S1-07 (task 2.1).

## Decisions
- 2026-12-23 (user): free text is spoken by his voice model on the phone; the phone voice is only the last resort.
- 2026-12-23 (user): hide Tono; speed and volume stay. The adviser still has to agree.
- 2026-12-23 (user): numbers in Spanish-derived Filipino.
- 2026-12-23 (user): add notification sounds and a spoken consent.
- 2026-12-23 (user): PRD.md and ACCEPTANCE_CRITERIA.md approved.
- 2026-12-23: `permissionDenied` reworded, because Lai, Library, Basahin and Pakinggan have no "Buksan ang Settings" button. Script line S2-07 changed to match.
- 2026-12-23 (user): two lines added, S8-167 "Kahapon ng" and S8-168 "Noong", so recall of medicine taken yesterday or 2–3 days ago can be recorded speech.
- 2026-12-23: recordings and model are never mixed inside one sentence, because the change is easy to hear.
- 2026-12-23: days, months, hours and numbers are read with a level voice. In every template except `dateOffer` more words follow them, and there another sentence follows.

## Blockers and open questions
PRD.md questions 1–3. None of them blocks the recording of sessions 2–8, once the voice consent is signed. S8-54 waits for question 3.

## Known issues
- Not verified: whether an iPhone has a Filipino system voice, and `sherpa_onnx` on iOS or on the Galaxy A12.
- `check_replies.py` reports four failures that were there before this feature: `confirmMedicine` (two fragments), `nextReminder` (a fragment) and the English `stillThere`. The Definition of Done needs these resolved.
- `graphify update .` refused to overwrite the graph on 2026-12-23 because three saved nodes would be lost. It was not forced.
- Texts changed after recording need that line recorded again. Freeze `ReplyTemplates` while he records; `recording_script_test.dart` fails when a fixed text changes.
- When `setupListening` changes (task 1.3), remove it from the `waiting` list in that test.

## Files touched
`PLAN/custom-voice/*`, `PLAN/README.md` (index row), `lib/utils/reply_templates.dart`, `lib/controllers/{paalala,pakinggan,sanayin,library}_controller.dart` and their tests, `lib/services/voice/*` and tests, `lib/app.dart`, `pubspec.yaml`, `assets/voice/manifest.json`, `test/utils/reply_templates_test.dart`, `lib/services/nlp/{filipino_number_reader,voice_planner}.dart` and their tests, `test/helpers/recording_script.dart`, `test/utils/recording_script_test.dart`.

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```
