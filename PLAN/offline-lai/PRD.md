# Offline Lai (on-device AI): PRD

| | |
|---|---|
| **Status** | Approved (2026-12-02) |
| **Tier** | L |
| **PRD IDs** | CH-10, CH-11, CH-12, CC-04, CC-05, CC-06, NF-01, NF-09 |
| **Sprint / phase** | 3 (extends Lai) |
| **Code name** | `offline-lai` (`LocalLlmService`) |
| **Last updated** | 2026-12-02 |

## Overview
Offline, Lai can answer everyday questions ("Paano magluto ng adobo?") with a small language model that runs on the phone. The senior downloads the model once on Wi-Fi from Settings. Everything else offline (save, recall, reminders, safety) stays on the existing rules.

## Problem
Without internet, Lai answers any general question with "Wala pong internet ngayon" (CH-10 today). The senior wants a chat that still works offline.

## Goals
- Offline everyday questions get a short Filipino answer with "po" (extends CH-10).
- No change to safety, saving or recall behaviour (CH-11, CH-12, CC-04, CC-05).
- Nothing leaves the phone (NF-09, CC-06).

## Users
The senior (asks), a helper (downloads the model in Settings).

## User stories
- As a senior, I ask a general question with no internet and still hear an answer (CH-10).
- As a helper, I download the offline model once on Wi-Fi and can remove it later (FR-2).

## Functional requirements

| ID | Summary | Priority |
|---|---|---|
| CH-10 | Everyday questions: online short answer with "po"; offline now answered on-device once the model is installed, otherwise "internet is needed" | Should |
| CH-11, CC-05 | Urgent and medical words are handled before any model; the model never sees them | Must |
| CH-12, CC-04 | Save and recall stay on the rules; the model never writes data and never answers recall questions | Must |
| FR-1 | Offline general question + model installed → reply from the model, tagged "Offline na sagot" | Must |
| FR-2 | Settings row "Offline na Lai": download (size shown, Wi-Fi advised), progress, cancel, delete | Must |
| FR-3 | Download is SHA-256 checked; a mismatch deletes the file and gives an error reply | Must |
| FR-4 | Model replies pass `AiJsonValidator.reply` (non-empty, no doses) and are at most three sentences | Must |
| FR-5 | A reply slower than `AppConfig.localAiTimeout` falls back to the "internet is needed" reply | Must |
| FR-6 | The model name is masked as in Gemini calls (`[PANGALAN]`) for consistency, although nothing leaves the phone | Could |

## Non-functional requirements
- NF-01 (2 s, rules path) does not apply to the model; ASSUMPTION: target 10 s on the test phone, measured in Phase 0.
- NF-09: model file lives in app-private storage, no audio or chat leaves the phone.

## Scope
**In:** `LocalLlmService`, Settings download row, `LaiController` fallback branch, `minSdk` 30, docs.
**Out:** using the model to parse save/recall/reminder sentences, document Q&A in Basahin, speech-to-text, iOS, Gemini Nano / AICore, bundling the model in the APK.

## Dependencies and constraints
- New dependency `flutter_edge_ai` (successor of the discontinued `flutter_gemma`); Android minSdk 30 and arm64-v8a only. CLAUDE.md dependency rule: nothing installed covers on-device inference.
- `package:crypto` (already transitive) becomes a direct dependency for SHA-256.
- Raising `minSdk` 29 → 30 drops Android 10 phones. Gradle and pubspec are protected paths: the PR needs a human merge.
- Home, Lai and reminders are never locked.
- Gemma license notice must be kept with the hosted model (CC-06 unaffected).

## Technical considerations
Reuse [lai_controller.dart](../../lib/controllers/lai_controller.dart) (`_everyday`, `unknown` branch, `_history`, `_turnFallback`), [ai_json_validator.dart](../../lib/services/ai/ai_json_validator.dart) `reply`, `Prompts.everydayReplyInstruction`, `GeminiTurn`, [null_ai_service.dart](../../lib/services/ai/null_ai_service.dart) pattern, and `FakeAiService` in [fakes.dart](../../test/helpers/fakes.dart). The rules never emit `everydayQuestion`, so offline general questions arrive as `IntentType.unknown`; both paths must call the model.

## Assumptions
- ASSUMPTION: minimum phone is Android 11, 64-bit ARM, about 3 GB RAM (Qwen3 0.6B, 345 MB); slower or smaller phones hit the timeout and see the old reply.
- Model (decided 2026-12-06, then changed the same day to Qwen3 0.6B dynamic-int4, 345 MB, Apache-2.0, ungated, so it fits low-end phones; see AI_HANDOFF Decisions): first Gemma 4 E2B IT, generic `.litertlm`, 2,588,147,712 bytes, Apache-2.0, not gated. Values from the flutter_edge_ai_litertlm 1.22.1 catalog, confirmed by Hugging Face headers and a local SHA-256. Needs about 6 GB+ RAM. (Replaces the Gemma 3 1B assumption: that model is gated and mostly English.)
- Hosting (decided 2026-12-06): no re-hosting. The app downloads from the pinned Hugging Face URL (revision `b3ca0d2f…`); URL, SHA-256 and bytes come from `secrets.json`. No URL → feature hidden.
- ASSUMPTION: "ano / sino / kailan / what" questions with no saved match keep the "wala po akong natandaan" reply (CC-04 never guess), not the model.

## Open questions
1. ~~Where is the model hosted?~~ Resolved 2026-12-06: the pinned Hugging Face URL of the ungated model (now Qwen3 0.6B).
2. Is 10 s an acceptable offline reply time for the panel? (set after Phase 0)
3. Is the Filipino quality of Qwen3 0.6B good enough, and how often does it leave out "po"? Measure on the phone.
