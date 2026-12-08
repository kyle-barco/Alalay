# Lai photo (+): implementation plan

| | |
|---|---|
| **Status** | Completed (phone check open) |
| **Last updated** | 2026-12-09 |

## Phase 1: Basahin for-Lai mode
- [x] `BasahinStart` (model, `lib/models/basahin_start.dart`): `camera()`, `forLai({gallery})`, `show(doc)`.
- [x] `BasahinController.startForLai({gallery})`: sets the mode; gallery calls `pickFromGallery()` at once. In this mode `_recognize` keeps the document as `handoff` (no `showDocument`, no read-aloud); `takeHandoff()` returns and clears it. `stop()` clears the mode.
- [x] `AppRoutes`: `/basahin` reads a `BasahinRequest` argument; `BasahinScreen(request:)` starts for Lai and pops with the `ScannedDocument` when a handoff arrives.

## Phase 2: Lai side
- [x] `LaiController`: `DocumentRules` + `ScamDetector` deps (wired in `app.dart`); `_doc` in memory; `attachDocument(doc)`; questions route to the document while `_doc` is set; cleared in `_resetChat`.
- [x] `LaiMessage` gains no stored field: the "Buksan sa Basahin" button shows on the newest Lai reply while `hasDocument`.
- [x] Strings: `StringsFil.photoSent`, `takePhoto`, `pickPhoto`, `openInBasahin`; `ReplyTemplates.photoSummary(...)`, `photoAskOffline`, `photoInvite`.

## Phase 3: Lai page
- [x] + opens a bottom sheet with the two options; each pushes `/basahin` with a `BasahinRequest` and passes the result to `attachDocument`.
- [x] "Buksan sa Basahin" → `BasahinController.showDocument(doc)` then push `/basahin`.

## Phase 4: tests and docs
- [x] Tests from ACCEPTANCE_CRITERIA; `flutter analyze`, `flutter test`, format.
- [x] CLAUDE.md route note; PLAN/README row; AI_HANDOFF.

## Deviations (2026-12-09)
- The route argument is `BasahinStart` (not `BasahinRequest`) and has a `show(doc)` mode, so "Buksan sa Basahin" is one push and Basahin's `start()` doesn't wipe the document.
- **The summary always uses the offline `DocumentRules.summarize`**, online too. Gemini's free text would not be checked against the photo; the rules only use the photo's own lines. Gemini is used for follow-up questions, through the quote check.
- The question logic moved out of `BasahinController.ask` into the shared `DocumentAnswerer` (`lib/services/ai/document_answerer.dart`); Basahin and Lai both use it.
- With a photo open, a **recall** question checks saved memories first, then the photo, then says "not found". Save, reminder, edit and delete intents are not affected.
- Replies that quote the photo (summary, answers, label words) are kept on screen only: not saved, not sent as chat context. After reopening the chat, only "Nagpadala ng larawan" and the senior's questions remain.
- Basahin's `_Recognizing` view now scrolls at large text (it overflowed at 2.2× while waiting to hand off).
- Offline, questions the rules can answer (amounts, dates) are answered from the photo; the rest get "Hindi ko po makita iyan sa larawan" with the Basahin button. The plan said offline would only say internet is needed.
