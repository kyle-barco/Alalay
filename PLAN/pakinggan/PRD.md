# Pakinggan (Caption Mode): PRD

| | |
|---|---|
| **Status** | Approved (2026-12-02) |
| **PRD IDs** | CH-13 |
| **Last updated** | 2026-12-02 |

## Overview
Pakinggan is a continuous speech-to-text captioning mode for Filipino seniors. When talking with another person, the senior opens Pakinggan to see the other person's speech as large, readable captions on screen, and can tap **"I-save ito"** to store the transcribed conversation as a conversation note in Mga Alaala.

## In scope
- Continuous speech recognition loop using `SpeechService` (`listenOnce` with partial + final results).
- Large, accessible, scrollable caption display respecting `AppSettings` text scale (up to `2.2×`) and light/dark themes.
- Start / Pause listening controls and graceful handling of unavailable microphone or interrupted speech.
- **"I-save ito"** button to save the transcribed text as a `Memory` with `MemoryCategory.conversationNote` (after safety/dose check, no medical doses stored).

## Out of scope
- Speaker diarization or multi-microphone separation.
- Audio recording or keeping raw audio files (text only, per privacy model).
- Cloud transcription (uses on-device/platform `SpeechService`).
