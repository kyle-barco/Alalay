import 'package:alalay/models/scanned_document.dart';
import 'package:alalay/controllers/basahin_controller.dart';
import 'package:alalay/controllers/paalala_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/app_permission.dart';
import 'package:alalay/models/document_answer.dart';
import 'package:alalay/models/family_link.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/family_repository.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/camera_guidance.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:alalay/services/nlp/document_rules.dart';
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
  late FamilyRepository family;
  late SettingsController settings;
  late BasahinController c;
  late FakeTts tts;
  late FakeFeedback feedback;
  late FakeCamera camera;
  late FakeOcr ocr;
  late FakePermissions permissions;
  late FakeSpeech speech;
  late FakeCalls calls;
  late FakeNotifications notifications;
  final clock = FixedClock(DateTime(2026, 11, 23, 10));

  final bill = docOf([
    'MERALCO',
    'Total Amount Due',
    'P 1,250.00',
    'Due Date: Nov 30, 2026',
  ]);

  setUp(() async {
    database = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    reminders = ReminderRepository(database, clock);
    family = FamilyRepository(database);
    final settingsRepo = SettingsRepository(database);
    tts = FakeTts();
    feedback = FakeFeedback();
    camera = FakeCamera();
    ocr = FakeOcr();
    permissions = FakePermissions()
      ..states[AppPermission.camera] = PermissionState.granted
      ..states[AppPermission.microphone] = PermissionState.granted;
    speech = FakeSpeech();
    calls = FakeCalls();
    settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
    notifications = FakeNotifications();
    c = BasahinController(
      paalala: PaalalaController(
        reminders: reminders,
        medicines: MedicineRepository(database, clock),
        notifications: notifications,
        settings: settings,
        speech: speech,
        tts: tts,
        feedback: feedback,
        clock: clock,
      ),
      camera: camera,
      ocr: ocr,
      rules: const DocumentRules(),
      safety: const SafetyRules(),
      memories: memories,
      reminders: reminders,
      family: family,
      settings: settings,
      permissions: permissions,
      speech: speech,
      calls: calls,
      tts: tts,
      feedback: feedback,
      clock: clock,
    );
  });

  tearDown(() => database.close());

  group('camera guidance', () {
    test('start opens the camera, guides, and speaks the intro', () async {
      await c.start();
      expect(c.cameraReady, isTrue);
      expect(camera.guiding, isTrue);
      expect(tts.last, ReplyTemplates.basahinIntro);
    });

    test('too dark turns the light on and says so', () async {
      await c.start();
      await c.onFrame(
        const FrameStats(brightness: 20, lineCount: 0, medianLineHeight: 0),
      );
      expect(camera.torchOn, isTrue);
      expect(tts.last, ReplyTemplates.hintTooDark);
    });

    test(
      'text too small: "Ilapit pa po nang kaunti"; hints are not repeated',
      () async {
        await c.start();
        const far = FrameStats(
          brightness: 150,
          lineCount: 6,
          medianLineHeight: 0.01,
        );
        await c.onFrame(far);
        expect(tts.last, ReplyTemplates.hintTooFar);
        final count = tts.spoken.length;
        await c.onFrame(far);
        expect(tts.spoken.length, count);
      },
    );

    test('no camera: says so and the gallery still works', () async {
      camera.available = false;
      await c.start();
      expect(c.cameraFailed, isTrue);
      expect(tts.spoken, contains(ReplyTemplates.cameraUnavailable));
    });
  });

  group('capture and read', () {
    test('reads offline, deletes the image, reads every line aloud', () async {
      await c.start();
      ocr.queue.add(bill);
      await c.capture();
      expect(ocr.deletedPaths, ['/tmp/capture_1.jpg']);
      expect(c.phase, BasahinPhase.showing);
      for (final line in bill.lines) {
        expect(tts.spoken, contains(line.text));
      }
      // A future due date is offered as a reminder after reading.
      expect(c.dateOffer!.date, DateTime(2026, 11, 30));
      expect(tts.last, ReplyTemplates.dateOffer(c.dateOffer!));
      expect(feedback.played.last, FeedbackPattern.confirm);
    });

    test('nothing recognized: explains and goes back to the camera', () async {
      await c.start();
      await c.capture();
      expect(c.phase, BasahinPhase.aiming);
      expect(tts.last, ReplyTemplates.noTextFound);
      expect(ocr.deletedPaths, hasLength(1));
    });

    test('OCR failure still deletes the image', () async {
      await c.start();
      ocr.fail = true;
      await c.capture();
      expect(ocr.deletedPaths, hasLength(1));
      expect(tts.last, ReplyTemplates.ocrFailed);
    });

    test('a gallery screenshot is read like a photo', () async {
      await c.start();
      camera.galleryPath = '/cache/screenshot.png';
      ocr.queue.add(docOf(['Your appointment is tomorrow at 9 AM.']));
      await c.pickFromGallery();
      expect(ocr.deletedPaths, ['/cache/screenshot.png']);
      expect(
        tts.spoken,
        contains('Your appointment is tomorrow at 9 AM.'),
      );
    });

    test('Mas mabagal reads again slower; Tigil stops', () async {
      await c.showDocument(bill);
      tts.slowerFlags.clear();
      await c.masMabagal();
      expect(tts.slowerFlags.where((s) => s), hasLength(bill.lines.length));
      await c.tigil();
      expect(c.reading, isFalse);
      expect(tts.stops, greaterThan(0));
    });

    test(
      'medicine labels start with "Ayon po sa nakasulat" and refer',
      () async {
        await c.showDocument(
          docOf(['LOSARTAN 50 mg', 'Film-coated tablet', 'Take as prescribed']),
        );
        expect(c.isMedicineLabel, isTrue);
        final i = tts.spoken.indexOf(ReplyTemplates.labelIntro);
        expect(i, greaterThanOrEqualTo(0));
        expect(tts.spoken[i + 1], 'LOSARTAN 50 mg');
        expect(tts.spoken, contains(ReplyTemplates.labelReferral));
      },
    );
  });

  group('date reminders (confirm first)', () {
    test('"Oo" creates the evening-before and morning-of reminders', () async {
      await c.showDocument(bill);
      expect(await reminders.listPending(), isEmpty); // nothing before "Oo"
      await c.acceptDateOffer();
      final pair = await reminders.listPending();
      expect(pair.map((r) => r.dueAt), [
        DateTime(2026, 11, 29, 19),
        DateTime(2026, 11, 30, 8),
      ]);
      expect(pair.every((r) => r.type == ReminderType.bill), isTrue);
      expect(pair.first.title, 'MERALCO: huling araw ng bayad');
      expect(
        tts.last,
        ReplyTemplates.reminderPairSet(
          DateTime(2026, 11, 29, 19),
          DateTime(2026, 11, 30, 8),
        ),
      );
      // Both are scheduled as alarms right away.
      expect(notifications.alarmsOf(pair.first.id!), isNotEmpty);
    });

    test('the times come from the settings', () async {
      await settings.update(
        (s) => s.copyWith(eveningHour: 18, morningHour: 7, morningMinute: 30),
      );
      await c.showDocument(bill);
      await c.acceptDateOffer();
      expect((await reminders.listPending()).map((r) => r.dueAt), [
        DateTime(2026, 11, 29, 18),
        DateTime(2026, 11, 30, 7, 30),
      ]);
    });

    test('"Hindi" creates nothing', () async {
      await c.showDocument(bill);
      await c.declineDateOffer();
      expect(await reminders.listPending(), isEmpty);
      expect(c.dateOffer, isNull);
    });

    test('past dates are never offered', () async {
      await c.showDocument(docOf(['Due Date: Nov 1, 2026']));
      expect(c.dateOffer, isNull);
      expect(tts.last, ReplyTemplates.doneReading);
    });
  });

  group('I-save ito (save, announce, Mali)', () {
    test('saves a short summary at once and says what it saved', () async {
      await c.showDocument(bill);
      await c.saveDocument();
      final saved = (await memories.listActive()).single;
      expect(saved.category, MemoryCategory.document);
      expect(saved.source, MemorySource.basahin);
      expect(saved.item, 'MERALCO');
      expect(saved.content, 'P 1,250.00; Due Date: Nov 30, 2026');
      expect(tts.last, ReplyTemplates.savedMemory(saved));
    });

    test('"Mali" removes it', () async {
      await c.showDocument(bill);
      await c.saveDocument();
      await c.undoSave();
      expect(await memories.listActive(), isEmpty);
      expect(tts.last, ReplyTemplates.undone);
    });

    test('with auto-save off, nothing is written until "Oo"', () async {
      await settings.setAutoSave(false);
      await c.showDocument(bill);
      await c.saveDocument();
      expect(await memories.listActive(), isEmpty);
      expect(feedback.played.last, FeedbackPattern.confirm);
      await c.rejectSave();
      expect(await memories.listActive(), isEmpty);
      await c.saveDocument();
      await c.confirmSave();
      expect(await memories.listActive(), hasLength(1));
    });

    test('a saved document links to the reminder made afterwards', () async {
      await c.showDocument(bill);
      await c.saveDocument();
      await c.acceptDateOffer();
      final pending = await reminders.listPending();
      expect(pending, hasLength(2));
      expect(pending.every((r) => r.linkedMemoryId == c.lastSaved!.id), isTrue);
    });
  });

  group('Magtanong (answers only from the scanned text)', () {
    test('"Magkano?" quotes the amount line', () async {
      await c.showDocument(bill);
      await c.ask('Magkano ang babayaran ko?');
      expect(tts.last, ReplyTemplates.documentAnswer('P 1,250.00'));
    });

    test('no rule matches: says so and reads the whole text', () async {
      await c.showDocument(bill);
      tts.spoken.clear();
      await c.ask('Sino ang pumirma?');
      expect(tts.spoken.first, ReplyTemplates.askNotFoundOffline);
      expect(tts.spoken, contains('MERALCO'));
    });

    test(
      'dose question on a medicine label: its own words plus referral',
      () async {
        await c.showDocument(
          docOf([
            'LOSARTAN 50 mg tablet',
            'Take 1 tablet daily',
            'EXP 11/2027',
          ]),
        );
        await c.ask('Ilang tableta ang iinumin ko?');
        expect(
          tts.last,
          ReplyTemplates.readLabel(
            'LOSARTAN 50 mg tablet. Take 1 tablet daily',
          ),
        );
      },
    );

    test('dose question on a non-label: the fixed refusal', () async {
      await c.showDocument(bill);
      await c.ask('Doblehin ko ba ang gamot ko?');
      expect(tts.last, ReplyTemplates.medicalRefusal);
    });

    test(
      'urgent words show the call buttons; nothing dials by itself',
      () async {
        await family.save(const FamilyLink(familyPhone: '09171234567'));
        await c.start();
        await c.showDocument(bill);
        await c.ask('Nahihilo ako');
        expect(c.urgent, isTrue);
        expect(tts.last, ReplyTemplates.urgent);
        expect(feedback.played.last, FeedbackPattern.urgent);
        expect(calls.opened, isEmpty);
        await c.callFamily();
        await c.call911();
        expect(calls.opened, ['09171234567', '911']);
      },
    );

    test('by voice: shows what was heard, then answers', () async {
      await c.showDocument(bill);
      speech.queue.add(const SpeechResult(text: 'kailan ang due date'));
      await c.askBySpeech();
      expect(c.heard, 'kailan ang due date');
      expect(tts.last, ReplyTemplates.documentAnswer('Due Date: Nov 30, 2026'));
    });

    test(
      'BA-06: answers natural language question via AI quoting document line',
      () async {
        final fakeAi = FakeAiService();
        fakeAi.nextDocumentAnswer = const AiDocumentAnswer(
          found: true,
          answer: 'P 1,250.00',
          quotedLine: 'P 1,250.00',
        );

        final controllerWithAi = BasahinController(
          camera: camera,
          ocr: ocr,
          rules: const DocumentRules(),
          safety: const SafetyRules(),
          memories: memories,
          reminders: reminders,
          family: family,
          settings: settings,
          paalala: PaalalaController(
            reminders: reminders,
            medicines: MedicineRepository(database, clock),
            notifications: notifications,
            settings: settings,
            speech: speech,
            tts: tts,
            feedback: feedback,
            clock: clock,
          ),
          permissions: permissions,
          speech: speech,
          calls: calls,
          tts: tts,
          feedback: feedback,
          clock: clock,
          ai: fakeAi,
        );

        await controllerWithAi.showDocument(bill);
        await controllerWithAi.ask('Magkano ang babayaran ko sa Meralco?');
        expect(tts.last, ReplyTemplates.documentAnswer('P 1,250.00'));
      },
    );

    test(
      'BA-06: rejects hallucinated AI quote and falls back to reading',
      () async {
        final fakeAi = FakeAiService();
        // Hallucinated quote that does not appear in bill
        fakeAi.nextDocumentAnswer = const AiDocumentAnswer(
          found: true,
          answer: 'Invented answer',
          quotedLine: 'This line is not in the bill at all',
        );

        final controllerWithAi = BasahinController(
          camera: camera,
          ocr: ocr,
          rules: const DocumentRules(),
          safety: const SafetyRules(),
          memories: memories,
          reminders: reminders,
          family: family,
          settings: settings,
          paalala: PaalalaController(
            reminders: reminders,
            medicines: MedicineRepository(database, clock),
            notifications: notifications,
            settings: settings,
            speech: speech,
            tts: tts,
            feedback: feedback,
            clock: clock,
          ),
          permissions: permissions,
          speech: speech,
          calls: calls,
          tts: tts,
          feedback: feedback,
          clock: clock,
          ai: fakeAi,
        );

        await controllerWithAi.showDocument(bill);
        await controllerWithAi.ask('Ano ang ibang detalye?');
        // Falls back to askNotFoundOffline and reading aloud
        expect(tts.spoken, contains(ReplyTemplates.askNotFoundOffline));
      },
    );

    test(
      'BA-06: answers natural language question via AI quoting document line',
      () async {
        final fakeAi = FakeAiService();
        fakeAi.nextDocumentAnswer = const AiDocumentAnswer(
          found: true,
          answer: 'P 1,250.00',
          quotedLine: 'P 1,250.00',
        );

        final controllerWithAi = BasahinController(
          camera: camera,
          ocr: ocr,
          rules: const DocumentRules(),
          safety: const SafetyRules(),
          memories: memories,
          reminders: reminders,
          family: family,
          settings: settings,
          paalala: PaalalaController(
            reminders: reminders,
            medicines: MedicineRepository(database, clock),
            notifications: notifications,
            settings: settings,
            speech: speech,
            tts: tts,
            feedback: feedback,
            clock: clock,
          ),
          permissions: permissions,
          speech: speech,
          calls: calls,
          tts: tts,
          feedback: feedback,
          clock: clock,
          ai: fakeAi,
        );

        await controllerWithAi.showDocument(bill);
        await controllerWithAi.ask('Magkano ang babayaran ko sa Meralco?');
        expect(tts.last, ReplyTemplates.documentAnswer('P 1,250.00'));
      },
    );

    test(
      'BA-06: rejects hallucinated AI quote and falls back to reading',
      () async {
        final fakeAi = FakeAiService();
        // Hallucinated quote that does not appear in bill
        fakeAi.nextDocumentAnswer = const AiDocumentAnswer(
          found: true,
          answer: 'Invented answer',
          quotedLine: 'This line is not in the bill at all',
        );

        final controllerWithAi = BasahinController(
          camera: camera,
          ocr: ocr,
          rules: const DocumentRules(),
          safety: const SafetyRules(),
          memories: memories,
          reminders: reminders,
          family: family,
          settings: settings,
          paalala: PaalalaController(
            reminders: reminders,
            medicines: MedicineRepository(database, clock),
            notifications: notifications,
            settings: settings,
            speech: speech,
            tts: tts,
            feedback: feedback,
            clock: clock,
          ),
          permissions: permissions,
          speech: speech,
          calls: calls,
          tts: tts,
          feedback: feedback,
          clock: clock,
          ai: fakeAi,
        );

        await controllerWithAi.showDocument(bill);
        await controllerWithAi.ask('Ano ang ibang detalye?');
        // Falls back to askNotFoundOffline and reading aloud
        expect(tts.spoken, contains(ReplyTemplates.askNotFoundOffline));
      },
    );
  });

  group('Scam & Fraud Shield (BA-11)', () {
    test('flags scam document before reading aloud', () async {
      final scamDoc = ScannedDocument(
        lines: [
          TextLine(
            text: 'Nanalo ka ng P50,000! Ibigay ang OTP sa http://bit.ly/win',
            top: 0,
            left: 0,
          ),
        ],
        capturedAt: DateTime(2026, 12, 3),
      );

      await c.showDocument(scamDoc);

      expect(c.isScamFlagged, isTrue);
      expect(c.reading, isFalse);
      expect(tts.spoken, [ReplyTemplates.scamWarning]);
    });

    test('proceedReadingFlagged clears flag and reads document', () async {
      final scamDoc = ScannedDocument(
        lines: [
          TextLine(text: 'Ibigay ang iyong OTP ngayon.', top: 0, left: 0),
        ],
        capturedAt: DateTime(2026, 12, 3),
      );

      await c.showDocument(scamDoc);
      tts.spoken.clear();

      await c.proceedReadingFlagged();

      expect(c.isScamFlagged, isFalse);
      expect(tts.spoken, contains('Ibigay ang iyong OTP ngayon.'));
    });

    test('dismissScamWarning returns to aiming phase', () async {
      final scamDoc = ScannedDocument(
        lines: [
          TextLine(text: 'Ibigay ang iyong PIN.', top: 0, left: 0),
        ],
        capturedAt: DateTime(2026, 12, 3),
      );

      await c.showDocument(scamDoc);
      await c.dismissScamWarning();

      expect(c.phase, BasahinPhase.aiming);
    });
  });

  test('stop releases the camera', () async {
    await c.start();
    await c.stop();
    expect(camera.isOpen, isFalse);
  });
}
