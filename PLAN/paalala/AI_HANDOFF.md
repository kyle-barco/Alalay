# Paalala: AI handoff

| | |
|---|---|
| **Feature status** | Built, check pending (phases 1–6 done; phase 7 not started) |
| **Current phase** | 7: acceptance check + phone verification |
| **Last session** | 2026-12-12 |

## Context
Exact-time, confirm-only reminders (PRD PA-01–PA-09). Plan: [PRD.md](PRD.md) (Approved 2026-11-25) · [ACCEPTANCE_CRITERIA.md](ACCEPTANCE_CRITERIA.md) · [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) · [ARCHITECTURE.md](ARCHITECTURE.md) · [DATA_MODEL.md](DATA_MODEL.md).

## Progress
- **2026-12-10 (Missing-occurrence detection):** Extended `ReminderPatternDetector` to detect missing today's occurrences (daily & weekly weekday-aware, suppressed if already scheduled today, scoped by `occurrenceKey`); added `PaalalaController.acceptActivePattern()` ("Oo, idagdag") and `declineActivePattern()` ("Hindi, salamat") wired to `PaalalaScreen`. `flutter analyze` clean; `reminder_pattern_and_notification_test.dart` (5/5) and `paalala_controller_test.dart` (24/24) passing.
- **2026-12-12 (Gamot tab heading fix):** Added the missing `StringsFil.listMedicines` (`"Mga gamot"`) section heading in [paalala_screen.dart](../../lib/views/screens/paalala/paalala_screen.dart) (`_Upcoming._tabBody` `PaalalaTab.medicines` branch), matching the exact padding and `text.titleSmall` typography used in `Ngayon` and `Mga petsa` (shown for both populated and empty states). Widget tests added in `paalala_screen_test.dart` (**not yet run — pending user execution of `flutter analyze` and `flutter test`**).
- **Remaining:** phase 7. Run `alalay-acceptance-check`, fill the Evidence column, then **stop for the user's phone check** (`flutter-android-reminders/references/device-testing.md`): release build, app swiped away, `adb reboot`, full-screen revoked, cold-start tap. Nothing alarm-related is proven until it fires on a real phone.

## Next recommended action
Run the acceptance check, then hand the device steps to the user. Do not start Sanayin until they say "continue".

## Decisions (2026-11-25, user-approved)
- PRD Q1: no Profile UI; PA-07 times stay as defaults (19:00 / 08:00) in two new `settings` columns (schema v3). So task 6.2 (`setDateReminderTimes`) was not built.
- PRD Q2: 7-day rolling window adopted (FR-2). `PaalalaController._topUpMedicineWindow` extends each medicine+time chain via `Reminder.nextOccurrence`.
- PRD Q3: Basahin now creates the evening-before + morning-of pair via `Reminder.forEventDate`; spoken with `ReplyTemplates.reminderPairSet`.

## Deviations from the plan
- `ReminderRepository.recordAnswer` has no `next` parameter: the window top-up (in `sync()`) creates next occurrences, so answering never inserts one.
- Added `ReminderRepository.latestDailyMedicineReminders()` (window top-up) and `NotificationService.pendingIds()` (cancels alarms whose reminder was deleted or answered).
- `NotificationService` has no `canUseFullScreen`; `PermissionService` already has it.
- `BasahinController` now takes a `PaalalaController` (calls `sync()` after creating reminders). `MainShell` calls `sync()` on start and resume. `pumpAlalay` now settles once so that sync finishes.
- `ReminderAnswer.fromSpoken` (new, in `reminder_response.dart`) maps the voice answer.

## Known issues / limits
- **Pre-existing, not from this feature:** `PinnedConfirm._AnswerButtons` is commented out ([confirm_card.dart:44](../../lib/views/widgets/confirm_card.dart)), so 3 widget tests fail: `basahin_screen_test` (2) and `library_profile_screen_test` (1, "deletes after Oo"). The Basahin date offer and Library delete confirmations show no Oo / Hindi buttons on a phone either. Needs its own fix.
- **Time-zone change (PA-08):** `sync()` re-reads the zone and reschedules, but rows keep their stored instant, so after crossing time zones a reminder fires at the same instant, not the same wall-clock time. Same-zone reboot and clock changes are covered (plugin boot receiver + resume sync). A native `TIMEZONE_CHANGED` receiver was not added (needs the user's OK).
- `python` is not installed here, so `check_replies.py` was not run. New replies were checked by hand (each has "po", ≤ 3 sentences, no dose). Run it where Python exists.
- Unrelated formatting: an early `dart format` on whole folders reformatted 8 files that this feature does not touch (`lib/models/scanned_document.dart`, `test/models/{medicine,memory_and_intent,practice_item}_test.dart`, `test/services/nlp/*_test.dart`). A `git checkout` to undo it was blocked, so those diffs are still in the working tree; discard them before committing if unwanted.
- Notification channels are created at `init()` only for medicine and appointment; bill / custom / home-check reminders use the appointment channel.

## Files touched
- Models: `reminder.dart` (alarmId, forEventDate), `app_settings.dart`, `reminder_response.dart`
- Schema: `services/database/schema.dart` (v3)
- Repositories: `reminder_repository.dart`, `memory_repository.dart`
- Service (new): `services/notification_service.dart`
- Controllers: `paalala_controller.dart` (new), `basahin_controller.dart`
- Views/routes: `views/screens/paalala/paalala_screen.dart` (new), `routes/app_routes.dart`, `main_shell.dart`, `features_screen.dart`
- App: `app.dart`, `main.dart`, `utils/reply_templates.dart`
- Android: `AndroidManifest.xml` (boot permission, receivers, showWhenLocked/turnScreenOn)
- Tests: `reminder_test`, `schema_migration_test`, `repositories_test`, `paalala_controller_test` (new), `paalala_screen_test` (new), `basahin_controller_test`, helpers `fakes.dart` / `pump_app.dart`

## Validation
```bash
dart format <files you touched>   # not whole folders
flutter analyze
flutter test
flutter test test/architecture/
flutter build apk --debug
```
