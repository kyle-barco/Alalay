import 'dart:async';

import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:alalay/services/permission_service.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/services/tts_service.dart';

/// Records what would have been spoken.
class FakeTts implements TtsService {
  final List<String> spoken = [];
  final List<bool> slowerFlags = [];
  AppSettings? applied;
  bool filipinoVoice = true;
  int stops = 0;
  final StreamController<TtsProgress> _progress =
      StreamController<TtsProgress>.broadcast();

  String? get last => spoken.isEmpty ? null : spoken.last;

  @override
  Future<void> applySettings(AppSettings settings) async => applied = settings;

  @override
  Future<void> speak(String text, {bool slower = false}) async {
    spoken.add(text);
    slowerFlags.add(slower);
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Stream<TtsProgress> get progress => _progress.stream;

  @override
  Future<bool> isFilipinoVoiceAvailable() async => filipinoVoice;
}

/// Returns queued results for each listen.
class FakeSpeech implements SpeechService {
  final List<SpeechResult> queue = [];
  bool available = true;
  bool filipinoLocale = true;
  final List<({String localeId, bool onDevice})> calls = [];

  @override
  Future<bool> init() async => available;

  @override
  Future<SpeechResult> listenOnce({
    required String localeId,
    bool onDevice = false,
    void Function(String partial)? onPartial,
  }) async {
    calls.add((localeId: localeId, onDevice: onDevice));
    final result = queue.isEmpty
        ? const SpeechResult(errorCode: 'error_no_match')
        : queue.removeAt(0);
    if (result.hasText) onPartial?.call(result.text);
    return result;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<bool> hasFilipinoLocale() async => filipinoLocale;
}

/// Records vibration patterns instead of vibrating.
class FakeFeedback extends FeedbackService {
  final List<FeedbackPattern> played = [];

  @override
  Future<void> vibrate(FeedbackPattern pattern) async {
    if (enabled) played.add(pattern);
  }
}

/// Permission states held in a map; request() grants unless told not to.
class FakePermissions extends PermissionService {
  final Map<AppPermission, PermissionState> states = {
    for (final p in AppPermission.values) p: PermissionState.denied,
  };
  final Set<AppPermission> refuse = {};
  final List<AppPermission> requested = [];
  int settingsOpened = 0;

  @override
  Future<PermissionState> status(AppPermission permission) async =>
      states[permission]!;

  @override
  Future<PermissionState> request(AppPermission permission) async {
    requested.add(permission);
    states[permission] = refuse.contains(permission)
        ? PermissionState.blocked
        : PermissionState.granted;
    return states[permission]!;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }
}
