# 2026-12-05: "Sanayin alarm failed" error with an SDK-only stack in Chrome

Tier S. No requirement change. Chrome dev testing only; Android behaviour unchanged.

## Problem

In a Chrome debug run, every time Home opened the console logged `Sanayin alarm failed` with an `UnsupportedError`. The stack was only `dart-sdk/...async_patch.dart` frames. The cause:

- `MainShell` calls `SanayinController.sync()` and `PaalalaController.sync()` on launch and resume.
- Both reach `FlutterNotificationService.schedulePractice` / `schedule`, which call `zonedSchedule`.
- `flutter_local_notifications_web` throws `UnsupportedError('zonedSchedule() is not supported on the web')`.
- The controllers caught and logged it, so the app did not crash, but the log looked like a crash.
- `canScheduleExact()` also returned false on web. That made Paalala speak the Android "exact alarms denied" warning.

## Fix

`lib/services/notification_service.dart`:

- On `kIsWeb`, `schedule` and `schedulePractice` log one info line and return.
- `canScheduleExact()` returns true on web.

This matches the existing web DB shortcut in `app_database.dart`. `cancel`, `pendingIds` and `launchReminderId` already work on web, so they are unchanged.

## Verified

- `flutter analyze`: clean.
- `flutter test`: 532 passed. Architecture tests pass.
- Chrome: Home, Library, Lai and Profile now log no `alalay` errors.
- `kIsWeb` can't be flipped in a VM test, so the guard was checked in Chrome instead.
