# Custom human voice: PRD

| | |
|---|---|
| **Status** | Approved (2026-12-23) |
| **Tier** | L |
| **PRD IDs** | CC-01, CC-02, CC-06, CC-07, SU-03, SU-06, SE-01, PA-02, PA-03, SA-01, NF-01, NF-08, NF-09, NF-12, NF-14 |
| **Sprint / phase** | Not assigned to a sprint |
| **Code name** | `custom-voice` (`RecordedVoiceTtsService`) |
| **Last updated** | 2026-12-23 |

## Overview
AlalAi speaks in the recorded voice of one consenting team member instead of the phone's own text-to-speech, on Android and iOS. Fixed sentences are recordings. Text that cannot be recorded in advance is spoken by a model of the same voice that runs on the phone.

## Problem
The voice depends on the phone: which engine is installed, whether it has a Filipino voice, and how it says Taglish. Seniors hear a different, synthetic Lai on every phone.

## Goals
- One recognizable Lai on every phone (CC-01, SU-03).
- Every fixed sentence works in airplane mode (CC-07).
- A reminder is never silent, even when a file or the model is missing (PA-02).

## Users
The senior (listens), the voice owner (records), a helper (downloads the voice model once).

## User stories
- As a senior, I hear the same human voice in Setup, Lai, Basahin, reminders and practice (CC-01).
- As a senior, I can still make the voice slower or louder (CC-02, SU-03, SE-01).
- As a senior, I can have the consent read to me before I agree (SU-06).
- As the voice owner, I know where my voice is used and can withdraw it (FR-8).

## Functional requirements

| ID | Summary | Priority |
|---|---|---|
| CC-01, CC-02 | Captions, vibration and "Mas mabagal" work as today, with the new voice | Must |
| CC-06, NF-09 | No audio of the senior is created. Generated speech stays in memory. No text leaves the phone to be spoken | Must |
| CC-07, NF-08 | Recordings and model both work offline | Must |
| SU-03, SE-01 | Speed and volume apply to recordings and model. **Tono (pitch) is hidden: a deviation from both rows** | Must |
| FR-1 | A sentence with a recording plays that recording | Must |
| FR-2 | Times, dates and suggested medicine names play as joined recordings. If one piece is missing, the whole sentence goes to the next step; recordings and model are never mixed in one sentence | Must |
| FR-3 | Any other text is spoken by the voice owner's model, on the phone | Should |
| FR-4 | The phone voice is used only when the first three cannot speak | Must |
| FR-5 | Numbers are read in Spanish-derived Filipino (alas-otso kinse, Nobyembre treinta) | Must |
| FR-6 | Medicine, other-reminder and practice notifications play his voice as their sound | Should |
| FR-7 | A "Pakinggan" button reads the consent aloud in Setup and on the Terms page, one paragraph at a time | Should |
| FR-8 | The voice owner signs a consent covering recordings and model before the first session, and can withdraw | Must |

FR-1 to FR-7 follow the user's answers of 2026-12-23. FR-8 comes from the user's brief.

## Non-functional requirements
NF-01 (reply starts within 2 s offline; at risk from the model), NF-04 (new notification channels must not delay alarms), NF-12 (Android and iOS), NF-14.

## Scope
**In:** the voice service, clip playback, 422 clips, the manifest, notification sounds, the consent reader, the text fixes below, the voice model and its download.

**Out:** English recordings (except "Are you still there?"), a second voice, cloud voices, reading screens that are silent today, any change to what Lai says beyond the text fixes.

**Text fixes needed before recording**

| Where | Fix |
|---|---|
| `ReplyTemplates.setupListening` | Drop "tono": "Pakinggan po ako. Ayusin po ang lakas at bilis hanggang malinaw sa inyo." |
| [pakinggan_controller.dart](../../lib/controllers/pakinggan_controller.dart) | Microphone refused: say `permissionDenied`, not a settings path with ">". Done |
| [paalala_controller.dart](../../lib/controllers/paalala_controller.dart) | Move two spoken sentences to `ReplyTemplates`, same words. Done |
| `ReplyTemplates.permissionDenied` | Said "Pindutin po ang Buksan ang Settings", a button that only Setup has. Now "Buksan po ang Settings ng telepono at payagan ang AlalAi." Done |
| `StringsFil.consentBody` | Correct the speech-recognition line for iPhone and the family report and SMS alert that are not built; new `consentVersion` |

## Dependencies and constraints
- New packages: `just_audio` with `audio_session` (phase 3) and, only if the spike passes, `sherpa_onnx` (phase 5). `pubspec.yaml` is a protected path, so a person merges those PRs.
- The base model `facebook/mms-tts-tgl` is CC BY-NC 4.0, **non-commercial only**.
- Clips add about 14 MB to the app.
- On the Galaxy A12, no offline Lai model gave usable Filipino ([offline-lai](../offline-lai/AI_HANDOFF.md)). A voice model is far smaller, but it must be proven on the same phone.
- Recordings of a real person: masters never enter Git. The GitHub repository is private, so the finished clips are kept in it. If it ever becomes public, remove them and their history first.

## Technical considerations
All speech already goes through [`TtsService.speak`](../../lib/services/tts_service.dart), so one new service covers every screen. See [ARCHITECTURE.md](ARCHITECTURE.md). No schema change: the `settings.pitch` value stays stored and unused.

## Assumptions
- ASSUMPTION: the voice model is an optional download like offline Lai, not part of the app file.
- ASSUMPTION: when English is chosen in Setup, spoken text stays Filipino as today, so nothing else is recorded in English.

## Open questions
1. **Adviser:** is hiding Tono acceptable, since SU-03 and SE-01 name pitch? Blocks the Setup and Settings change and S1-06.
2. **Adviser:** final consent text. Blocks S9-03 to S9-11 and FR-7 only.
3. **User:** should midnight say "ng umaga" (today) or "ng hatinggabi"? Blocks S8-54, and "hatinggabi" adds one more clip for times such as 12:15.
4. ~~Is the GitHub repository public?~~ Answered 2026-12-23: private, so the clips are stored in the repository.
