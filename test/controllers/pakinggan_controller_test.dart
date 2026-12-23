import 'dart:async';

import 'package:alalay/controllers/pakinggan_controller.dart';
import 'package:alalay/models/app_permission.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late FakeSpeech speech;
  late FakePermissions permissions;
  late AppDatabase db;
  late MemoryRepository memories;
  late FakeTts tts;
  late FakeFeedback feedback;
  late FixedClock clock;
  late PakingganController controller;

  setUp(() async {
    speech = FakeSpeech();
    permissions = FakePermissions();
    db = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(db, Synonyms(matcher), matcher);
    tts = FakeTts();
    feedback = FakeFeedback();
    clock = FixedClock(DateTime(2026, 12, 2, 10, 0));
    controller = PakingganController(
      speech: speech,
      permissions: permissions,
      memories: memories,
      tts: tts,
      feedback: feedback,
      clock: clock,
    );
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  test(
    'continuous listening accumulates segments and pauses cleanly',
    () async {
      speech.queue.addAll([
        const SpeechResult(text: 'Magandang umaga po.'),
        const SpeechResult(text: 'Kumusta na kayo?'),
      ]);

      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 20)).then((_) async {
          await controller.pauseListening();
        }),
      );

      await controller.startListening();

      expect(controller.listening, isFalse);
      expect(controller.transcript, contains('Magandang umaga po.'));
      expect(controller.transcript, contains('Kumusta na kayo?'));
    },
  );

  test('Lai is quiet before the microphone opens', () async {
    speech.queue.add(const SpeechResult(errorCode: 'not_available'));
    await controller.startListening();
    expect(tts.stops, 1);
  });

  test('saveNote stores transcript as a conversation memory', () async {
    speech.queue.add(
      const SpeechResult(text: 'Bukas alas tres ang ating miting.'),
    );
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 10)).then((_) async {
        await controller.pauseListening();
      }),
    );
    await controller.startListening();

    final ok = await controller.saveNote();
    expect(ok, isTrue);
    expect(controller.saved, isTrue);

    final saved = await memories.listActive();
    expect(saved, hasLength(1));
    expect(saved.first.category, MemoryCategory.conversationNote);
    expect(saved.first.item, 'Bukas alas tres ating');
    expect(saved.first.content, 'Bukas alas tres ang ating miting.');
  });

  test('deriveTopicLabel handles speaker prefixes and filler-only input', () {
    expect(
      PakingganController.deriveTopicLabel(
        'Sabi ni Doktora Reyes bumalik sa Biyernes',
      ),
      'Doktora Reyes bumalik Biyernes',
    );
    expect(PakingganController.deriveTopicLabel('po opo ang ng'), 'usapan');
  });

  test('saveNote rejects empty transcript', () async {
    final ok = await controller.saveNote();
    expect(ok, isFalse);
    expect(await memories.listActive(), isEmpty);
  });

  test('microphone permission denied sets error and does not listen', () async {
    permissions.refuse.add(AppPermission.microphone);
    await controller.startListening();

    expect(controller.listening, isFalse);
    expect(controller.error, ReplyTemplates.permissionDenied);
    expect(tts.last, ReplyTemplates.permissionDenied);
  });

  test('languageUnavailable stops listening and sets help message', () async {
    speech.queue.add(
      const SpeechResult(errorCode: 'error_language_unavailable'),
    );
    await controller.startListening();

    expect(controller.listening, isFalse);
    expect(controller.error, isNotNull);
  });
}
