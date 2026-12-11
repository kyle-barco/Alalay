# Lai: AI handoff

| | |
|---|---|
| **Status** | Built, check pending (Gemini REST + offline answers, saved chat; phone check with a real key open) |
| **Last updated** | 2026-12-12 |

## Done
- Offline core (CH-01–05, CH-07–09, CH-11, CH-12, CC-03–CC-05): [lai_controller.dart](../../lib/controllers/lai_controller.dart). Safety rules first, then local questions, then Gemini or the offline parser. Every save, edit, delete, reminder and "Bagong usapan" is repeated back and done only after "Oo".
- **Online (phase 6, 2026-12-02):** [gemini_client.dart](../../lib/services/ai/gemini_client.dart) calls the Gemini REST API with the developer key (`x-goog-api-key` header). [gemini_service.dart](../../lib/services/ai/gemini_service.dart) keeps the 8 s timeout, the 60/day cap, `ai_interactions` logging and null-on-failure. Firebase packages and init are removed.
- **Context:** intent extraction gets the last 3 turns as text; everyday replies get them as real multi-turn `contents`. Offline turns are included, so the chat resumes on Gemini without losing context.
- **Offline answers:** [local_questions.dart](../../lib/services/nlp/local_questions.dart) answers clock, date, today's and next reminder, help, greeting and thanks from the phone, online or offline. General questions offline get `offlineNeedInternet` + "Subukan ulit".
- **Chat UX:** "Nag-iisip po si Lai…" bubble, one message at a time (`busy`), "Offline na sagot" tag, "Subukan ulit" (`retry`), Online/Offline status in the header, "Mag-type" row (text box swaps in for the mic bar, so large text still fits), "Bagong usapan" in the header.
- **History:** schema v7 `chat_messages` ([DATA_MODEL.md](DATA_MODEL.md)), newest 100, doses blanked, wiped with "Burahin lahat".
- **Privacy:** [name_mask.dart](../../lib/services/nlp/name_mask.dart) masks the senior's and family names as `[PANGALANn]` before every Gemini call (Lai and Basahin) and restores them in what is saved. This was missing before.
- **Paalala integration (2026-12-10):** [offline_intent_parser.dart](../../lib/services/nlp/offline_intent_parser.dart) detects natural Filipino, English, and Taglish personal-intention reminders when paired with a date/time (stripping leading `"Pakitandaan,"` / `"Tandaan"`); [ai_json_validator.dart](../../lib/services/ai/ai_json_validator.dart) converts `datetime` to `.toLocal()` and populates `content` on `set_reminder`; [lai_controller.dart](../../lib/controllers/lai_controller.dart) supports missing-info clarification (`askReminderWhat` / `askReminderWhen`) and time/date corrections (e.g. `"9 PM na lang"`) before saving via `ReminderRepository.insert` and `PaalalaController.sync`. `flutter analyze` clean; `ai_json_validator_test.dart`, `offline_intent_parser_test.dart`, and `lai_controller_test.dart` (87/87) passing.
- **Missing-information reminder follow-up (2026-12-12):** [offline_intent_parser.dart](../../lib/services/nlp/offline_intent_parser.dart) now recognizes `"Paalala ..."` requests, stops defaulting empty reminder tasks to `'Paalala'`, recognizes action-task reminders under `"Tandaan mo ..."` (e.g. `"Tandaan mo bumili ng gamot"`), and exposes `extractReminderTask`; [ai_json_validator.dart](../../lib/services/ai/ai_json_validator.dart), [prompts.dart](../../lib/config/prompts.dart), and [app_config.dart](../../lib/config/app_config.dart) (`promptVersion: 'p3'`) allow partial `set_reminder` intents (missing task or missing schedule); [reply_templates.dart](../../lib/utils/reply_templates.dart) adds contextual `askReminderWhatFor` and `askReminderWhenFor`; [lai_controller.dart](../../lib/controllers/lai_controller.dart) runs safety checks first, retains shared `_pendingReminder` across typed and voice inputs, handles incomplete answers, schedule/task corrections, and cancellation, and proceeds to confirmation only when both task and schedule are complete. Unit tests added in `offline_intent_parser_test.dart`, `ai_json_validator_test.dart`, and `lai_controller_test.dart` (**not yet run — pending user execution of `flutter analyze` and `flutter test`**).
- `flutter analyze` clean; `flutter test` 487 passing, 2 skipped.

## Decisions
- 2026-12-02 (user): Gemini via REST with the developer API key from `--dart-define-from-file=secrets.json`; chat saved in the encrypted DB; offline = rules + local data (no on-device model); add a text box. Plan approval counts as PRD/AC approval for the addendum.
- (Changed 2026-12-03, see [../2026-12-03-lai-online-fix.md](../2026-12-03-lai-online-fix.md).) The real Gemini request decides online or offline each turn; `AiService.lastFailure` gives the reason. `reachable()` (DNS, 5 s) only drives the header, refreshed on opening the Lai tab and on app resume. No new package.
- "Offline na sagot" tags only answers from the rules while online AI is switched on but Gemini could not be used. Safety and local answers are never tagged.
- `LaiMessage` stores the saved memory's category, not the memory. "Mali" after a restart says nothing was found (no `_lastMemory`).
- The decorative volume disc in the Lai header is now "Bagong usapan" (refresh glyph); there is no trash glyph in the design set.
- Earlier: CC-03 for every save; spoken "oo/hindi" answers a pending question; `AiDocumentAnswer` name; Basahin quote check `lineCoverage >= 0.7`.

## Setup for a developer
1. Copy `secrets.example.json` to `secrets.json` (gitignored) and paste the key.
2. `flutter run --dart-define-from-file=secrets.json` (same flag for `flutter build apk`).
3. In Google Cloud Console, restrict the key to the Generative Language API and set a daily quota. The key is inside the APK and can be extracted; Firebase AI Logic + App Check is the hardening path before a public release.

## Next action
Phone check with a real key:
- an everyday question online;
- airplane mode: time, reminders, save and recall;
- a general question showing "Offline na sagot" + "Subukan ulit";
- airplane mode off, then Subukan ulit gives a Gemini answer;
- restart: the chat is still there.

Then run `alalay-acceptance-check`.

## Known flake
`library_profile_screen_test.dart` ("Library lists memories by day …") failed once in a full parallel run and passed alone 4/4 (also on `main`). It is timing-based, not related to this change.
