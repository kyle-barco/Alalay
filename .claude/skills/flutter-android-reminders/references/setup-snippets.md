# Setup snippets (flutter_local_notifications 23.0.3)

Adapt these to the project. Do not paste them blindly. Check the existing
`AndroidManifest.xml` and `MainActivity.kt` first, because Alalay already declares most
permissions and has a `com.alalayai.alalay/system` channel with `canUseFullScreenIntent` and
`openFullScreenIntentSettings`.

## AndroidManifest.xml

Inside `<manifest>`, next to the existing permissions:

```xml
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
<!-- Already present in Alalay: POST_NOTIFICATIONS, SCHEDULE_EXACT_ALARM,
     USE_FULL_SCREEN_INTENT, REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, VIBRATE.
     Do NOT add USE_EXACT_ALARM (Play policy: alarm/calendar apps only). -->
```

On the existing `<activity android:name=".MainActivity" …>`, add:

```xml
android:showWhenLocked="true"
android:turnScreenOn="true"
```

Inside `<application>`:

```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED" />
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
        <action android:name="android.intent.action.QUICKBOOT_POWERON" />
        <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
    </intent-filter>
</receiver>
<!-- Only if you add notification action buttons (e.g. "Oo" on the heads-up): -->
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver" />
```

## android/app/build.gradle.kts

Desugaring is already on. If the build reports a compileSdk error:

```kotlin
android {
    compileSdk = 37   // flutter_local_notifications 23 minimum
}
```

## Startup (main.dart): order matters

```dart
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ... database, settings, Firebase (AI phase) ...

  tzdata.initializeTimeZones();
  final zone = await FlutterTimezone.getLocalTimezone();   // TimezoneInfo in v5
  tz.setLocalLocation(tz.getLocation(zone.identifier));    // "Asia/Manila"

  final notifications = FlutterNotificationService();
  await notifications.init();                    // plugin.initialize(...)
  final launch = await notifications.launchPayload(); // cold-start tap, may be null

  runApp(AlalayApp(/* ... */, notifications: notifications, initialPayload: launch));
}
```

## Plugin initialization (inside FlutterNotificationService)

```dart
final _plugin = FlutterLocalNotificationsPlugin();
final _taps = StreamController<String>.broadcast();

Future<void> init() async {
  await _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
    onDidReceiveNotificationResponse: (r) {
      if (r.payload != null) _taps.add(r.payload!);
    },
    onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
  );
}

Future<String?> launchPayload() async {
  final details = await _plugin.getNotificationAppLaunchDetails();
  return (details?.didNotificationLaunchApp ?? false)
      ? details!.notificationResponse?.payload
      : null;
}

AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
    .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

Future<bool> canScheduleExact() async =>
    await _android?.canScheduleExactNotifications() ?? false;
```

The background handler must be a **top-level** function, annotated so tree-shaking keeps it:

```dart
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  // Runs in a background isolate: no providers, no navigator. Keep it empty
  // or minimal; the answer is handled when the Paalala screen opens.
}
```

## Channel details per type

```dart
AndroidNotificationDetails _details(ReminderType type) {
  final (id, name, pattern) = switch (type) {
    ReminderType.medicine => ('paalala_medicine_v1', 'Paalala sa gamot', FeedbackPattern.medicine),
    ReminderType.appointment => ('paalala_appointment_v1', 'Paalala sa lakad', FeedbackPattern.appointment),
    ReminderType.bill => ('paalala_bill_v1', 'Paalala sa bayarin', FeedbackPattern.appointment),
    ReminderType.custom => ('paalala_custom_v1', 'Ibang paalala', FeedbackPattern.appointment),
  };
  return AndroidNotificationDetails(
    id, name,
    importance: Importance.max,
    priority: Priority.max,
    category: AndroidNotificationCategory.alarm,
    fullScreenIntent: true,
    audioAttributesUsage: AudioAttributesUsage.alarm,
    enableVibration: true,
    vibrationPattern: Int64List.fromList(pattern.timings), // from FeedbackPattern
    autoCancel: true,
  );
}
```

`FeedbackPattern.medicine` and `FeedbackPattern.appointment` already exist in
`lib/services/feedback_service.dart`, and they differ as PA-02 requires. Each exposes `timings`.

## Scheduling one occurrence with its repeats

```dart
Future<void> scheduleReminder(Reminder r, String title, String body) async {
  final exact = await canScheduleExact();
  final mode = exact
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;
  for (var attempt = r.attempts; attempt <= Reminder.maxRepeats; attempt++) {
    final at = r.dueAt.add(Reminder.repeatInterval * (attempt - r.attempts));
    await _plugin.zonedSchedule(                // named arguments in v23
      id: r.notificationId! * 10 + attempt,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: NotificationDetails(android: _details(r.type)),
      androidScheduleMode: mode,
      title: title,
      body: body,                               // never a dose (PA-09)
      payload: 'reminder:${r.id}:$attempt',
    );
  }
}

Future<void> cancelReminder(Reminder r) async {
  for (var a = 0; a <= Reminder.maxRepeats; a++) {
    await _plugin.cancel(id: r.notificationId! * 10 + a);
  }
}
```

In v23, `zonedSchedule`, `cancel(id:)` and `initialize(settings:)` all take named parameters.
Old tutorials that pass them positionally will not compile.

## Exact alarm and full-screen permission requests

- Exact alarms: `_android?.requestExactAlarmsPermission()` opens the system screen on Android 14+.
  Alalay's `PermissionService` uses `permission_handler`'s `Permission.scheduleExactAlarm`. Keep
  one path, not both.
- Full-screen: use the existing `canUseFullScreenIntent` / `openFullScreenIntentSettings` platform
  channel. `_android?.requestFullScreenIntentPermission()` is an alternative.
