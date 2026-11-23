---
name: flutter-android-reminders
description: Build Android reminders in Flutter that fire at the exact time with the app closed and the phone idle, using flutter_local_notifications 23.x, timezone and flutter_timezone. Covers exact-alarm and full-screen-intent permissions on Android 14+, manifest receivers, notification channels and vibration patterns, deterministic notification IDs, pre-scheduled repeats and missed detection, notification-tap routing (including cold start), rescheduling after reboot or a time-zone change, OEM battery killers, and adb-based device testing. Use this whenever you work on Alalay's Paalala module, NotificationService, reminder scheduling, the practice-time alarm, or any Flutter code that must alert a user at a set time, even if the user only says "reminders don't fire", "do phase 4", "add the medicine alarm" or "the alert doesn't open the app".
---

# Exact reminders in Flutter on Android

In Alalay, a reminder that does not fire is a missed medicine. The PRD calls this the
project's largest risk. The usual causes are not Flutter bugs. They are Android 12–14
permission changes, notification channels that froze an old configuration, and
manufacturer battery savers. This skill is written for **flutter_local_notifications
23.0.3, timezone 0.11.2 and flutter_timezone 5.1.1**, the versions pinned in
`pubspec.yaml`. Older blog posts show positional `zonedSchedule` arguments and a
`String` from `getLocalTimezone()`. Both changed.

The relevant requirements are PA-01 to PA-09 and NF-04. Read
`references/setup-snippets.md` for the manifest, Gradle and code you can paste, and
`references/device-testing.md` before you tell the user a reminder works.

## Architecture in Alalay (MVC)

- `lib/services/notification_service.dart` holds an **abstract** `NotificationService`, one of
  the five abstractions the brief allows, with `FlutterNotificationService` as the plugin
  wrapper. It schedules, cancels, reports permission state and exposes taps as a stream. It
  knows nothing about screens.
- The timing rules live in the `Reminder` model: `confirm()`, `snooze()`, `markMissed()`,
  `nextOccurrence`, `repeatInterval = 10 min` and `maxRepeats = 3`. Keep the arithmetic there
  and unit-test it with `FixedClock`.
- `ReminderRepository` persists the rows and `reminder_responses`. `PaalalaController` runs the
  alert flow. The Paalala screen speaks, flashes and vibrates through `say()`. Nothing in the
  notification itself has to carry the multimodal behaviour, because the full-screen intent
  opens the screen and the screen does it.
- Routing a tap to the Paalala screen is the one place where the global
  `AppRoutes.navigatorKey` is used. Handle it in `main.dart` or a small coordinator, not inside
  a controller.

## The rules that make reminders actually fire

1. **Manifest.** Add `RECEIVE_BOOT_COMPLETED` and the plugin's
   `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver`. Since v16 the
   plugin no longer adds these for you. Without them, scheduled notifications show nothing and
   do not survive a reboot. Add `showWhenLocked` and `turnScreenOn` to `MainActivity` so the
   full-screen alert appears over the lock screen. Use `SCHEDULE_EXACT_ALARM`, **not**
   `USE_EXACT_ALARM`: Google Play reserves the latter for alarm-clock and calendar apps.
2. **Gradle.** The plugin needs core library desugaring (already enabled) and `compileSdk` 37 or
   higher. If the build complains, set `compileSdk = 37` in `android/app/build.gradle.kts`.
3. **Time zone first.** Run `tz.initializeTimeZones()`, then
   `tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier))`
   before any scheduling. Otherwise `tz.local` is UTC, and every reminder in the Philippines
   fires eight hours off.
4. **Check exact-alarm permission before every schedule.** `canScheduleExactNotifications()`
   can flip to false whenever the user revokes it. Use `AndroidScheduleMode.exactAllowWhileIdle`
   when it is true. Otherwise use `inexactAllowWhileIdle`, record that the reminder is inexact,
   and have Setup or Settings explain the fix. Never fail silently.
5. **One channel per reminder type, versioned.** On Android 8+, a channel's sound, vibration
   and importance are frozen the first time the channel is created. Later changes in code are
   ignored on phones that already have it. Use ids like `paalala_medicine_v1` and
   `paalala_appointment_v1` (PA-02 needs different vibration per type). Use `Importance.max`,
   `AndroidNotificationCategory.alarm`, `audioAttributesUsage: AudioAttributesUsage.alarm`, and
   a `vibrationPattern` built from the matching `FeedbackPattern`. To change a pattern, bump the
   id to `_v2` and delete the old channel.
6. **Full-screen with a fallback (PA-02, PA-03).** Set `fullScreenIntent: true`. When Android 14
   has revoked full-screen intents (check with the existing `canUseFullScreenIntent` platform
   channel in `MainActivity.kt`), the system shows the same notification as a high-priority
   heads-up with sound and vibration instead. Tapping it must open the Paalala screen. Handle
   **both** `onDidReceiveNotificationResponse` (app running) **and**
   `getNotificationAppLaunchDetails()` (cold start from the tap). Missing the cold-start path is
   the most common reason "the alert doesn't open the app".
7. **Deterministic notification IDs.** Use `reminderId * 10 + attempt` (attempt 0 to 3). Store
   the base in `reminders.notification_id`. You can then cancel exactly one reminder's pending
   repeats without `cancelAll()`.
8. **Pre-schedule the repeats (PA-05).** "No answer" means the app may not be running when the
   repeat is due, so you cannot schedule repeats from Dart at that moment. When a reminder is
   scheduled, also schedule attempts 1–3 at +10, +20 and +30 minutes. "Oo" cancels the
   attempts that have not fired yet. "Mamaya na" or "Hindi pa" logs the answer and calls
   `reminder.snooze(now)`. Then cancel the old attempts and reschedule the remaining ones from
   `now` (+10, +20 …), so the repeat comes 10 minutes after the answer, not after the original
   alert. When the app next opens, **reconcile**: a pending reminder
   whose last attempt is more than 10 minutes in the past is `markMissed()`, with a `none`
   response logged.
9. **Concrete occurrences, rolling window.** Schedule each daily medicine time as concrete
   dated occurrences for the next 7 days, not as `matchDateTimeComponents.time`. Each occurrence
   needs its own repeats, answers and missed status. Top up the window on every app start,
   every resume and every answered reminder. Android caps an app at about 500 pending alarms:
   7 days × doses × 4 attempts fits easily, but count it if the schedule grows.
10. **Reschedule on boot and on clock or time-zone change (PA-08).** The plugin's boot receiver
    restores its own pending alarms after a reboot. A **time-zone** change is not handled: an
    alarm saved as a UTC instant then fires at the old local time. On every app start and on
    `AppLifecycleState.resumed`, re-read the time zone. If it changed, or if the wall clock
    jumped, call `tz.setLocalLocation`, cancel this app's reminder notifications and reschedule
    every pending reminder from the database. The database is the source of truth and the
    plugin's cache is disposable. If the adviser wants this to happen while the app stays
    closed, that needs a native `BroadcastReceiver` for `TIMEZONE_CHANGED` and `TIME_SET`. Ask
    the user before adding native code, and list the gap as a limitation otherwise.
11. **Battery and OEM killers.** Request the battery-optimization exemption in Setup (SU-07).
    Brands common in the Philippines (Xiaomi/Redmi/POCO, OPPO, realme, vivo, Tecno, Infinix,
    Samsung "sleeping apps") also have an autostart or background toggle that no API can grant.
    Tell the user which screen to open on each test phone. https://dontkillmyapp.com has
    per-brand steps.
12. **Text rules still apply.** The title and body name the medicine and ask whether it was
    taken. They never mention a dose (PA-09). The spoken question and caption come from
    `ReplyTemplates`. Date reminders (bills, appointments) fire the evening before and the
    morning of the date (PA-07). Default to 7:00 PM and 8:00 AM, and keep both in settings so
    the senior can change them.

## Answer handling (PA-04, PA-06, CH-09)

- Every answer ("Oo", "Hindi pa", "Mamaya na", or `none` when missed) is written to
  `reminder_responses` with `answered_at`, through the repository and inside a transaction.
- "Oo" on a medicine reminder also writes a `medicine_log` memory, so "Nakainom na ba ako?"
  answers correctly (PA-06). It then cancels the remaining attempts and schedules the next
  occurrence.
- "Nakainom na ako" said in the chatbot does the reverse (CH-09). It finds the pending medicine
  reminder nearest to now, confirms it and cancels its attempts.
- These answers are the senior's confirmation, so they do not need an extra repeat-back. A new
  reminder created from chat or Basahin does need one (CC-03).

## Testing

- **Unit tests** (laptop): scheduling arithmetic in `Reminder` with `FixedClock`, covering
  repeats, the missed status after three attempts, next occurrence across midnight and month
  end, the evening-before and morning-of times, and notification-ID math. Controller tests use
  a `FakeNotifications implements NotificationService` that records schedules and cancels.
- **Device tests** (phone): exact firing with the app swiped away and the screen locked, Doze,
  reboot, time-zone change, full-screen denied, cold-start tap. Use the adb steps in
  `references/device-testing.md`. A reminder is not "working" until it has fired on the real
  phone with the app closed, so report it as "Needs phone check" until the user confirms.
