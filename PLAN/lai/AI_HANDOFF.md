# Lai: AI handoff

| | |
|---|---|
| **Status** | Built, check pending (Offline + Online Gemini AI Layer implemented with safe fallback) |
| **Last updated** | 2026-11-30 |

## Done
- [lai_controller.dart](../../lib/controllers/lai_controller.dart): push-to-talk, safety rules first, then the offline parser. Every save, edit, delete and reminder is repeated back and written only after "Oo" (CC-03). Covers CH-01–05, CH-07–09, CH-11, CH-12, CC-04, CC-05.
- Online Gemini AI integration: `CH-06` (contextual follow-ups like *"Eh yung susi?"*), `CH-10` (everyday questions phrased with "po", $\le 3$ sentences, offline fallback warning).
- Basahin Q&A integration: `BA-06` (natural-language questions on document content with anti-hallucination quote verification `TextMatcher.lineCoverage >= 0.7`).
- [lai_screen.dart](../../lib/views/screens/lai/lai_screen.dart): the Oo/Hindi card is pinned on top, the mic button at the bottom, and the caption sits above "Narinig ko po".
- AI Core Layer:
  - `AiService` interface and `NullAiService` safe fallback.
  - `GeminiAiService` using `firebase_ai` 5.2.0, App Check, strict 8s timeout, 60 calls/day rate limit.
  - `AiJsonValidator` enforcing strict schema, dose rejection, valid datetimes, and valid intent enums.
  - `AiInteractionRepository` and `AiInteraction` SQLite model logging tasks and latency to `ai_interactions` table without personal data or medical doses.
- DI Wiring:
  - Initialized safely in `main.dart` (tries Firebase initialization; falls back seamlessly to `NullAiService` if `google-services.json` is missing).
  - Provided via Provider in `app.dart`.
  - Architecture tests strictly respected (Service layer decoupled from Repositories using callbacks).
- Tests: `test/services/ai/ai_json_validator_test.dart`, `test/repositories/ai_interaction_repository_test.dart`, `test/controllers/lai_controller_test.dart`, `test/controllers/basahin_controller_test.dart`.
- `flutter analyze` clean (0 issues) and `flutter test` at 414 passing (1 skipped visual render test, 0 failures).

## Decisions
- PRD treated as approved when the user said "implement it". Open question 1 resolved as CC-03: even new saves get a repeat-back and "Oo". `autoSave` is ignored by Lai.
- Spoken "oo/opo/sige" and "hindi" answer a pending question, as do the buttons.
- Named the AI document model `AiDocumentAnswer` to avoid collision with offline `DocumentAnswer` in `document_rules.dart`.
- Anti-hallucination guard: `TextMatcher.lineCoverage(quoted, line) >= 0.7` ensures Gemini only quotes lines genuinely present in the scanned OCR text.
- Architecture clean seam: `GeminiAiService` communicates log writes and daily limit checks through typedef callbacks (`AiLogCallback`, `DailyAiCountQuery`), strictly satisfying `test/architecture/mvc_imports_test.dart`.

## External Setup Still Required
- Real Firebase deployment requires placing `android/app/google-services.json` and configuring App Check (SafetyNet / Play Integrity / Debug token). Until provided, the app automatically runs in offline fallback mode using `NullAiService` with zero runtime crashes.

## Next action
- Physical phone verification (microphone, speech-to-text, Gemini response latency, and phone verification checklist).
