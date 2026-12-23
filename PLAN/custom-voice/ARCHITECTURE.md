# Custom human voice: architecture

| | |
|---|---|
| **Last updated** | 2026-12-23 |

## Why a hybrid

| | Recordings | His voice model |
|---|---|---|
| Sound | Fully human | Very close; can be flat or mispronounce |
| Can say | Only what was recorded | Anything |
| Offline | Yes | Yes, after one download |
| When a text changes | Record again | Nothing to do |
| Privacy | Nothing leaves the phone | Nothing leaves the phone |

A cloud voice clone was rejected: names, memories and medicine names would leave the phone (CC-06).

## Components

| Layer | Class | File | New / existing | Responsibility |
|---|---|---|---|---|
| Service | `RecordedVoiceTtsService` | `lib/services/voice/recorded_voice_tts_service.dart` | New | Implements `TtsService`; picks clip, join, model or phone voice |
| Service | `VoiceManifest` | `lib/services/voice/voice_manifest.dart` | New | Loads `manifest.json`; text → clip |
| Service | `ClipPlayer` (abstract), `JustAudioClipPlayer` | `lib/services/voice/clip_player.dart` | New | Plays one clip or a list; speed, volume, stop, interruptions |
| Service | `VoiceModel` | `lib/services/voice/voice_model.dart` | Phase 6 only | Text → audio in memory. Not written until the phase 5 spike is a go |
| Pure logic | `VoicePlanner` | `lib/services/nlp/voice_planner.dart` | New | Text → list of clip IDs, or none |
| Pure logic | `FilipinoNumberReader` | `lib/services/nlp/filipino_number_reader.dart` | New | "8:15 ng umaga", "Nobyembre 30" → clip IDs |
| Service | `FlutterTtsService` | `lib/services/tts_service.dart` | Existing | Last resort |
| Service | `NotificationService` | `lib/services/notification_service.dart` | Existing | New channels with his sounds |

No screen or controller changes how it speaks: they all keep calling `say()` or `speak()`.

## Main flow

```mermaid
flowchart TD
    A["speak(text)"] --> B["Stop clip, model and phone voice"]
    B --> C{"Exact text in manifest?"}
    C -- yes --> P["Play clip"]
    C -- no --> D{"All pieces recorded?"}
    D -- yes --> Q["Play clips in order, no gap"]
    D -- no --> E{"Model installed?"}
    E -- yes --> M["Generate in memory, play"]
    E -- no --> F["Phone voice"]
    P -. file error .-> E
    Q -. file error .-> E
    M -. error .-> F
```

## Rules
- **One voice at a time.** Every `speak` first stops all three sources. A run number makes late callbacks from an old run harmless.
- **`speak` completes** when the sound ends, is stopped, or fails. `SpokenReplyMixin` depends on this.
- **Matching a whole recording** ignores only extra spaces. A changed word means no match, so an old recording can never say something different from the caption.
- **Joining pieces** also ignores capital letters and the punctuation between pieces. Every word must be covered, or no recording is used.
- **Numbers** are read only inside a full time ("8:15 ng umaga", "8:15 AM") or date ("Nobyembre 30", "Nob 30"). "May 2" counts as a date only when a time follows, because "may 2 gamot" means there are two medicines. A number alone is never read from clips: it may be a count, an amount or a dose.
- **Speed** = saved rate ÷ 0.45 (today's normal), kept within 0.6–1.4. "Mas mabagal" multiplies it by the existing `slowerFactor`, once.
- **Interruptions:** stop and mark the caption finished. Never resume mid-sentence.
- **Old recordings:** `just_audio` copies each clip to a cache by name and never refreshes it, so the cache is cleared once per app start. Otherwise a re-recorded line would keep its old sound after an update.
- **Focus:** the app requests it and ignores a refusal, because `just_audio` alone never completes when Android refuses it (during a call).
- **iPhone:** reuse the audio session settings in `_setUpIosAudio`, so the speaker and Silent-switch behaviour do not change and listening still works afterwards.
- **Android:** media volume; temporary audio focus so other sound lowers.
- **Generated audio** is never written to a file. The spike must prove the player can do this on both platforms.
- **Word highlight** in Basahin: clips and model send no word positions, so the existing line highlight is used.

## Files and manifest

```
assets/voice/
  manifest.json
  introduction/ permissions/ assistant/ commands/ reminders/
  reading/ screens/ parts/ consent/
android/app/src/main/res/raw/   notif_medicine, notif_reminder, practice_invite (+ keep.xml)
ios/Runner/                     the same three as .caf
```

Clip ID = file name = the `ReplyTemplates` constant in snake_case. The list is [RECORDING_SCRIPT.md](RECORDING_SCRIPT.md).

```json
{
  "version": 1,
  "clips": {
    "setup_done": {
      "file": "introduction/setup_done.m4a",
      "kind": "whole",
      "text": "Tapos na po ang pagsisimula. Pindutin po ang Pumunta sa Home para magamit ang AlalAi."
    },
    "part_ipapaalala_sa": {
      "file": "parts/part_ipapaalala_sa.m4a",
      "kind": "part",
      "text": "Sige po, ipapaalala ko sa"
    },
    "hour_08": {
      "file": "parts/hour_08.m4a",
      "kind": "number",
      "text": "alas-otso"
    }
  }
}
```

`whole` plays alone, `part` can be joined by its words, and `number` (IDs starting with `time_`, `hour_`, `num_`, `day_part_`, `weekday_`, `month_`, `year_`) is used only by `FilipinoNumberReader`.

The three notification sounds are the only files stored more than once, because each system plays them from its own app folder while AlalAi is closed.

## DI wiring (`lib/app.dart`)
The existing `Provider<TtsService>` creates `RecordedVoiceTtsService(fallback: FlutterTtsService(), ...)`. Nothing else in the tree changes.

## External / platform integration
- `just_audio` 0.10.6: assets, gapless lists, speed and volume on both platforms; pitch on Android only, which is one reason Tono is hidden.
- Notification channels keep the sound they were created with, so the sounds need new channel IDs (`paalala_medicine_v2`, `paalala_appointment_v2`, and a separate practice channel). The old ones are deleted.
- `sherpa_onnx` 2.0.4 with a fine-tuned `facebook/mms-tts-tgl`, only after the spike. Its page says iOS must be built from source, and its native library may clash with `flutter_edge_ai`.

## Decisions
See [AI_HANDOFF.md](AI_HANDOFF.md#decisions).
