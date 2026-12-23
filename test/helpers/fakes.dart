import 'dart:async';

import 'package:alalay/config/prompts.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/document_answer.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/scanned_document.dart';
import 'package:alalay/services/ai/ai_service.dart';
import 'package:alalay/services/ai/gemini_client.dart';
import 'package:alalay/services/ai/local_llm_service.dart';
import 'package:alalay/services/call_service.dart';
import 'package:alalay/services/camera_guidance.dart';
import 'package:alalay/services/camera_service.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:alalay/services/notification_service.dart';
import 'package:alalay/services/ocr_service.dart';
import 'package:alalay/services/permission_service.dart';
import 'package:alalay/services/privacy/lock_service.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/services/tts_service.dart';
import 'package:alalay/services/voice/clip_player.dart';

/// Builds a document from lines, top to bottom.
ScannedDocument docOf(List<String> lines, {DateTime? at}) => ScannedDocument(
  capturedAt: at ?? DateTime(2026, 11, 23, 10),
  lines: [
    for (var i = 0; i < lines.length; i++)
      TextLine(text: lines[i], top: i * 40.0, left: 0, height: 30),
  ],
);

/// Returns queued documents; records which files it "read and deleted".
class FakeOcr extends OcrService {
  final List<ScannedDocument> queue = [];
  final List<String> deletedPaths = [];
  bool fail = false;

  @override
  Future<ScannedDocument> readFile(
    String path, {
    required DateTime capturedAt,
    bool deleteAfter = true,
  }) async {
    try {
      if (fail) throw StateError('OCR failed');
      return queue.isEmpty
          ? ScannedDocument(lines: const [], capturedAt: capturedAt)
          : queue.removeAt(0);
    } finally {
      if (deleteAfter) deletedPaths.add(path);
    }
  }

  @override
  Future<void> dispose() async {}
}

/// A camera with no hardware: capture returns a fixed path.
class FakeCamera extends CameraService {
  FakeCamera() : super(OcrService());

  bool available = true;
  bool _open = false;
  bool _torch = false;
  bool guiding = false;
  String? galleryPath;
  int captures = 0;
  void Function(FrameStats stats)? onStats;

  @override
  bool get isOpen => _open;

  @override
  bool get torchOn => _torch;

  @override
  Future<bool> open() async => _open = available;

  @override
  Future<void> startGuidance(void Function(FrameStats stats) onStats) async {
    guiding = true;
    this.onStats = onStats;
  }

  @override
  Future<void> stopGuidance() async => guiding = false;

  @override
  Future<String?> capture() async {
    captures++;
    guiding = false;
    return '/tmp/capture_$captures.jpg';
  }

  @override
  Future<bool> setTorch(bool on) async {
    _torch = on;
    return true;
  }

  @override
  Future<String?> pickScreenshot() async => galleryPath;

  @override
  Future<void> close() async {
    _open = false;
    guiding = false;
  }
}

/// Lock with an in-memory PIN and a switchable fingerprint result.
class FakeLock extends LockService {
  String? pin;
  bool fingerprint = true;
  bool fingerprintPasses = true;

  @override
  Future<bool> canUseFingerprint() async => fingerprint;

  @override
  Future<bool> authenticate(String reason) async =>
      fingerprint && fingerprintPasses;

  @override
  Future<void> setPin(String pin) async {
    if (!LockService.pinPattern.hasMatch(pin)) throw ArgumentError('bad pin');
    this.pin = pin;
  }

  @override
  Future<bool> hasPin() async => pin != null;

  @override
  Future<bool> checkPin(String pin) async => this.pin == pin;

  @override
  Future<void> clearPin() async => pin = null;

  @override
  Future<Duration> remainingLockout() async => Duration.zero;
}

/// Records numbers sent to the dialer; never dials.
class FakeCalls extends CallService {
  final List<String> opened = [];

  @override
  Future<bool> openDialer(String number) async {
    opened.add(number);
    return true;
  }
}

/// Records what would have been spoken.
class FakeTts implements TtsService {
  final List<String> spoken = [];
  final List<bool> slowerFlags = [];
  AppSettings? applied;
  bool filipinoVoice = true;
  int stops = 0;

  /// When set, the next [speak] waits for it: speech still playing.
  Completer<void>? hold;
  final StreamController<TtsProgress> _progress =
      StreamController<TtsProgress>.broadcast();

  String? get last => spoken.isEmpty ? null : spoken.last;

  @override
  Future<void> applySettings(AppSettings settings) async => applied = settings;

  @override
  Future<void> speak(String text, {bool slower = false}) async {
    spoken.add(text);
    slowerFlags.add(slower);
    await hold?.future;
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Stream<TtsProgress> get progress => _progress.stream;

  @override
  Future<bool> isFilipinoVoiceAvailable() async => filipinoVoice;
}

/// Records the recordings asked for; set [works] to false for a broken file.
class FakeClipPlayer implements ClipPlayer {
  final List<List<String>> played = [];
  final List<double> speeds = [];
  final List<double> volumes = [];
  bool works = true;

  /// When set, [play] waits for it or for [stop]: sound still playing.
  Completer<bool>? hold;

  @override
  Future<bool> play(
    List<String> assets, {
    required double speed,
    required double volume,
  }) async {
    played.add(assets);
    speeds.add(speed);
    volumes.add(volume);
    return await hold?.future ?? works;
  }

  @override
  Future<void> stop() async {
    final waiting = hold;
    hold = null;
    waiting?.complete(true);
  }
}

/// Returns queued results for each listen.
class FakeSpeech implements SpeechService {
  final List<SpeechResult> queue = [];
  bool available = true;
  bool filipinoLocale = true;
  bool? offlineInstalled;
  String? preferredLocale;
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
  Future<FilipinoSpeechSupport> checkFilipinoSupport() async =>
      FilipinoSpeechSupport(
        supported: filipinoLocale,
        offlineInstalled: offlineInstalled,
        preferredLocale: preferredLocale,
      );

  @override
  Future<bool> hasFilipinoLocale() async => filipinoLocale;
}

/// Records scheduled alarms; the map is what Android would have pending.
class FakeNotifications implements NotificationService {
  final Map<int, ({int reminderId, DateTime at, bool exact})> pending = {};
  final List<String> titles = [];
  final StreamController<int> _taps = StreamController<int>.broadcast();
  bool exactAllowed = true;
  int? launchId;
  int zoneRefreshes = 0;

  /// Alarm times of one reminder, soonest first.
  List<DateTime> alarmsOf(int reminderId) =>
      (pending.values.where((p) => p.reminderId == reminderId).toList()
            ..sort((a, b) => a.at.compareTo(b.at)))
          .map((p) => p.at)
          .toList();

  void tap(int reminderId) => _taps.add(reminderId);

  @override
  Future<void> init() async {}

  @override
  Future<void> refreshTimeZone() async => zoneRefreshes++;

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  /// Null = Android (no limit); a number = iOS's pending-notification cap.
  @override
  int? maxPending;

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
    pending[id] = (reminderId: reminderId, at: at, exact: exact);
    titles.add(title);
  }

  /// Sanayin invitations by alarm id.
  final Map<int, ({DateTime at, bool exact, bool daily})> practice = {};

  @override
  Future<void> schedulePractice({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required bool exact,
    required bool daily,
  }) async => practice[id] = (at: at, exact: exact, daily: daily);

  @override
  Future<void> cancel(Iterable<int> ids) async {
    for (final id in ids) {
      pending.remove(id);
      practice.remove(id);
    }
  }

  @override
  Future<List<int>> pendingIds() async => [...pending.keys, ...practice.keys];

  @override
  Stream<int> get taps => _taps.stream;

  @override
  Future<int?> launchReminderId() async => launchId;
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
class FakePermissions implements PermissionService {
  final Map<AppPermission, PermissionState> states = {
    for (final p in AppPermission.values) p: PermissionState.denied,
  };

  /// Refused for good: Android no longer shows the popup.
  final Set<AppPermission> refuse = {};

  /// Refused once: asking again may still work.
  final Set<AppPermission> deny = {};
  final List<AppPermission> requested = [];
  int settingsOpened = 0;

  /// Permissions the fake phone does not have (an iPhone: exact alarms,
  /// battery, full-screen). Empty means an Android phone.
  final Set<AppPermission> notOnThisPhone = {};

  @override
  bool appliesHere(AppPermission permission) =>
      !notOnThisPhone.contains(permission);

  @override
  Future<PermissionState> status(AppPermission permission) async =>
      states[permission]!;

  @override
  Future<PermissionState> request(AppPermission permission) async {
    requested.add(permission);
    states[permission] = refuse.contains(permission)
        ? PermissionState.blocked
        : deny.contains(permission)
        ? PermissionState.denied
        : PermissionState.granted;
    return states[permission]!;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }
}

/// Fake on-device model: settable answer, records what it was asked.
class FakeLocalLlm implements LocalLlmService {
  FakeLocalLlm({this.isAvailable = true, this.isInstalled = true});

  bool isAvailable;
  bool isInstalled;
  String? nextReply;
  bool downloadResult = true;
  bool shouldThrow = false;
  final List<String> questions = [];
  int downloads = 0;
  int removals = 0;
  int cancels = 0;

  @override
  bool get available => isAvailable;

  @override
  Future<bool> installed() async => isInstalled;

  @override
  Future<bool> download({void Function(double progress)? onProgress}) async {
    downloads++;
    onProgress?.call(0.5);
    if (shouldThrow) throw Exception('download failed');
    isInstalled = downloadResult;
    return downloadResult;
  }

  @override
  void cancelDownload() => cancels++;

  @override
  Future<void> remove() async {
    removals++;
    isInstalled = false;
  }

  @override
  Future<String?> reply(
    String question, {
    List<GeminiTurn> history = const [],
  }) async {
    questions.add(question);
    if (shouldThrow) throw Exception('model failed');
    return nextReply;
  }
}

/// Gemini transport that answers with [next], or throws / hangs, and records
/// what it was sent (to check name masking end to end).
class FakeGeminiClient implements GeminiClient {
  String next = '';
  Object? error;
  bool hang = false;
  List<GeminiTurn>? turns;
  Map<String, Object?>? schema;

  @override
  Future<String> generate({
    required String system,
    required List<GeminiTurn> turns,
    Map<String, Object?>? schema,
  }) async {
    this.turns = turns;
    this.schema = schema;
    if (hang) return Completer<String>().future;
    if (error != null) throw error!;
    return next;
  }

  @override
  Future<bool> reachable() async => true;
}

/// Fake AI service for testing intent extraction, multi-turn, and document Q&A.
class FakeAiService implements AiService {
  /// What [reachable] answers: false acts like airplane mode.
  bool online = true;
  ParsedIntent? nextIntent;
  AiDocumentAnswer? nextDocumentAnswer;
  String? nextEverydayReply;
  IntentRequest? lastIntentRequest;
  String? lastOcrText;
  String? lastDocumentQuestion;
  String? lastEverydayQuestion;
  List<GeminiTurn>? lastEverydayHistory;
  int intentCalls = 0;
  bool shouldThrow = false;

  /// Forces a failure reason; otherwise [online] false means [AiFailure.offline].
  AiFailure? failure;

  @override
  AiFailure? get lastFailure => failure ?? (online ? null : AiFailure.offline);

  @override
  Future<bool> reachable() async => online;

  @override
  Future<ParsedIntent?> extractIntent(IntentRequest req) async {
    intentCalls++;
    lastIntentRequest = req;
    if (shouldThrow) throw Exception('AI error');
    return lastFailure == null ? nextIntent : null;
  }

  @override
  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  ) async {
    lastOcrText = ocrText;
    lastDocumentQuestion = question;
    if (shouldThrow) throw Exception('AI error');
    return nextDocumentAnswer;
  }

  @override
  Future<String?> phraseEverydayReply(
    String question, {
    List<GeminiTurn> history = const [],
  }) async {
    lastEverydayQuestion = question;
    lastEverydayHistory = history;
    if (shouldThrow) throw Exception('AI error');
    return lastFailure == null ? nextEverydayReply : null;
  }
}
