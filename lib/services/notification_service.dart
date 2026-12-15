import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder.dart';
import '../utils/logger.dart';
import 'feedback_service.dart';

/// Schedules system alarms for reminders and reports taps on them.
///
/// Abstract so controller tests use a fake. It knows nothing about screens
/// or the database: callers pass primitives (PA-01, PA-03).
abstract class NotificationService {
  /// Sets up the time zone, notification channels and tap handling. Call
  /// once before `runApp`.
  Future<void> init();

  /// Re-reads the phone's time zone so new alarms use local wall time.
  Future<void> refreshTimeZone();

  /// False when the user revoked exact alarms; alarms then fall back to
  /// inexact ones (FR-3). Always true on iOS, which has no such setting.
  Future<bool> canScheduleExact();

  /// The most alarms the platform keeps, or null for no limit. iOS keeps
  /// only 64 pending notifications and silently drops the rest, so callers
  /// schedule the soonest ones up to this number.
  int? get maxPending;

  /// Schedules one alarm. The same [id] replaces an earlier alarm, so
  /// scheduling twice is safe. [title] and [body] never contain a dose.
  Future<void> schedule({
    required int id,
    required int reminderId,
    required DateTime at,
    required ReminderType type,
    required String title,
    required String body,
    required bool exact,
  });

  /// Schedules the Sanayin invitation (SA-01). [daily] repeats it at the same
  /// time every day; the same [id] replaces an earlier one.
  Future<void> schedulePractice({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required bool exact,
    required bool daily,
  });

  Future<void> cancel(Iterable<int> ids);

  /// Ids of alarms that are scheduled and not yet fired, so the controller
  /// can cancel the ones whose reminder no longer exists.
  Future<List<int>> pendingIds();

  /// Reminder ids of notifications tapped while the app is running, or
  /// [practiceTap] for the Sanayin invitation.
  Stream<int> get taps;

  /// The reminder (or [practiceTap]) whose notification started the app, if
  /// any (cold start).
  Future<int?> launchReminderId();

  /// Alarm ids of Sanayin invitations. Far above any reminder alarm id
  /// (`notificationId * 10 + attempt`), so Paalala never cancels them.
  static const int practiceDailyId = 2147483000;
  static const int practiceLaterId = 2147483001;

  /// Emitted by [taps] and [launchReminderId] for a Sanayin notification.
  static const int practiceTap = 0;
}

/// Runs in a background isolate with no navigator or providers: it does
/// nothing, because the Paalala screen handles the answer when it opens.
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {}

/// flutter_local_notifications, timezone and flutter_timezone behind
/// [NotificationService]. The only file that imports them.
class FlutterNotificationService implements NotificationService {
  static const String medicineChannelId = 'paalala_medicine_v1';
  static const String appointmentChannelId = 'paalala_appointment_v1';

  /// iOS's limit of 64 pending notifications, minus the two Sanayin
  /// invitations ([NotificationService.practiceDailyId] and
  /// [NotificationService.practiceLaterId]) and two to spare.
  static const int iosMaxPending = 60;

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// iOS: shown even while AlalAi is open, with sound, and as time-sensitive
  /// so a medicine reminder breaks through Focus (needs the Time Sensitive
  /// Notifications entitlement in ios/Runner/Runner.entitlements). iOS has
  /// no custom vibration patterns or alarm channels.
  static const DarwinNotificationDetails _darwinAlarm =
      DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<int> _taps = StreamController<int>.broadcast();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Stream<int> get taps => _taps.stream;

  @override
  Future<void> init() async {
    tzdata.initializeTimeZones();
    await refreshTimeZone();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_alalai'),
        // Setup asks for the notification permission with a spoken reason
        // (SU-07), so the plugin must not pop the iOS prompt at startup.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = _tapOf(response.payload);
        if (id != null) _taps.add(id);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
    // Channels freeze their sound and vibration once created, so they are
    // versioned (_v1); change a pattern by adding _v2.
    for (final (id, name, pattern) in _channels) {
      await _android?.createNotificationChannel(
        AndroidNotificationChannel(
          id,
          name,
          importance: Importance.max,
          vibrationPattern: Int64List.fromList(pattern.timings),
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    }
  }

  static const List<(String, String, FeedbackPattern)> _channels = [
    (medicineChannelId, 'Paalala sa gamot', FeedbackPattern.medicine),
    (
      appointmentChannelId,
      'Paalala sa lakad at bayarin',
      FeedbackPattern.appointment,
    ),
  ];

  @override
  Future<void> refreshTimeZone() async {
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      // Keeps the previous zone; alarms may be off by the zone difference.
      AppLogger.warn('Time zone unavailable: $e');
    }
  }

  // Web never schedules (below) and iOS has no exact-alarm setting, so
  // there is no exact-alarm limit to report on either.
  @override
  Future<bool> canScheduleExact() async =>
      kIsWeb ||
      _isIOS ||
      (await _android?.canScheduleExactNotifications() ?? false);

  @override
  int? get maxPending => _isIOS ? iosMaxPending : null;

  @override
  Future<void> schedule({
    required int id,
    required int reminderId,
    required DateTime at,
    required ReminderType type,
    required String title,
    required String body,
    required bool exact,
  }) async {
    if (kIsWeb) return _skipOnWeb();
    final medicine = type == ReminderType.medicine;
    final pattern = medicine
        ? FeedbackPattern.medicine
        : FeedbackPattern.appointment;
    return _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          medicine ? medicineChannelId : appointmentChannelId,
          medicine ? _channels[0].$2 : _channels[1].$2,
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          vibrationPattern: Int64List.fromList(pattern.timings),
        ),
        iOS: _darwinAlarm,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
      payload: 'reminder:$reminderId',
    );
  }

  @override
  Future<void> schedulePractice({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required bool exact,
    required bool daily,
  }) async {
    if (kIsWeb) return _skipOnWeb();
    return _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          appointmentChannelId,
          _channels[1].$2,
          importance: Importance.max,
          priority: Priority.max,
          vibrationPattern: Int64List.fromList(FeedbackPattern.reply.timings),
        ),
        // A practice invitation is not urgent: no Focus breakthrough.
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: daily ? DateTimeComponents.time : null,
      title: title,
      body: body,
      payload: 'practice',
    );
  }

  @override
  Future<void> cancel(Iterable<int> ids) async {
    for (final id in ids) {
      await _plugin.cancel(id: id);
    }
  }

  @override
  Future<List<int>> pendingIds() async => [
    for (final p in await _plugin.pendingNotificationRequests()) p.id,
  ];

  @override
  Future<int?> launchReminderId() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return null;
    return _tapOf(details!.notificationResponse?.payload);
  }

  /// shortcut: browsers have no scheduled notifications (zonedSchedule throws
  /// UnsupportedError), so alarms are skipped; Chrome dev testing only, never
  /// ship web.
  static void _skipOnWeb() =>
      AppLogger.info('Alarm not scheduled: web has no scheduled alarms.');

  static int? _tapOf(String? payload) {
    if (payload == 'practice') return NotificationService.practiceTap;
    final parts = (payload ?? '').split(':');
    return parts.length == 2 && parts.first == 'reminder'
        ? int.tryParse(parts.last)
        : null;
  }
}
