# Lai: AI handoff

| | |
|---|---|
| **Status** | In Progress: offline layer built, check pending. Online (Gemini) layer not started |
| **Last updated** | 2026-11-27 |

## Done
- [lai_controller.dart](../../lib/controllers/lai_controller.dart): push-to-talk, safety rules first, then the offline parser. Every save, edit, delete and reminder is repeated back and written only after "Oo" (CC-03). Covers CH-01–05, CH-07–09, CH-11, CH-12, CC-04, CC-05.
- [lai_screen.dart](../../lib/views/screens/lai/lai_screen.dart): the Oo/Hindi card is pinned on top, the mic button at the bottom, and the caption sits above "Narinig ko po".
- Wired in `app.dart` (the Lai tab already existed in the shell). New `ReplyTemplates.confirmReminder` and `laiError`.
- Tests: `test/controllers/lai_controller_test.dart`, `test/views/lai_screen_test.dart`. `home_screen_test.dart` now expects `LaiScreen`.
- `flutter analyze` clean and `flutter test` at 365 passing on 2026-11-27.

## Decisions
- PRD treated as approved when the user said "implement it". Open question 1 resolved as CC-03: even new saves get a repeat-back and "Oo". `autoSave` is ignored by Lai.
- Spoken "oo/opo/sige" and "hindi" answer a pending question, as do the buttons.

## Not done
- Open-screen intent ("buksan ang Paalala") replies "Pakiulit po?". The shell already has `ShellController.tabFor` to build on.
- CH-06 follow-ups, CH-10 everyday questions, BA-06, the Gemini layer and `ai_interactions` logging. These are blocked on Firebase config (`google-services.json`, `firebase_options.dart`).
- Not written: IMPLEMENTATION_PLAN, ARCHITECTURE, DATA_MODEL. Add them before the AI layer.
- `check_replies.py` not run: Python is not installed on this machine.
- Acceptance check and phone check not run. The evidence column in ACCEPTANCE_CRITERIA is still empty.

## Next action
Run `alalay-acceptance-check`, then the user's phone check (microphone, Filipino recognizer, urgent sheet). Then configure Firebase and plan the AI layer.
