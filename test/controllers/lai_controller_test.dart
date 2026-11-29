import 'package:alalay/controllers/lai_controller.dart';
import 'package:alalay/controllers/paalala_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/repositories/family_repository.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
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
  final clock = FixedClock(DateTime(2026, 11, 23, 10));

  setUp(() async {
    database = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    reminders = ReminderRepository(database, clock);
    tts = FakeTts();
    speech = FakeSpeech();
    calls = FakeCalls();
    final feedback = FakeFeedback();
    final settingsRepo = SettingsRepository(database);
    final settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
    final paalala = PaalalaController(
      reminders: reminders,
      medicines: MedicineRepository(database, clock),
      notifications: FakeNotifications(),
      settings: settings,
      speech: speech,
      tts: tts,
      feedback: feedback,
      clock: clock,
    );
    c = LaiController(
      memories: memories,
      reminders: reminders,
      family: FamilyRepository(database),
      settings: settings,
      paalala: paalala,
      permissions: FakePermissions(),
      speech: speech,
      calls: calls,
      safety: const SafetyRules(),
      parser: const OfflineIntentParser(DateParser()),
      clock: clock,
      tts: tts,
      feedback: feedback,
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
    await c.handle('Paalalahanan mo ako bukas ng alas tres');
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
    expect(c.caption, ReplyTemplates.openingScreen);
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
      expect(c.messages.last.saved?.item, contains('salamin'));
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

  test('the chat keeps at most 50 entries', () async {
    for (var i = 0; i < 30; i++) {
      await c.handle('Nasaan ang susi ko?');
    }
    expect(c.messages, hasLength(50));
  });
}
