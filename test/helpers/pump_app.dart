import 'package:alalay/app.dart';
import 'package:alalay/models/app_settings.dart';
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
}

/// Pumps the whole app on a budget-phone-sized screen with fake devices.
Future<TestDevices> pumpAlalay(
  WidgetTester tester, {
  required AppDatabase database,
  required AppSettings settings,
  Size size = const Size(360, 740),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final devices = TestDevices();
  await tester.pumpWidget(
    AlalayApp(
      database: database,
      initialSettings: settings,
      clock: FixedClock(DateTime(2026, 11, 23, 10)),
      tts: devices.tts,
      speech: devices.speech,
      feedback: devices.feedback,
      permissions: devices.permissions,
    ),
  );
  await tester.pump();
  return devices;
}
