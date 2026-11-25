# Paalala: architecture

| | |
|---|---|
| **Last updated** | 2026-11-25 |

Follows the layering in the `flutter-android-reminders` skill ("Architecture in Alalay"). Platform rules (channels, manifest, ID math, time zone) are in that skill and aren't repeated here.

## Components

| Layer | Class | File | New / existing | Responsibility |
|---|---|---|---|---|
| Model | `Reminder` | [reminder.dart](../../lib/models/reminder.dart) | existing, small additions | State machine (already there); add `alarmId(attempt)` and the date-reminder pair helper |
| Model | `AppSettings` | [app_settings.dart](../../lib/models/app_settings.dart) | existing, 2 fields | PA-07 times (see [DATA_MODEL.md](DATA_MODEL.md)) |
| Repository | `ReminderRepository` | [reminder_repository.dart](../../lib/repositories/reminder_repository.dart) | existing, 1 method | `recordAnswer(...)`: response + status + next occurrence + optional medicine log in **one transaction** |
| Repository | `MemoryRepository` | [memory_repository.dart](../../lib/repositories/memory_repository.dart) | existing, 1 static | `insertIn(txn, memory)`, mirroring `ReminderRepository.insertIn` |
| Service | `NotificationService` / `FlutterNotificationService` | `lib/services/notification_service.dart` | **new** | Init tz, channels per type, `schedule(alarmId, at, type, title, body, exact)`, `cancel(ids)`, `canScheduleExact()`, `canUseFullScreen()`, tap stream + `launchReminderId()` for cold start. Knows nothing about screens or the DB |
| Controller | `PaalalaController` | `lib/controllers/paalala_controller.dart` | **new** | `sync()` (reconcile missed, top up window, reschedule on tz change), `open(reminderId)`, `answer(ReminderAnswer)`, `confirmNearestMedicine()` (for CH-09 later). Uses `SpokenReplyMixin` |
| View | `PaalalaScreen` | `lib/views/screens/paalala/paalala_screen.dart` | **new** | Question, caption (`CaptionView`), flash, three answer buttons (`ConfirmCard` pattern), voice answer |
| Test fake | `FakeNotifications` | [test/helpers/fakes.dart](../../test/helpers/fakes.dart) | **new** | Records schedule/cancel calls |

## Main flow: alert → answer

```mermaid
sequenceDiagram
    participant OS as Android AlarmManager
    participant Main as main.dart / tap handler
    participant Screen as PaalalaScreen
    participant C as PaalalaController
    participant R as ReminderRepository
    participant N as NotificationService
    OS->>Main: full-screen intent / tap (payload = reminderId)
    Main->>Screen: navigatorKey.pushNamed('/paalala', reminderId)
    Screen->>C: open(reminderId)
    C->>R: getById
    C-->>Screen: say(question, pattern: medicine|appointment)
    Screen->>C: answer(oo)
    C->>R: recordAnswer (txn: response, confirm, medicine_log, next occurrence)
    C->>N: cancel(remaining attempts) · schedule(next occurrence + repeats)
    C-->>Screen: say(confirmation) → close
```

## State (`PaalalaController`)
`current` (Reminder?), `phase` (`idle → asking → listening → saved | notPending`), plus `caption` / `isSpeaking` from `SpokenReplyMixin`.

## DI wiring (`lib/app.dart`)
- Services block: `Provider<NotificationService>(create: (_) => notifications ?? FlutterNotificationService())`, plus a new optional `notifications` constructor param on `AlalayApp`, like `tts` / `speech`.
- Controllers block: `ChangeNotifierProvider<PaalalaController>(lazy: false, create: (c) => PaalalaController(reminders:, memories:, notifications:, settings:, tts:, feedback:, speech:, clock:))`. Use `lazy: false` so `sync()` can run at startup.

## Navigation
- [app_routes.dart](../../lib/routes/app_routes.dart): `paalala => const PaalalaScreen()` replaces `ComingSoonScreen`. The reminder id travels as `RouteSettings.arguments`.
- Tap routing uses `AppRoutes.navigatorKey`, set up in `main.dart` after `runApp` (warm: tap stream; cold: `launchReminderId()`). This is the one sanctioned use of the global key (skill).
- `MainShell.didChangeAppLifecycleState`: on `resumed`, call `context.read<PaalalaController>().sync()`.

## External / platform integration
- Manifest: add `RECEIVE_BOOT_COMPLETED`, the plugin's `ScheduledNotificationReceiver` + `ScheduledNotificationBootReceiver`, and `showWhenLocked` / `turnScreenOn` on `MainActivity` (snippets in the skill's `references/setup-snippets.md`).
- Full-screen check reuses the existing `com.alalayai.alalay/system` channel in `MainActivity.kt`. No new native code.
- Privacy: nothing leaves the phone, and no AI call is made.
- **Lock scope:** the Paalala route and `sync()` must never go through `LockGate` (CLAUDE.md privacy rule 4).

## Decisions
- One controller owns both the alert flow and `sync()`. Split out a sync controller only if `PaalalaController` passes ~300 lines.
- Repeats are pre-scheduled at schedule time (skill rule 8), because Dart may not be running when "no answer" happens.
- The DB is the source of truth. On tz change: cancel this app's reminder alarms and reschedule from `listPending()`.
