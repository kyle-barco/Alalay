import 'dart:async';

import 'package:alalay/controllers/assistant_bubble_controller.dart';
import 'package:alalay/models/app_permission.dart';
import 'package:alalay/controllers/lai_controller.dart';
import 'package:alalay/controllers/paalala_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/controllers/shell_controller.dart';
import 'package:alalay/controllers/spoken_reply_mixin.dart';
import 'package:alalay/repositories/chat_repository.dart';
import 'package:alalay/repositories/family_repository.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:alalay/services/nlp/date_parser.dart';
import 'package:alalay/services/nlp/offline_intent_parser.dart';
import 'package:alalay/services/nlp/safety_rules.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/services/tts_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

/// A screen controller that speaks, like Library or Profile.
class _Speaker extends ChangeNotifier with SpokenReplyMixin {
  _Speaker(this.tts, this.feedback);

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;

  bool inline = false;

  @override
  bool get captionInline => inline;
}

void main() {
  const hold = Duration(milliseconds: 40);
  late AppDatabase database;
  late MemoryRepository memories;
  late FakeTts tts;
  late FakeSpeech speech;
  late LaiController lai;
  late ShellController shell;
  late _Speaker library;
  late AssistantBubbleController bubble;
  late ChatRepository chat;

  setUp(() async {
    database = await openTestDatabase();
    final clock = FixedClock(DateTime(2026, 11, 23, 10));
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    final reminders = ReminderRepository(database, clock);
    tts = FakeTts();
    speech = FakeSpeech();
    final feedback = FakeFeedback();
    final settingsRepo = SettingsRepository(database);
    final settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
    lai = LaiController(
      memories: memories,
      reminders: reminders,
      family: FamilyRepository(database),
      chat: chat = ChatRepository(database),
      settings: settings,
      paalala: PaalalaController(
        reminders: reminders,
        medicines: MedicineRepository(database, clock),
        notifications: FakeNotifications(),
        settings: settings,
        speech: speech,
        tts: tts,
        feedback: feedback,
        clock: clock,
      ),
      permissions: FakePermissions()
        ..states[AppPermission.microphone] = PermissionState.granted,
      speech: speech,
      calls: FakeCalls(),
      safety: const SafetyRules(),
      parser: const OfflineIntentParser(DateParser()),
      clock: clock,
      tts: tts,
      feedback: feedback,
    );
    shell = ShellController();
    library = _Speaker(tts, feedback);
    bubble = AssistantBubbleController(
      lai: lai,
      shell: shell,
      sources: [library],
      hold: hold,
    );
  });

  tearDown(() async {
    bubble.dispose();
    await database.close();
  });

  Future<void> waitPastHold() =>
      Future<void>.delayed(hold + const Duration(milliseconds: 40));

  test('a new spoken reply floats, then hides a while after speech ends '
      '(CC-01)', () async {
    expect(bubble.visible, isFalse);
    await library.say('Wala pa pong naitala.');
    expect(bubble.visible, isTrue);
    expect(bubble.text, 'Wala pa pong naitala.');
    await waitPastHold();
    expect(bubble.visible, isFalse);
  });

  test('never on the Lai tab or in Setup; shown on an opened screen even '
      'when the shell is on Lai', () async {
    shell.select(AppTab.lai);
    await library.say('Opo');
    expect(bubble.visible, isFalse);

    bubble.setScreen(onShell: false, inSetup: false);
    expect(bubble.visible, isTrue);

    bubble.setScreen(onShell: false, inSetup: true);
    expect(bubble.visible, isFalse);
  });

  test('a tap goes slower, then stops, then repeats (CC-02)', () async {
    tts.hold = Completer<void>();
    unawaited(library.say('Isa pa po'));
    await Future<void>.delayed(Duration.zero);
    expect(bubble.action, CaptionAction.slower);

    unawaited(bubble.tap());
    await Future<void>.delayed(Duration.zero);
    expect(tts.slowerFlags.last, isTrue);
    expect(bubble.action, CaptionAction.stop);

    await bubble.tap();
    expect(tts.stops, greaterThan(0));
    expect(bubble.action, CaptionAction.repeat);

    tts.hold!.complete();
    tts.hold = null;
    await bubble.tap();
    expect(tts.spoken.last, 'Isa pa po');
    expect(tts.slowerFlags.last, isFalse);
  });

  test('a drag down hides it at once and stops the voice', () async {
    tts.hold = Completer<void>();
    unawaited(library.say('Mahaba pong sagot'));
    await Future<void>.delayed(Duration.zero);
    final stops = tts.stops;
    await bubble.dismiss();
    expect(bubble.visible, isFalse);
    expect(tts.stops, greaterThan(stops));
    tts.hold!.complete();
  });

  test('a screen that shows its own caption is left alone', () async {
    library.inline = true;
    await library.say('Itapat po ang camera');
    expect(bubble.visible, isFalse);
  });

  test('a save asked from another tab waits for Oo / Hindi; a drag down '
      'saves nothing (CC-03)', () async {
    await lai.handle('Tandaan mo, nasa mesa ang salamin ko');
    expect(bubble.visible, isTrue);
    expect(bubble.asking, isTrue);
    await waitPastHold();
    expect(bubble.visible, isTrue, reason: 'stays until answered');

    await bubble.dismiss();
    expect(bubble.visible, isFalse);
    expect(lai.pendingQuestion, isNull);
    expect(await memories.listActive(), isEmpty);
  });

  test('the Lai button talks in place on other tabs; a drag up opens the '
      'chat (CH-01)', () async {
    speech.queue.add(const SpeechResult(text: 'kumusta'));
    await bubble.laiButtonTapped();
    expect(speech.calls, hasLength(1));
    expect(shell.tab, AppTab.home);

    bubble.openChat();
    expect(shell.tab, AppTab.lai);
    // On the chat page the same button is its mic.
    speech.queue.add(const SpeechResult(text: 'kumusta ulit'));
    await bubble.laiButtonTapped();
    expect(speech.calls, hasLength(2));
  });

  test('what another screen says joins Lai chat as an Abiso notice, '
      'once; Lai own replies are not doubled (FR-5)', () async {
    await library.say('Wala pa pong naitala.');
    await library.repeatCaption();
    // The notice is saved without being awaited; wait for the database.
    for (
      var i = 0;
      i < 100 && !lai.messages.any((m) => m.notice && m.id != null);
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final notices = lai.messages.where((m) => m.notice).toList();
    expect(notices.map((m) => m.text), ['Wala pa pong naitala.']);
    expect(lai.sessionId, isNotNull, reason: 'same session as the chat');
    final stored = await chat.messages(lai.sessionId!);
    expect(stored.single.notice, isTrue);

    speech.queue.add(const SpeechResult(text: 'kumusta'));
    await bubble.laiButtonTapped();
    expect(lai.messages.where((m) => m.notice), hasLength(1));
  });
}
