# Custom human voice: implementation plan

| | |
|---|---|
| **Status** | In Progress |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** before Phase 1 starts |
| **Last updated** | 2026-12-23 |

## Phase overview

| # | Phase | Status | Depends on | IDs |
|---|---|---|---|---|
| 0 | Documents, adviser answers, voice consent | In Progress | none | FR-8 |
| 1 | Text fixes | In Progress (1.3 and 1.4 wait for the adviser) | PRD Approved | CC-02 |
| 2 | Recording and clip processing | Not Started | 0, 1 | FR-1, FR-2, FR-5 |
| 3 | Clip playback with phone voice as fallback | In Progress | 1; needs only a few real clips to start | FR-1, FR-2, FR-4, FR-5, SU-03 |
| 4 | Notification sounds and consent reader | Not Started | 2, 3 | FR-6, FR-7 |
| 5 | Voice model spike (go / no-go) | Not Started | 0 | NF-01 |
| 6 | Voice model | Not Started | 2, 5 = go | FR-3 |

Phases 1–4 are a complete release without phases 5–6.

---

## Phase 0: documents and permissions
- [x] 0.1 Feature documents and [RECORDING_SCRIPT.md](RECORDING_SCRIPT.md)
- [x] 0.2 User approves PRD.md and ACCEPTANCE_CRITERIA.md
- [ ] 0.3 Adviser answers open questions 1 and 2
- [x] 0.4 Voice owner signs the consent form (user confirmed, 2026-12-23)

## Phase 1: text fixes
**Files:** `lib/utils/reply_templates.dart`, `lib/utils/strings_fil.dart`, `lib/config/app_config.dart` (consent version), `lib/controllers/{paalala,pakinggan}_controller.dart`, their tests.
- [x] 1.1 Move the two inline sentences in `PaalalaController` to `ReplyTemplates`
- [x] 1.2 Pakinggan speaks `permissionDenied` when the microphone is refused; its text no longer names a button that only Setup has
- [ ] 1.3 New `setupListening` text (after open question 1)
- [ ] 1.4 New consent text and version (after open question 2)
- [x] 1.5 Remove the five unused spoken templates
- [ ] Tests: the affected controllers speak the new text; `check_replies.py` passes

## Phase 2: recording and processing
**Files:** `tool/prepare_voice.py`, `assets/voice/**` (see task 3.1 for where they live).
- [ ] 2.1 Record S1-07, S3-10, S5-02 and S8-06; two seniors listen
- [ ] 2.2 Record sessions 1–6 and 8, then 7, then 10; the consent last
- [ ] 2.3 `prepare_voice.py`: trim, match loudness, export, write `manifest.json` from the script, report missing or silent files
- [ ] 2.4 Someone else checks every clip against its text; re-record the failures

## Phase 3: clip playback
**Files:** `lib/services/voice/{recorded_voice_tts_service,voice_manifest,clip_player}.dart`, `lib/services/nlp/{voice_planner,filipino_number_reader}.dart`, `lib/app.dart`, `lib/controllers/{paalala,sanayin,pakinggan,library}_controller.dart`, `lib/views/screens/{setup/setup_steps,settings/settings_sections,profile/profile_screen}.dart`, `pubspec.yaml`, `test/helpers/fakes.dart`, matching tests.
- [x] 3.1 Clips are stored in the repository (it is private); `just_audio` and `audio_session` added
- [x] 3.2 `FilipinoNumberReader` and `VoicePlanner`: all 1,440 times and 366 dates
- [x] 3.3 `VoiceManifest`, with an empty `manifest.json` until there are recordings. `voice_manifest_test.dart` compares the manifest with the script and the files
- [x] 3.4 `ClipPlayer` and `RecordedVoiceTtsService`, with fakes: overlap, stop, missing file, slower once
- [x] 3.5 Paalala, Sanayin, Pakinggan and Library stop speech before listening
- [ ] 3.6 Hide Tono in Setup and Settings (after open question 1)
- [x] 3.7 Wired in `app.dart`; CLAUDE.md updated
- [x] 3.8 Review fixes: stop and overlap in `ClipPlayer`, "may 2" as a count; `clip_player_test.dart` added

**Outcome:** every fixed sentence is his voice on both platforms; everything else still speaks.

## Phase 4: notification sounds and consent reader
**Files:** `lib/services/notification_service.dart`, `android/app/src/main/res/raw/*`, `ios/Runner/*.caf`, the Xcode project, the Setup consent step, the Terms page, `SetupController`, `ProfileController`, tests.
- [ ] 4.1 New channels with his sounds; delete the old ones; separate practice channel
- [ ] 4.2 iPhone sounds as `.caf`
- [ ] 4.3 "Pakinggan" button on the consent step and Terms page

## Phase 5: voice model spike (throwaway code)
- [ ] 5.1 Convert the untrained Tagalog model and run it on the Galaxy A12 and an iPhone build
- [ ] 5.2 Measure: reply starts within 2 s, memory, app size, conflict with `flutter_edge_ai`, playing from memory only
- [ ] 5.3 Go or no-go decision with the user, recorded in AI_HANDOFF.md

## Phase 6: voice model (only if phase 5 is a go)
- [ ] 6.1 Fine-tune on sessions 1–6 and 10; listening test with seniors against the phone voice
- [ ] 6.2 Real `VoiceModel`, with a checked download (URL + SHA-256 in `secrets.json`, like offline Lai)
- [ ] 6.3 Download, progress and delete row in Settings

---

**After every phase:** `dart format lib/ test/`, `flutter analyze`, `flutter test`, then stop for the user.

**Testing with few devices:** planner, manifest and service tests cover both platforms on Windows. Every clip can be played on the Android emulator. CI builds the iPhone app and starts it on a simulator. One short visit with a borrowed iPhone covers the Silent switch, the speaker after listening, a notification sound and one interruption.
