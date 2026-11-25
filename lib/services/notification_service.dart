import 'dart:async';
import 'dart:typed_data';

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
  /// inexact ones (FR-3).
  Future<bool> canScheduleExact();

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

  Future<void> cancel(Iterable<int> ids);

  /// Ids of alarms that are scheduled and not yet fired, so the controller
  /// can cancel the ones whose reminder no longer exists.
  Future<List<int>> pendingIds();

  /// Reminder ids of notifications tapped while the app is running.
  Stream<int> get taps;

  /// The reminder whose notification started the app, if any (cold start).
  Future<int?> launchReminderId();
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
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = _reminderIdOf(response.payload);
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

  @override
  Future<bool> canScheduleExact() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  @override
  Future<void> schedule({
    required int id,
    required int reminderId,
    required DateTime at,
    required ReminderType type,
    required String title,
    required String body,
    required bool exact,
  }) {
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
    return _reminderIdOf(details!.notificationResponse?.payload);
  }

  static int? _reminderIdOf(String? payload) {
    final parts = (payload ?? '').split(':');
    return parts.length == 2 && parts.first == 'reminder'
        ? int.tryParse(parts.last)
        : null;
  }
}
