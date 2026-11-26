# Sanayin: AI handoff

| | |
|---|---|
| **Feature status** | Built, check pending (phases 1–7 done; phase 8 not started) |
| **Current phase** | 8: acceptance check + phone verification |
| **Last session** | 2026-11-26 |

## Context
Daily offline recall practice (PRD SA-01–SA-09). Plan: [PRD.md](PRD.md) · [ACCEPTANCE_CRITERIA.md](ACCEPTANCE_CRITERIA.md) · [ARCHITECTURE.md](ARCHITECTURE.md) · [DATA_MODEL.md](DATA_MODEL.md) · [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Progress
- **Done:** phases 1–7. `flutter analyze` clean. `flutter test`: 3 fail, all pre-existing (below); every new Sanayin test passes; `flutter test test/architecture/` passes.
- **Remaining:** run `alalay-acceptance-check`, then **stop for the user's phone check**: daily alarm with app closed, after reboot, a session in airplane mode, 2.2× text. Not verified: `flutter build apk --debug`, any real-device behaviour, `check_replies.py` (no Python here; replies were checked by hand: "po", ≤ 3 sentences, no dose).

## Next recommended action
Run the acceptance check and hand the device steps to the user. Do not start another feature until they say "continue".

## Decisions (2026-11-26)
- User said "now implement it", taken as approval of PRD + criteria; every PRD `ASSUMPTION:` was adopted as written (2-hour postpone, retest once without moving the box, memory source only, typed answers allowed).
- Changed from the draft: blank typed answers are ignored and a silent mic asks "Pakiulit po?"; neither counts as "forgot".
- SA-09 "box" = the box when asked (`practice_logs.box`, schema v4).
- "Mamaya na lang" schedules a one-off invitation (`practiceLaterId`) and postpones the due items 2 hours.
- Alarm ids `2147483000/2147483001` sit above any reminder alarm id; `PaalalaController.sync` excludes them when cancelling stale alarms.
- Notification tap payload `practice` emits `NotificationService.practiceTap` (0); `main.dart` routes it to `/sanayin`.

## Known issues / limits
- **Pre-existing, not from this feature:** `PinnedConfirm._AnswerButtons` is commented out ([confirm_card.dart:44](../../lib/views/widgets/confirm_card.dart)); 3 tests fail: `basahin_screen_test` (2), `library_profile_screen_test` (1).
- **Stray formatting:** an early `dart format lib test` reformatted files this feature does not touch (`lib/config/theme.dart`, `profile/settings/setup_controller.dart`, `medicine_repository.dart`, `services/nlp/*`, `speech_service.dart`, three test files). `git checkout` to undo it was denied, so those diffs are in the working tree: discard them before committing. One extra edit (braces at `offline_intent_parser.dart:327`) fixes a lint that formatting introduced.
- Little to practice until Lai (chatbot) exists: only memories with an upcoming date (Basahin) qualify today. A phone check needs seeded personal info.
- Practice alarm uses the appointment channel and is not a full-screen alert. Postponing has no daily cap (shortcut comment in `SanayinController.later`).
- A "wrong" feedback reads the saved text aloud; a long conversation note can exceed 3 sentences.
- Time-zone limits are the same as Paalala's.

## Files touched
- Models: `practice_log.dart` (box)
- Schema: `services/database/schema.dart` (v4)
- Repository: `practice_repository.dart` (`sync`, `recordAnswer`, box in `addLog`)
- Services: `nlp/practice_question_builder.dart` (new), `notification_service.dart` (`schedulePractice`, payload)
- Controllers: `sanayin_controller.dart` (new), `paalala_controller.dart` (keeps practice alarms)
- View/wiring: `views/screens/sanayin/sanayin_screen.dart` (new), `app.dart`, `routes/app_routes.dart`, `main.dart`, `main_shell.dart`, `features_screen.dart`
- Strings: `utils/reply_templates.dart`, `utils/strings_fil.dart`
- Tests: `practice_question_builder_test`, `sanayin_controller_test`, `sanayin_screen_test` (new); `repositories_test`, `schema_migration_test`, `helpers/fakes.dart` (edited)

## Validation
```bash
dart format <files you touched>   # not whole folders
flutter analyze
flutter test
flutter test test/architecture/
```
