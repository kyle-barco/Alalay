import 'package:alalay/app.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/ai/ai_service.dart';
import 'package:alalay/services/ai/gemini_client.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Fakes used by a pumped app, for assertions.
class TestDevices {
  final FakeTts tts = FakeTts();
  final FakeSpeech speech = FakeSpeech();
  final FakeFeedback feedback = FakeFeedback();
  final FakePermissions permissions = FakePermissions();
  final FakeOcr ocr = FakeOcr();
  final FakeCamera camera = FakeCamera();
  final FakeLock lock = FakeLock();
  final FakeCalls calls = FakeCalls();
  final FakeNotifications notifications = FakeNotifications();
}

/// Lets real database I/O (sqflite on FFI runs outside the fake clock)
/// finish, pumping frames in between. Give it real milliseconds: tests run
/// in parallel and a zero-length window is not always enough.
Future<void> settle(WidgetTester tester, {int rounds = 12}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
}

/// Settles until [finder] finds something (or about two real seconds pass),
/// for screens that load from the database.
Future<void> settleUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
    await settle(tester, rounds: 1);
  }
  await settle(tester, rounds: 2);
}

/// Pumps the whole app on a budget-phone-sized screen with fake devices.
Future<TestDevices> pumpAlalay(
  WidgetTester tester, {
  required AppDatabase database,
  required AppSettings settings,
  Size size = const Size(360, 740),
  TestDevices? devices,
  AiService? ai,
  GeminiClient? gemini,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final d = devices ?? TestDevices();
  await tester.pumpWidget(
    AlalayApp(
      database: database,
      initialSettings: settings,
      clock: FixedClock(DateTime(2026, 11, 23, 10)),
      tts: d.tts,
      speech: d.speech,
      feedback: d.feedback,
      permissions: d.permissions,
      ocr: d.ocr,
      camera: d.camera,
      lock: d.lock,
      calls: d.calls,
      notifications: d.notifications,
      ai: ai,
      gemini: gemini,
    ),
  );
  await tester.pump();
  // The shell syncs reminder alarms on start; let that database work finish.
  await settle(tester);
  return d;
}
