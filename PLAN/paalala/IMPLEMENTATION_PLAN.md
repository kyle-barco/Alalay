# Paalala: implementation plan

| | |
|---|---|
| **Status** | In Progress (phases 1–6 built, phase 7 pending) |
| **Requires** | [PRD.md](PRD.md) and [ACCEPTANCE_CRITERIA.md](ACCEPTANCE_CRITERIA.md) at **Approved**, and PRD open questions 1–3 answered, before Phase 1 starts |
| **Last updated** | 2026-11-25 |

Load the `alalay-mvc`, `alalay-safety-and-voice` and `flutter-android-reminders` skills before any phase. Design: [ARCHITECTURE.md](ARCHITECTURE.md) · Schema: [DATA_MODEL.md](DATA_MODEL.md).

## Phase overview

| # | Phase | Status | Depends on | PRD IDs |
|---|---|---|---|---|
| 1 | Model + schema v3 | Done (check pending) | none | PA-05, PA-07, PA-09 |
| 2 | Answer transaction (repositories) | Done (check pending) | 1 | PA-04, PA-06, NF-11 |
| 3 | NotificationService + Android setup | Done (check pending) | 1 | PA-01, PA-02, PA-03 |
| 4 | PaalalaController (answers, sync, reconcile) | Done (check pending) | 2, 3 | PA-04–PA-06, PA-08 |
| 5 | Paalala screen + routing | Done (check pending) | 4 | PA-02, PA-03, PA-04, CC-01, CC-02 |
| 6 | Date reminders (Basahin + settings) | Done (check pending) | 1, 4 | PA-07 |
| 7 | Acceptance + device verification | Not Started | 5, 6 | all |

---

## Phase 1: Model + schema v3

**Objective:** Pure-Dart rules and the PA-07 settings columns, fully unit-tested.

**Files:** `lib/models/reminder.dart` · `lib/models/app_settings.dart` · `lib/services/database/schema.dart` · `lib/repositories/settings_repository.dart` (only if it maps columns by hand) · `test/models/reminder_test.dart` · `test/services/database/schema_migration_test.dart`

**Tasks:**
- [x] 1.1 `Reminder.alarmId(int attempt)` → `notificationId! * 10 + attempt` (0–3). Assert `notificationId` is set
- [x] 1.2 Static helper building the evening-before + morning-of `Reminder` pair for a date, given the two times; skip any already-past member
- [x] 1.3 `AppSettings`: `eveningHour/Minute`, `morningHour/Minute` with `copyWith`, `toMap`, `fromMap`, `validate`, mirroring `practiceHour/practiceMinute`
- [x] 1.4 Schema v3 migration exactly as in DATA_MODEL.md, plus the matching onCreate change

**Tests / validation:**
- [x] `reminder_test.dart`: alarm ID math; pair across month end; pair when evening is already past
- [x] `schema_migration_test.dart`: v2 DB with settings row → v3 keeps values, new columns default
- [x] `flutter analyze` clean · `flutter test` green

**Outcome:** All timing arithmetic lives in models and is tested. Nothing schedules yet.

---

## Phase 2: Answer transaction

**Objective:** One atomic write per answer.

**Files:** `lib/repositories/reminder_repository.dart` · `lib/repositories/memory_repository.dart` · `test/repositories/repositories_test.dart`

**Tasks:**
- [x] 2.1 `MemoryRepository.insertIn(Transaction, Memory)` static, mirroring `ReminderRepository.insertIn` (validate first)
- [x] 2.2 `ReminderRepository.recordAnswer({updated, response, Memory? medicineLog, Reminder? next})`: in one `_db.transaction`, update the reminder, insert the response, optionally insert the memory and the next occurrence. Returns the saved next occurrence

**Tests / validation:**
- [x] Oo on medicine → response + `confirmed` + `medicine_log` memory + next occurrence, all present
- [x] Throwing inside the txn leaves no partial rows
- [x] `flutter analyze` clean · `flutter test` green

**Outcome:** PA-06 data path works without any UI.

---

## Phase 3: NotificationService + Android setup

**Objective:** A testable wrapper around `flutter_local_notifications`. Only this file imports the plugin.

**Files:** `lib/services/notification_service.dart` (new) · `test/helpers/fakes.dart` · `android/app/src/main/AndroidManifest.xml` · `lib/main.dart` (init call only)

**Tasks:**
- [x] 3.1 Abstract `NotificationService` + `FlutterNotificationService`: `init()` (tz setup, skill rule 3), versioned channels `paalala_medicine_v1` / `paalala_appointment_v1` with vibration from `FeedbackPattern` (rule 5), `schedule`, `cancel`, `canScheduleExact`, `canUseFullScreen` (existing system channel), `taps` stream, `launchReminderId()`
- [x] 3.2 `FakeNotifications implements NotificationService` in `test/helpers/fakes.dart`
- [x] 3.3 Manifest: `RECEIVE_BOOT_COMPLETED`, both plugin receivers, `showWhenLocked` + `turnScreenOn` (skill `references/setup-snippets.md`)
- [x] 3.4 `main.dart`: `await notifications.init()` before `runApp`, passed into `AlalayApp`

**Architecture notes:** The service takes primitives (id, time, type, title, body), never a `BuildContext` or repository.

**Tests / validation:**
- [x] `flutter test test/architecture/` passes (only the service imports the plugin)
- [x] `flutter build apk --debug` succeeds (manifest is valid)

**Outcome:** The app can schedule a real alarm, but nothing calls it yet.

---

## Phase 4: PaalalaController

**Objective:** All Paalala decisions in one controller, tested with fakes.

**Files:** `lib/controllers/paalala_controller.dart` (new) · `lib/app.dart` · `lib/utils/reply_templates.dart` · `test/controllers/paalala_controller_test.dart` (new)

**Tasks:**
- [x] 4.1 `sync()`: reconcile (past-last-attempt → `markMissed` + `none` response), top up the medicine window per decision on PRD open question 2, schedule every pending reminder + its 3 repeats, exact or inexact (rule 4). Re-read tz; if it changed, cancel and reschedule all
- [x] 4.2 `open(reminderId)`: load; if not pending → `notPending` state; else `say(question, pattern: medicine|appointment)`
- [x] 4.3 `answer(ReminderAnswer)`: Oo → `recordAnswer` + cancel remaining attempts + schedule next occurrence. Hindi pa / Mamaya na → log + `snooze(now)` + reschedule remaining repeats from now
- [x] 4.4 `confirmNearestMedicine()` via `pendingDueBy` (for CH-09 later; tested now)
- [x] 4.5 New `ReplyTemplates` entries: alert question per type, confirm / snooze replies, exact-alarm-denied explanation ("po", ≤ 3 sentences, no dose)
- [x] 4.6 Wire in `app.dart` (`lazy: false`) and add the `notifications` param on `AlalayApp`

**Tests / validation:**
- [x] Every answer × type; snooze timing from answer time; 3rd snooze → missed; reconcile; tz change → full reschedule; exact denied → inexact + spoken reason
- [x] Uses `FixedClock`, `FakeNotifications`, `FakeTts`, `FakeFeedback`, test DB
- [ ] `check_replies.py` passes (Python missing here; replies checked by hand) · `flutter analyze` clean · `flutter test` green

**Outcome:** Reminders are fully functional headless. PA-04/05/06/08 are provable by tests.

---

## Phase 5: Paalala screen + routing

**Objective:** The visible, multimodal alert.

**Files:** `lib/views/screens/paalala/paalala_screen.dart` (new) · `lib/routes/app_routes.dart` · `lib/views/screens/shell/main_shell.dart` · `lib/main.dart` · `lib/utils/strings_fil.dart` · `test/views/paalala_screen_test.dart` (new)

**Tasks:**
- [x] 5.1 Screen: `CaptionView`, flash animation (theme colors only), Oo / Hindi pa / Mamaya na ≥ `minButtonHeight` with `Semantics`, mic answer via controller
- [x] 5.2 Route `/paalala` → `PaalalaScreen`, reminder id from `RouteSettings.arguments`
- [x] 5.3 Tap routing in `main.dart`: warm (`taps` stream) and cold (`launchReminderId()`) via `AppRoutes.navigatorKey`
- [x] 5.4 `MainShell` resumed → `PaalalaController.sync()`
- [x] 5.5 Remove "coming in Sprint 2" hint for Paalala in `features_screen.dart`

**Tests / validation:**
- [x] Widget test: caption shown, three buttons call controller, no overflow at 2.2× on 360×740
- [x] Existing `home_screen_test.dart` and shell tests still pass
- [x] `flutter analyze` clean · `flutter test` green

**Outcome:** End-to-end flow works on a device.

---

## Phase 6: Date reminders (PA-07)

**Objective:** Bills and appointments alert the evening before and the morning of, at times the senior can change.

**Files:** `lib/controllers/basahin_controller.dart` · `lib/controllers/settings_controller.dart` · `lib/controllers/profile_controller.dart` · `lib/views/screens/profile/profile_screen.dart` (only if open question 1 = yes) · related tests

**Tasks:**
- [x] 6.1 `acceptDateOffer()` inserts the pair from 1.2 instead of one reminder at `defaultReminderHour` (if open question 3 = yes), then calls `PaalalaController.sync()` or an equivalent schedule hook
- [ ] 6.2 `SettingsController.setDateReminderTimes(...)`: NOT built; no Profile UI (PRD Q1 answered: defaults only). Times are read from `SettingsController.update(...)`

**Tests / validation:**
- [x] `basahin_controller_test.dart`: two rows created, past member skipped, spoken reply unchanged
- [ ] `settings_controller_test.dart`: times persist (skipped with 6.2; `basahin_controller_test` covers reading them)
- [x] `flutter analyze` clean · `flutter test` green

**Outcome:** PA-07 met.

---

## Phase 7: Acceptance + device verification

**Tasks:**
- [ ] 7.1 Run the `alalay-acceptance-check` skill (phase 4, Paalala rows) and fill the Evidence column in ACCEPTANCE_CRITERIA.md
- [ ] 7.2 Give the user the device steps from `flutter-android-reminders/references/device-testing.md` (release build, app swiped away, `adb reboot`, full-screen revoked, cold-start tap)
- [ ] 7.3 **Stop.** Wait for the user's phone results and "continue". Then set the README index row to Done

**Outcome:** Paalala is Done.
