# Custom human voice: acceptance criteria

| | |
|---|---|
| **Status** | Approved (2026-12-23) |
| **Last updated** | 2026-12-23 |

Status: ☐ open · ☑ met · 📱 needs phone check · ⏸ deferred

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence | Status |
|---|---|---|---|---|
| CC-01 | Must | Every spoken output also shows as a caption at the calibrated size and triggers a vibration pattern | | ☐ |
| CC-02 | Must | Every reply uses "po" and has at most three sentences; a "Mas mabagal" button replays it slower | | ☐ |
| CC-06 | Must | No audio file is created; no photo leaves the phone; only the transcript or OCR text needed for the answer is sent to the AI | | ☐ |
| CC-07 | Must | With airplane mode on, reading aloud, core saving and recall phrases, reminders and practice all work | | ☐ |
| SU-03 | Must | The chosen values are saved and used by every spoken reply. **Deviation: speed and volume only; pitch is hidden (adviser to approve)** | | ☐ |
| SU-06 | Must | Setup cannot finish until consent is accepted; consent date and form version are stored | | ☐ |
| SE-01 | Must | Text size, voice speed, pitch, vibration and practice time can be changed at any time. **Deviation: no pitch (adviser to approve)** | | ☐ |
| PA-02 | Must | Full-screen alert with spoken question, caption, screen flash and a vibration pattern per type (medicine and appointment differ) | | ☐ |
| PA-03 | Must | If full-screen alerts are not allowed, a high-priority notification with sound and vibration opens the Paalala screen | | ☐ |
| SA-01 | Must | At the practice time the app asks "Magsanay po tayo sandali?"; "Mamaya na lang" postpones it | | ☐ |
| NF-01 | — | 2 s or less (end of speech to start of spoken reply, using rules) | | ☐ |
| NF-09 | — | Only on the phone, in an encrypted SQLite database; no audio stored | | ☐ |

## Feature requirements

| ID | Done when | Evidence | Status |
|---|---|---|---|
| FR-1 | Every spoken `ReplyTemplates` constant either has a clip whose text is identical, or is on a "generated" list. A test fails when a text changes and its clip does not | Fixed texts against the script: `recording_script_test.dart`. Playback open | ☐ |
| FR-2 | All 1,440 clock times and 366 dates resolve to clips. A sentence with one missing piece uses no clips at all | `voice_planner_test.dart`. Playback open | ☐ |
| FR-3 | With the model installed and airplane mode on, a typed medicine name, a saved memory and a scanned paper are spoken in his voice | | ☐ |
| FR-4 | A missing or damaged clip, and a missing model, each still give speech. Nothing crashes and `speak` always completes | | ☐ |
| FR-5 | "8:15 ng umaga" is heard as "alas-otso kinse ng umaga" and "Nobyembre 30" as "Nobyembre treinta" | | ☐ |
| FR-6 | On a locked Android phone and a locked iPhone, the medicine, other-reminder and practice notifications each play their own sentence | | ☐ |
| FR-7 | "Pakinggan" reads every consent paragraph in order, can be stopped, and does not count as agreeing | | ☐ |
| FR-8 | Signed consent exists before session 1 is recorded | | ☐ |

## User flows
1. Setup opens → his voice welcomes the senior → on the voice step, changing speed or volume replays the sample at the new setting.
2. A medicine alarm rings on a locked phone → his voice says "Oras na po ng gamot" → the alert opens and asks the question → "Oo" is answered in his voice.
3. The senior asks "Nasaan ang salamin ko?" with no internet → the model speaks the saved answer; without the model, the phone voice does.
4. "Mas mabagal" → the same sentence once more, slower, in the same voice.

## Edge cases
- [ ] Rapid taps on two speaking buttons: only the last one is heard
- [ ] A call or alarm mid-sentence: speech stops, the caption stays, "Ulitin" works
- [ ] Lai, Basahin, Paalala, Sanayin, Pakinggan and Library voice search stop speaking before the microphone opens
- [ ] iPhone with the Silent switch on, and right after listening: heard from the speaker
- [ ] Bluetooth or headphones connected and removed mid-sentence
- [ ] App update from a version with the old notification channels: sounds change, alarms already set still ring
- [ ] English chosen in Setup: nothing crashes or goes silent

## Error handling
- [ ] Manifest cannot be read: the phone voice speaks everything, and it is logged
- [ ] Model download fails or its checksum is wrong: the file is deleted, the senior gets an error reply, and speech continues

## UI / accessibility
- [ ] Setup and Settings show no Tono control; no overflow at 2.2× text on 360×740 (NF-07)
- [ ] "Pakinggan" consent button is at least 64 dp high and has `Semantics` (NF-06)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings

## Recording quality
- [ ] All 422 clips present, none silent, each within ±1 dB of -18 LUFS
- [ ] Someone who did not record listens to every clip against its text
- [ ] Two seniors understand the four test clips before the rest are recorded

## Definition of Done
- [ ] All Must rows are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed, or phases 5–6 Deferred with the reason; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` run; report shown to the user
- [ ] User confirmed the 📱 rows on a real Android phone and an iPhone
- [ ] PLAN/README.md index row set to **Done**
