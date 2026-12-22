import 'package:alalay/controllers/lai_controller.dart';
import 'package:alalay/controllers/paalala_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/document_answer.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/chat_repository.dart';
import 'package:alalay/repositories/family_repository.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/ai/ai_service.dart';
import 'package:alalay/services/call_service.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/date_parser.dart';
import 'package:alalay/services/nlp/offline_intent_parser.dart';
import 'package:alalay/services/nlp/safety_rules.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late MemoryRepository memories;
  late ReminderRepository reminders;
  late FakeTts tts;
  late FakeSpeech speech;
  late FakeCalls calls;
  late LaiController c;
  late FamilyRepository cFamily;
  late ChatRepository chat;
  late SettingsController cSettings;
  late PaalalaController cPaalala;
  late FakePermissions cPermissions;
  late FakeFeedback cFeedback;
  final clock = FixedClock(DateTime(2026, 11, 23, 10));

  /// The newest Lai session on disk, oldest message first.
  Future<List<LaiMessage>> stored() async {
    final s = await chat.latest();
    return s == null ? [] : chat.messages(s.id!, limit: 1000);
  }

  setUp(() async {
    database = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    reminders = ReminderRepository(database, clock);
    tts = FakeTts();
    speech = FakeSpeech();
    calls = FakeCalls();
    cFeedback = FakeFeedback();
    cPermissions = FakePermissions();
    cFamily = FamilyRepository(database);
    chat = ChatRepository(database);
    final settingsRepo = SettingsRepository(database);
    cSettings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      cFeedback,
    );
    cPaalala = PaalalaController(
      reminders: reminders,
      medicines: MedicineRepository(database, clock),
      notifications: FakeNotifications(),
      settings: cSettings,
      speech: speech,
      tts: tts,
      feedback: cFeedback,
      clock: clock,
    );
    c = LaiController(
      memories: memories,
      reminders: reminders,
      family: cFamily,
      chat: chat,
      settings: cSettings,
      paalala: cPaalala,
      permissions: cPermissions,
      speech: speech,
      calls: calls,
      safety: const SafetyRules(),
      parser: const OfflineIntentParser(DateParser()),
      clock: clock,
      tts: tts,
      feedback: cFeedback,
    );
  });

  tearDown(() => database.close());

  Future<void> saveGlasses() async {
    await c.handle('Tandaan mo, nasa mesa ang salamin ko');
    await c.confirm();
  }

  test('CC-03: a save is repeated back and written only after Oo', () async {
    await c.handle('Tandaan mo, nasa mesa ang salamin ko');
    expect(c.pendingQuestion, contains('salamin'));
    expect(await memories.listActive(), isEmpty);

    await c.handle('oo po');
    expect(c.pendingQuestion, isNull);
    final saved = await memories.listActive();
    expect(saved.single.item, 'salamin');
    expect(saved.single.place, contains('mesa'));
  });

  test(
    'forget drops the chat and the last save after "Burahin lahat"',
    () async {
      await saveGlasses();
      expect(c.messages, isNotEmpty);
      expect(c.lastMemory, isNotNull);

      c.forget();

      expect(c.messages, isEmpty);
      expect(c.lastMemory, isNull);
      expect(c.pendingQuestion, isNull);
    },
  );

  test('CC-03: Hindi saves nothing', () async {
    await c.handle('Tandaan mo, nasa mesa ang salamin ko');
    await c.cancel();
    expect(await memories.listActive(), isEmpty);
    expect(c.caption, ReplyTemplates.cancelled);
  });

  test('CH-04 and CH-05: recall finds the record by a synonym', () async {
    await saveGlasses();
    await c.handle('Nasaan ang antipara ko?');
    expect(c.caption, contains('mesa'));
  });

  test('CC-04: nothing matches, so the fixed sentence is the reply', () async {
    await c.handle('Nasaan ang susi ko?');
    expect(c.caption, ReplyTemplates.notFound);
  });

  test('CH-08: delete asks first, then removes after Oo', () async {
    await saveGlasses();
    await c.handle('Burahin mo yung salamin');
    expect(c.pendingQuestion, isNotNull);
    expect(await memories.listActive(), hasLength(1));
    await c.confirm();
    expect(await memories.listActive(), isEmpty);
  });

  test('CH-08: "Mali, nasa ..." edits the last record after Oo', () async {
    await saveGlasses();
    await c.handle('Mali, nasa kusina pala');
    await c.confirm();
    expect((await memories.listActive()).single.place, contains('kusina'));
  });

  test('CH-09: Nakainom na ako saves a medicine log after Oo', () async {
    await c.handle('Nakainom na ako');
    expect(await memories.listActive(), isEmpty);
    await c.confirm();
    final saved = await memories.listActive();
    expect(saved.single.category, MemoryCategory.medicineLog);
  });

  test('CH-07: a reminder is created only after Oo', () async {
    await c.handle('Paalalahanan mo ako uminom ng gamot bukas ng alas tres');
    expect(c.pendingQuestion, isNotNull);
    expect(await reminders.listPending(), isEmpty);
    await c.confirm();
    expect(await reminders.listPending(), hasLength(1));
  });

  test(
    'CC-05: guarded medical phrases are refused and nothing is saved',
    () async {
      for (final phrase in [
        'Ilang tableta ng gamot ang iinumin ko?',
        'Pwede ba akong uminom ng dalawa?',
        'Ano ang gamot sa sakit ng ulo?',
      ]) {
        await c.handle(phrase);
        expect(c.caption, ReplyTemplates.medicalRefusal, reason: phrase);
      }
      expect(await memories.listActive(), isEmpty);
    },
  );

  test(
    'CH-11: urgent words raise the alert; the app never dials itself',
    () async {
      for (final phrase in ['Masakit ang dibdib ko', 'Nahihilo ako']) {
        c.dismissUrgent();
        await c.handle(phrase);
        expect(c.urgent, isTrue, reason: phrase);
        expect(c.caption, ReplyTemplates.urgent);
      }
      expect(calls.opened, isEmpty);
      await c.call911();
      expect(calls.opened, [CallService.emergencyNumber]);
    },
  );

  test('CH-01 and CH-02: listen shows what was heard, then acts', () async {
    speech.queue.add(const SpeechResult(text: 'Nasaan ang susi ko?'));
    await c.listen();
    expect(c.heard, 'Nasaan ang susi ko?');
    expect(c.caption, ReplyTemplates.notFound);
  });

  test('"buksan ang Paalala" asks the view to open that screen', () async {
    await c.handle('Lai, buksan ang Paalala');
    expect(c.screenRequest, AppScreen.paalala);
    expect(c.caption, ReplyTemplates.cmdNavPaalala);
  });

  test('nothing heard asks to repeat', () async {
    await c.listen();
    expect(c.caption, ReplyTemplates.pakiulit);
  });

  test(
    'the chat keeps what was said and what Lai answered, oldest first',
    () async {
      await c.handle('Nasaan ang susi ko?');
      expect(c.messages.map((m) => m.kind), [
        LaiMessageKind.user,
        LaiMessageKind.reply,
      ]);
      expect(c.messages.first.text, 'Nasaan ang susi ko?');
      expect(c.messages.last.text, ReplyTemplates.notFound);
    },
  );

  test('a medical question is answered as a guard message', () async {
    await c.handle('Ilang tableta ng gamot ang iinumin ko?');
    expect(c.messages.last.kind, LaiMessageKind.guard);
  });

  test(
    'a confirmed save becomes a saved message carrying the memory',
    () async {
      await c.handle('Tandaan mo, nasa mesa ang salamin ko');
      expect(c.messages.last.kind, LaiMessageKind.ask);
      await c.confirm();
      expect(c.messages.last.kind, LaiMessageKind.saved);
      expect(c.messages.last.savedCategory, MemoryCategory.itemLocation);
      expect(c.lastMemory, isNotNull);
    },
  );

  test('"Mali" asks before deleting the last save, then deletes it', () async {
    await saveGlasses();
    await c.undoLastSave();
    expect(c.pendingQuestion, isNotNull);
    expect(await memories.listActive(), hasLength(1), reason: 'not yet');
    await c.confirm();
    expect(await memories.listActive(), isEmpty);
  });

  test('"Mali" with nothing saved says nothing was found', () async {
    await c.undoLastSave();
    expect(c.caption, ReplyTemplates.notFound);
  });

  test('the chat keeps at most 100 entries, also on disk', () async {
    for (var i = 0; i < 60; i++) {
      await c.handle('Nasaan ang susi ko?');
    }
    expect(c.messages, hasLength(100));
    expect(await stored(), hasLength(100));
  });

  LaiController createLaiWithAi(FakeAiService fakeAi) {
    return LaiController(
      memories: memories,
      reminders: reminders,
      family: cFamily,
      chat: chat,
      settings: cSettings,
      paalala: cPaalala,
      permissions: cPermissions,
      speech: speech,
      calls: calls,
      safety: const SafetyRules(),
      parser: const OfflineIntentParser(DateParser()),
      clock: clock,
      tts: tts,
      feedback: cFeedback,
      ai: fakeAi,
    );
  }

  test(
    'CH-06: AI resolves follow-up question using conversation turns',
    () async {
      final fakeAi = FakeAiService();
      final laiWithAi = createLaiWithAi(fakeAi);

      // Save key memory first
      await memories.save(
        Memory(
          category: MemoryCategory.itemLocation,
          item: 'susi',
          place: 'bulsa',
          createdAt: clock.now(),
          source: MemorySource.lai,
        ),
      );

      // 1st turn: senior asks where the glasses are
      await laiWithAi.handle('Nasaan ang salamin ko?');

      // 2nd turn: senior asks follow-up "Eh yung susi?"
      fakeAi.nextIntent = const ParsedIntent(
        intent: IntentType.recall,
        item: 'susi',
        originalText: 'Eh yung susi?',
        path: IntentPath.ai,
      );

      await laiWithAi.handle('Eh yung susi?');

      expect(fakeAi.lastIntentRequest?.history, isNotEmpty);
      expect(
        fakeAi.lastIntentRequest?.history.first,
        contains('Nasaan ang salamin ko?'),
      );
      expect(laiWithAi.caption, contains('bulsa'));
    },
  );

  test('CC-05: a health complaint Gemini marks medical_advice is refused, '
      'not answered with Pakiulit', () async {
    final fakeAi = FakeAiService()
      ..nextIntent = const ParsedIntent(
        intent: IntentType.medicalAdvice,
        originalText: 'Saket ulo',
        path: IntentPath.ai,
      );
    final laiWithAi = createLaiWithAi(fakeAi);

    await laiWithAi.handle('Saket ulo');

    expect(laiWithAi.messages.last.kind, LaiMessageKind.guard);
    expect(laiWithAi.caption, ReplyTemplates.medicalRefusal);
  });

  test('CH-11: Gemini urgent intent opens the urgent alert', () async {
    final fakeAi = FakeAiService()
      ..nextIntent = const ParsedIntent(
        intent: IntentType.urgent,
        originalText: 'Natumba ako sa banyo',
        path: IntentPath.ai,
      );
    final laiWithAi = createLaiWithAi(fakeAi);

    await laiWithAi.handle('Natumba ako sa banyo');

    expect(laiWithAi.urgent, isTrue);
    expect(laiWithAi.caption, ReplyTemplates.urgent);
  });

  test('CH-10: everyday question returns AI reply when online', () async {
    final fakeAi = FakeAiService();
    fakeAi.nextEverydayReply = 'Medyo maulap po ang panahon ngayon.';
    fakeAi.nextIntent = const ParsedIntent(
      intent: IntentType.everydayQuestion,
      originalText: 'Uulan ba ngayon?',
      path: IntentPath.ai,
    );

    final laiWithAi = createLaiWithAi(fakeAi);

    await laiWithAi.handle('Uulan ba ngayon?');
    expect(laiWithAi.caption, 'Medyo maulap po ang panahon ngayon.');
  });

  test(
    'CH-10: everyday question falls back to offline template if AI fails',
    () async {
      final fakeAi = FakeAiService();
      fakeAi.nextIntent = const ParsedIntent(
        intent: IntentType.everydayQuestion,
        originalText: 'Uulan ba ngayon?',
        path: IntentPath.ai,
      );
      fakeAi.shouldThrow = true;

      final laiWithAi = createLaiWithAi(fakeAi);

      // When phraseEverydayReply fails, Lai says so and offers a retry.
      fakeAi.shouldThrow = false;
      fakeAi.nextIntent = const ParsedIntent(
        intent: IntentType.everydayQuestion,
        originalText: 'Uulan ba ngayon?',
        path: IntentPath.ai,
      );
      fakeAi.nextEverydayReply =
          null; // AI returns null (offline / failed to phrase)

      await laiWithAi.handle('Uulan ba ngayon?');
      expect(laiWithAi.caption, ReplyTemplates.aiFailed);
      expect(laiWithAi.messages.last.failed, isTrue);
    },
  );

  group('online and offline', () {
    test('the phone answers the time without Gemini, even offline', () async {
      final fakeAi = FakeAiService()..online = false;
      final lai = createLaiWithAi(fakeAi);
      await lai.handle('Anong oras na po?');
      expect(lai.caption, ReplyTemplates.localTime(clock.now()));
      expect(fakeAi.intentCalls, 0);
      expect(lai.messages.last.fallback, isFalse);
    });

    test("today's reminders are read from the phone", () async {
      await reminders.insert(
        Reminder(
          type: ReminderType.appointment,
          title: 'magpa-check-up',
          dueAt: DateTime(2026, 11, 23, 15),
        ),
      );
      await c.handle('Ano ang paalala ko ngayon?');
      expect(c.caption, contains('magpa-check-up'));
    });

    test('offline rules answer and the reply is tagged as offline', () async {
      final fakeAi = FakeAiService()..online = false;
      final lai = createLaiWithAi(fakeAi);
      await lai.handle('Nasaan ang susi ko?');
      expect(lai.caption, ReplyTemplates.notFound);
      expect(lai.messages.last.fallback, isTrue);
      expect(lai.online, isFalse);
    });

    test(
      'the real request decides: a failed DNS check does not block Gemini',
      () async {
        final fakeAi = FakeAiService()
          ..nextIntent = const ParsedIntent(
            intent: IntentType.everydayQuestion,
            originalText: 'Uulan ba bukas?',
            path: IntentPath.ai,
          )
          ..nextEverydayReply = 'Hindi ko po alam ang panahon bukas.';
        final lai = createLaiWithAi(fakeAi);
        await lai.refreshStatus();
        await lai.handle('Uulan ba bukas?');
        expect(fakeAi.intentCalls, 1);
        expect(lai.caption, 'Hindi ko po alam ang panahon bukas.');
        expect(lai.online, isTrue);
      },
    );

    test(
      'each failure gets its own reply, and a rejected key is not "offline"',
      () async {
        final expected = {
          AiFailure.timeout: ReplyTemplates.aiSlow,
          AiFailure.notConfigured: ReplyTemplates.aiNotConfigured,
          AiFailure.rejected: ReplyTemplates.aiKeyProblem,
          AiFailure.limited: ReplyTemplates.aiBusy,
        };
        for (final entry in expected.entries) {
          final fakeAi = FakeAiService()..failure = entry.key;
          final lai = createLaiWithAi(fakeAi);
          await lai.handle('Uulan ba bukas?');
          expect(lai.caption, entry.value, reason: entry.key.name);
          expect(lai.messages.last.failed, isTrue);
          expect(lai.online, entry.key.serverReached, reason: entry.key.name);
        }
      },
    );

    test('online answers from Gemini are not tagged', () async {
      final fakeAi = FakeAiService()
        ..nextIntent = const ParsedIntent(
          intent: IntentType.everydayQuestion,
          originalText: 'Uulan ba bukas?',
          path: IntentPath.ai,
        )
        ..nextEverydayReply = 'Hindi ko po alam ang panahon bukas.';
      final lai = createLaiWithAi(fakeAi);
      await lai.handle('Uulan ba bukas?');
      expect(lai.online, isTrue);
      expect(lai.messages.last.fallback, isFalse);
      expect(lai.messages.last.failed, isFalse);
    });

    test('an offline question can be retried once online, with the chat as context', () async {
      final fakeAi = FakeAiService()..online = false;
      final lai = createLaiWithAi(fakeAi);
      await lai.handle('Nasaan ang susi ko?');
      await lai.handle('Uulan ba bukas?');
      final failed = lai.messages.last;
      expect(failed.text, ReplyTemplates.offlineNeedInternet);
      expect(failed.failed, isTrue);

      // The connection comes back.
      fakeAi
        ..online = true
        ..nextIntent = const ParsedIntent(
          intent: IntentType.everydayQuestion,
          originalText: 'Uulan ba bukas?',
          path: IntentPath.ai,
        )
        ..nextEverydayReply = 'Hindi ko po alam ang panahon bukas.';
      await lai.retry(failed);

      expect(lai.caption, 'Hindi ko po alam ang panahon bukas.');
      expect(lai.messages.where((m) => m.isUser), hasLength(2));
      expect(lai.messages.any((m) => m.failed), isFalse);
      expect(fakeAi.lastEverydayQuestion, 'Uulan ba bukas?');
      expect(
        fakeAi.lastEverydayHistory?.map((t) => t.text),
        contains('Nasaan ang susi ko?'),
      );
    });

    test('a second message while Lai is answering is ignored', () async {
      final first = c.handle('Nasaan ang susi ko?');
      final second = c.handle('Nasaan ang salamin ko?');
      await Future.wait([first, second]);
      expect(c.messages.where((m) => m.isUser), hasLength(1));
      expect(c.busy, isFalse);
    });

    test('the chat survives a restart, oldest first', () async {
      await c.handle('Nasaan ang susi ko?');
      final restarted = createLaiWithAi(FakeAiService()..online = false);
      await restarted.handle('Salamat po');
      expect(restarted.messages.map((m) => m.text), [
        'Nasaan ang susi ko?',
        ReplyTemplates.notFound,
        'Salamat po',
        ReplyTemplates.localThanks,
      ]);
    });

    test('Bagong usapan starts an empty chat and keeps the old one in the '
        'history (FR-1)', () async {
      await c.handle('Nasaan ang susi ko?');
      final old = c.sessionId;
      expect(old, isNotNull);
      await c.startNewSession();
      expect(c.messages, isEmpty);
      expect(c.sessionId, isNull);
      await c.handle('Salamat po');
      expect(c.sessionId, isNot(old));
      final sessions = await chat.sessions();
      expect(sessions.map((s) => s.title), [
        'Salamat po',
        'Nasaan ang susi ko?',
      ]);
    });

    test('a quiet spell of 30 minutes starts a new chat; less joins the '
        'open one (FR-2)', () async {
      await c.handle('Nasaan ang susi ko?');
      final first = c.sessionId;
      clock.advance(const Duration(minutes: 29));
      await c.handle('Salamat po');
      expect(c.sessionId, first);
      clock.advance(const Duration(minutes: 30));
      await c.resumeChat();
      expect(c.messages, isEmpty, reason: 'the Lai page opens empty');
      await c.handle('Salamat po ulit');
      expect(c.sessionId, isNot(first));
      expect(c.messages.first.text, 'Salamat po ulit');
    });

    test('a restart after a quiet spell opens an empty chat', () async {
      await c.handle('Nasaan ang susi ko?');
      clock.advance(const Duration(minutes: 31));
      final restarted = createLaiWithAi(FakeAiService()..online = false);
      await restarted.resumeChat();
      expect(restarted.messages, isEmpty);
    });

    test('an old chat opened from the history continues, and Gemini only '
        'hears its turns (FR-4)', () async {
      await c.handle('Nasaan ang susi ko?');
      final old = c.sessionId!;
      await c.startNewSession();
      await c.handle('Salamat po');

      final ai = FakeAiService()
        ..nextIntent = const ParsedIntent(
          intent: IntentType.everydayQuestion,
          originalText: 'Uulan ba bukas?',
          path: IntentPath.ai,
        )
        ..nextEverydayReply = 'Hindi ko po alam ang panahon bukas.';
      final lai = createLaiWithAi(ai);
      await lai.openSession(old);
      expect(lai.messages.first.text, 'Nasaan ang susi ko?');
      await lai.handle('Uulan ba bukas?');
      expect(lai.sessionId, old);
      final heard = (ai.lastEverydayHistory ?? []).map((t) => t.text).toList();
      expect(heard, contains('Nasaan ang susi ko?'));
      expect(heard, isNot(contains('Salamat po')));
    });

    test('deleting the open chat leaves an empty one', () async {
      await c.handle('Nasaan ang susi ko?');
      c.sessionDeleted(c.sessionId!);
      expect(c.messages, isEmpty);
      expect(c.sessionId, isNull);
    });

    test('a spoken dose never reaches the chat history', () async {
      await c.handle('Nakainom na ako ng 2 tableta');
      final kept = await stored();
      expect(kept.first.text, isNot(contains('2 tableta')));
    });
  });

  group('offline model on the phone (CH-10)', () {
    late FakeAiService fakeAi;
    late FakeLocalLlm model;
    late LaiController lai;

    setUp(() {
      fakeAi = FakeAiService()..online = false;
      model = FakeLocalLlm()
        ..nextReply = 'Mainit po ang tag-init sa Pilipinas.';
      lai = LaiController(
        memories: memories,
        reminders: reminders,
        family: cFamily,
        chat: chat,
        settings: cSettings,
        paalala: cPaalala,
        permissions: cPermissions,
        speech: speech,
        calls: calls,
        safety: const SafetyRules(),
        parser: const OfflineIntentParser(DateParser()),
        clock: clock,
        tts: tts,
        feedback: cFeedback,
        ai: fakeAi,
        local: model,
      );
    });

    test(
      'an everyday question offline is answered by the model, tagged',
      () async {
        await lai.handle('Uulan ba bukas?');
        expect(lai.caption, 'Mainit po ang tag-init sa Pilipinas.');
        expect(lai.messages.last.fallback, isTrue);
        expect(lai.messages.last.failed, isFalse);
        expect(model.questions, ['Uulan ba bukas?']);
      },
    );

    test('with online AI switched off the model still answers', () async {
      await cSettings.setOnlineAi(false);
      await lai.handle('Uulan ba bukas?');
      expect(lai.caption, 'Mainit po ang tag-init sa Pilipinas.');
    });

    test('Gemini failing (not offline) falls back to the model', () async {
      fakeAi
        ..online = true
        ..failure = AiFailure.failed;
      await lai.handle('Uulan ba bukas?');
      expect(lai.caption, 'Mainit po ang tag-init sa Pilipinas.');
    });

    test(
      'no usable model answer keeps the old internet-needed reply',
      () async {
        model.nextReply = null;
        await lai.handle('Uulan ba bukas?');
        expect(lai.messages.last.text, ReplyTemplates.offlineNeedInternet);
        expect(lai.messages.last.failed, isTrue);
      },
    );

    test('a model that throws keeps the old reply', () async {
      model.shouldThrow = true;
      await lai.handle('Uulan ba bukas?');
      expect(lai.messages.last.text, ReplyTemplates.offlineNeedInternet);
    });

    test('urgent and medical words never reach the model', () async {
      await lai.handle('Masakit ang dibdib ko');
      await lai.handle('Ilang tableta ng Losartan ang iinumin ko?');
      expect(model.questions, isEmpty);
    });

    test('save, recall and time stay on the rules', () async {
      await lai.handle('Tandaan mo, nasa mesa ang salamin ko');
      await lai.handle('Nasaan ang susi ko?');
      await lai.handle('Anong oras na po?');
      expect(model.questions, isEmpty);
    });
  });

  group('online/offline detection and response guarantee', () {
    test(
      'refreshStatus recovers from offline to online without restart',
      () async {
        final fakeAi = FakeAiService()..online = false;
        final lai = createLaiWithAi(fakeAi);

        expect(await lai.refreshStatus(), isFalse);
        expect(lai.online, isFalse);

        fakeAi.online = true;
        expect(await lai.refreshStatus(), isTrue);
        expect(lai.online, isTrue);
      },
    );

    test('send displays AI response and clears busy/thinking', () async {
      final fakeAi = FakeAiService()
        ..online = true
        ..nextIntent = const ParsedIntent(
          intent: IntentType.everydayQuestion,
          originalText: 'Mainit ba ngayon?',
          path: IntentPath.ai,
        )
        ..nextEverydayReply = 'Opo, mainit po ngayon. Uminom po ng tubig.';
      final lai = createLaiWithAi(fakeAi);

      await lai.send('Mainit ba ngayon?');

      expect(lai.busy, isFalse);
      expect(lai.thinking, isFalse);
      expect(lai.messages.last.kind, LaiMessageKind.reply);
      expect(
        lai.messages.last.text,
        'Opo, mainit po ngayon. Uminom po ng tubig.',
      );
    });

    test(
      'send clears busy/thinking and shows fallback on AI failure',
      () async {
        final fakeAi = FakeAiService()
          ..online = false
          ..failure = AiFailure.timeout;
        final lai = createLaiWithAi(fakeAi);

        await lai.send('Ano ang ulam?');

        expect(lai.busy, isFalse);
        expect(lai.thinking, isFalse);
        expect(lai.messages.length, greaterThanOrEqualTo(2));
      },
    );
  });

  group('a photo from the + button (lai-photo)', () {
    final bill = docOf([
      'MERALCO',
      'Account No. 4471-2209',
      'Total Amount Due',
      'P 1,250.00',
      'Due Date: Nov 30, 2026',
    ]);

    test('attach: "Nagpadala ng larawan", then a summary; the photo text '
        'is never stored (FR-3, FR-7)', () async {
      await c.attachDocument(bill);
      expect(c.hasDocument, isTrue);
      expect(c.messages.first.text, StringsFil.photoSent);
      final reply = c.messages.last.text;
      expect(reply, startsWith('Nabasa ko po ang larawan: MERALCO'));
      expect(tts.spoken, contains(reply));
      expect(
        cFeedback.played,
        isNotEmpty,
        reason: 'captioned and felt (CC-01)',
      );
      final saved = await stored();
      expect(saved.map((m) => m.text), [StringsFil.photoSent]);
    });

    test('a scam-looking photo is warned about first (FR-4, BA-11)', () async {
      await c.attachDocument(
        docOf([
          'Congratulations! Nanalo ka ng P50,000',
          'Ibigay ang OTP para ma-claim: bit.ly/premyo',
        ]),
      );
      expect(c.messages.last.text, ReplyTemplates.scamWarning);
    });

    test('offline: a question is answered from the photo by the rules, and '
        'that answer is not stored (FR-5)', () async {
      await c.attachDocument(bill);
      await c.handle('Magkano ang babayaran?');
      final answer = c.messages.last.text;
      expect(answer, startsWith('Ayon po sa nakasulat:'));
      expect(answer, contains('1,250.00'));
      final saved = await stored();
      expect(saved.any((m) => m.text.contains('1,250.00')), isFalse);
    });

    test('online: the AI answers only with a line from the photo (FR-5, '
        'BA-06)', () async {
      final fakeAi = FakeAiService()
        ..nextDocumentAnswer = const AiDocumentAnswer(
          found: true,
          answer: 'Ang account ay 4471-2209.',
          quotedLine: 'Account No. 4471-2209',
        );
      final lai = createLaiWithAi(fakeAi);
      addTearDown(lai.dispose);
      await lai.attachDocument(bill);
      await lai.handle('Ano ang numero ng account ko dito?');
      expect(fakeAi.lastDocumentQuestion, 'Ano ang numero ng account ko dito?');
      expect(
        lai.messages.last.text,
        ReplyTemplates.documentAnswer('Account No. 4471-2209'),
      );
    });

    test('not in the photo: Lai offers Basahin', () async {
      await c.attachDocument(bill);
      await c.handle('Uulan ba bukas?');
      expect(c.messages.last.text, ReplyTemplates.photoNotFound);
    });

    test('a recall question the photo cannot answer still finds what was '
        'saved', () async {
      await c.handle('Tandaan mo, nasa mesa ang salamin ko');
      await c.confirm();
      await c.attachDocument(bill);
      await c.handle('Nasaan ang salamin ko?');
      expect(c.messages.last.text, contains('mesa'));
    });

    test('saving still works with a photo open (CC-03)', () async {
      await c.attachDocument(bill);
      await c.handle('Tandaan mo, nasa mesa ang salamin ko');
      expect(c.pendingQuestion, isNotNull);
    });

    test('Bagong usapan forgets the photo (FR-7)', () async {
      await c.attachDocument(bill);
      await c.startNewSession();
      expect(c.hasDocument, isFalse);
      expect(c.document, isNull);
    });
  });

  group('Lai + Paalala reminder integration', () {
    test('typed reminder asks confirmation, updates on time correction, and saves on Oo', () async {
      await c.handle('Iinom ako ng gamot mamayang alas tres');
      expect(c.pendingQuestion, isNotNull);
      expect((await reminders.listPending()).length, 0);

      // User corrects the time before confirming.
      await c.handle('9 PM na lang');
      expect(c.pendingQuestion, isNotNull);
      expect((await reminders.listPending()).length, 0);

      await c.handle('Oo');
      expect(c.pendingQuestion, isNull);
      final saved = await reminders.listPending();
      expect(saved.length, 1);
      expect(saved.first.dueAt.hour, 21);
    });

    test(
      'incomplete reminder asks for missing schedule then confirms',
      () async {
        await c.handle('Paalalahanan mo akong magbayad ng kuryente');
        expect(c.messages.last.text, contains('Anong petsa at oras'));
        expect((await reminders.listPending()).length, 0);

        await c.handle('bukas alas otso');
        expect(c.pendingQuestion, isNotNull);

        await c.handle('Hindi');
        expect(c.pendingQuestion, isNull);
        expect((await reminders.listPending()).length, 0);
      },
    );
  });

  group('missing-info reminder follow-up (typed and voice)', () {
    Future<void> sayByVoice(String utterance) async {
      speech.queue.add(SpeechResult(text: utterance));
      await c.listen();
    }

    final expectedTomorrow9Am = DateTime(2026, 11, 24, 9);

    test('Scenario A (missing task): typed -> typed', () async {
      await c.send('Paalala bukas ng 9 AM');
      expect(c.pendingQuestion, isNull);
      expect(
        c.messages.last.text,
        ReplyTemplates.askReminderWhatFor(expectedTomorrow9Am),
      );
      expect(tts.last, ReplyTemplates.askReminderWhatFor(expectedTomorrow9Am));
      expect(await reminders.listPending(), isEmpty);

      await c.send('Bumili ng gamot.');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(await reminders.listPending(), isEmpty);

      await c.send('Oo');
      final saved = await reminders.listPending();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'bumili ng gamot');
      expect(saved.first.dueAt, expectedTomorrow9Am);
    });

    test('Scenario A (missing task): voice -> voice with TTS', () async {
      await sayByVoice('Paalala bukas ng 9 AM');
      expect(c.pendingQuestion, isNull);
      expect(tts.last, ReplyTemplates.askReminderWhatFor(expectedTomorrow9Am));
      expect(await reminders.listPending(), isEmpty);

      await sayByVoice('Bumili ng gamot');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(
        tts.last,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(await reminders.listPending(), isEmpty);

      await sayByVoice('Oo');
      final saved = await reminders.listPending();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'bumili ng gamot');
      expect(saved.first.dueAt, expectedTomorrow9Am);
    });

    test('Scenario A (missing task): typed -> voice', () async {
      await c.send('Paalala bukas ng 9 AM');
      expect(c.pendingQuestion, isNull);
      expect(await reminders.listPending(), isEmpty);

      await sayByVoice('Bumili ng gamot');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(
        tts.last,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(await reminders.listPending(), isEmpty);

      await c.confirm();
      final saved = await reminders.listPending();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'bumili ng gamot');
      expect(saved.first.dueAt, expectedTomorrow9Am);
    });

    test('Scenario A (missing task): voice -> typed', () async {
      await sayByVoice('Paalala bukas ng 9 AM');
      expect(c.pendingQuestion, isNull);
      expect(tts.last, ReplyTemplates.askReminderWhatFor(expectedTomorrow9Am));

      await c.send('Bumili ng gamot');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(await reminders.listPending(), isEmpty);

      await c.confirm();
      final saved = await reminders.listPending();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'bumili ng gamot');
      expect(saved.first.dueAt, expectedTomorrow9Am);
    });

    test('Scenario B (missing schedule): typed -> typed', () async {
      await c.send('Tandaan mo bumili ng gamot');
      expect(c.pendingQuestion, isNull);
      expect(
        c.messages.last.text,
        ReplyTemplates.askReminderWhenFor('bumili ng gamot'),
      );
      expect(tts.last, ReplyTemplates.askReminderWhenFor('bumili ng gamot'));
      expect(await reminders.listPending(), isEmpty);

      await c.send('Bukas ng 9 AM.');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(await reminders.listPending(), isEmpty);

      await c.send('Oo');
      final saved = await reminders.listPending();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'bumili ng gamot');
      expect(saved.first.dueAt, expectedTomorrow9Am);
    });

    test('Scenario B (missing schedule): voice -> voice with TTS', () async {
      await sayByVoice('Tandaan mo bumili ng gamot');
      expect(c.pendingQuestion, isNull);
      expect(tts.last, ReplyTemplates.askReminderWhenFor('bumili ng gamot'));
      expect(await reminders.listPending(), isEmpty);

      await sayByVoice('Bukas ng 9 AM');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(
        tts.last,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(await reminders.listPending(), isEmpty);

      await sayByVoice('Oo');
      final saved = await reminders.listPending();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'bumili ng gamot');
      expect(saved.first.dueAt, expectedTomorrow9Am);
    });

    test('Scenario B (missing schedule): typed -> voice', () async {
      await c.send('Tandaan mo bumili ng gamot');
      expect(c.pendingQuestion, isNull);

      await sayByVoice('Bukas ng 9 AM');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(await reminders.listPending(), isEmpty);

      await c.confirm();
      final saved = await reminders.listPending();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'bumili ng gamot');
      expect(saved.first.dueAt, expectedTomorrow9Am);
    });

    test('Scenario B (missing schedule): voice -> typed', () async {
      await sayByVoice('Tandaan mo bumili ng gamot');
      expect(c.pendingQuestion, isNull);
      expect(tts.last, ReplyTemplates.askReminderWhenFor('bumili ng gamot'));

      await c.send('Bukas ng 9 AM');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
      expect(await reminders.listPending(), isEmpty);

      await c.confirm();
      final saved = await reminders.listPending();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'bumili ng gamot');
      expect(saved.first.dueAt, expectedTomorrow9Am);
    });

    test('incomplete follow-up retains context and re-asks', () async {
      await c.send('Tandaan mo bumili ng gamot');
      await c.send('ewan ko pa');
      expect(c.pendingQuestion, isNull);
      expect(
        c.messages.last.text,
        ReplyTemplates.askReminderWhenFor('bumili ng gamot'),
      );

      await c.send('Bukas ng 9 AM');
      expect(
        c.pendingQuestion,
        ReplyTemplates.confirmReminder('bumili ng gamot', expectedTomorrow9Am),
      );
    });

    test(
      'schedule correction during missing-task updates time and re-asks task',
      () async {
        await c.send('Paalala bukas ng 9 AM');
        await c.send('10 AM pala');
        final expectedTomorrow10Am = DateTime(2026, 11, 24, 10);
        expect(c.pendingQuestion, isNull);
        expect(
          c.messages.last.text,
          ReplyTemplates.askReminderWhatFor(expectedTomorrow10Am),
        );

        await c.send('Bumili ng gamot');
        expect(
          c.pendingQuestion,
          ReplyTemplates.confirmReminder(
            'bumili ng gamot',
            expectedTomorrow10Am,
          ),
        );
      },
    );

    test('cancellation clears pending follow-up without saving', () async {
      await c.send('Paalala bukas ng 9 AM');
      await c.send('Huwag na po');
      expect(c.messages.last.text, ReplyTemplates.cancelled);
      expect(c.pendingQuestion, isNull);
      expect(await reminders.listPending(), isEmpty);
    });

    test(
      'urgent phrase during follow-up triggers urgent alert instead of saving',
      () async {
        await c.send('Paalala bukas ng 9 AM');
        await c.send('Masakit ang dibdib ko');
        expect(c.urgent, isTrue);
        expect(c.pendingQuestion, isNull);
        expect(await reminders.listPending(), isEmpty);
      },
    );

    test(
      'online AI partial set_reminder uses the same follow-up flow',
      () async {
        final fakeAi = FakeAiService()
          ..online = true
          ..nextIntent = ParsedIntent(
            intent: IntentType.setReminder,
            originalText: 'Paalala bukas ng 9 AM',
            path: IntentPath.ai,
            dateTime: expectedTomorrow9Am,
          );
        final lai = createLaiWithAi(fakeAi);
        addTearDown(lai.dispose);

        await lai.send('Paalala bukas ng 9 AM');
        expect(lai.pendingQuestion, isNull);
        expect(
          lai.messages.last.text,
          ReplyTemplates.askReminderWhatFor(expectedTomorrow9Am),
        );

        await lai.send('Bumili ng gamot');
        expect(
          lai.pendingQuestion,
          ReplyTemplates.confirmReminder(
            'bumili ng gamot',
            expectedTomorrow9Am,
          ),
        );
        expect(await reminders.listPending(), isEmpty);
      },
    );
  });
}
