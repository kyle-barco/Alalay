import 'dart:async';
import 'dart:io';

import 'package:alalay/config/app_config.dart';
import 'package:alalay/config/prompts.dart';
import 'package:alalay/models/ai_interaction.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/services/ai/ai_json_validator.dart';
import 'package:alalay/services/ai/ai_service.dart';
import 'package:alalay/services/ai/gemini_client.dart';
import 'package:alalay/services/ai/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeGeminiClient client;
  late List<(AiTask, bool)> logs;
  late int callsToday;
  late GeminiAiService ai;
  final now = DateTime(2026, 11, 23, 10);

  setUp(() {
    client = FakeGeminiClient();
    logs = [];
    callsToday = 0;
    ai = GeminiAiService(
      client: client,
      countCallsToday: () async => callsToday,
      onLog: ({
        required task,
        required path,
        intent,
        latencyMs,
        required success,
        promptVersion,
        testInput,
        testOutput,
      }) async => logs.add((task, success)),
    );
  });

  test('intent JSON from Gemini becomes a ParsedIntent and is logged', () async {
    client.next =
        '{"intent": "recall", "item": "susi", "originalText": "Eh yung susi?"}';
    final p = await ai.extractIntent(
      IntentRequest(transcript: 'Eh yung susi?', now: now),
    );
    expect(p?.intent, IntentType.recall);
    expect(p?.item, 'susi');
    expect(client.schema, Prompts.intentSchema);
    expect(logs, [(AiTask.intent, true)]);
  });

  test('bad JSON returns null and logs a failure', () async {
    client.next = 'not json';
    final p = await ai.extractIntent(IntentRequest(transcript: 'x', now: now));
    expect(p, isNull);
    expect(logs, [(AiTask.intent, false)]);
  });

  group('a log row that cannot be written', () {
    GeminiAiService failingLog() => GeminiAiService(
      client: client,
      onLog: ({
        required task,
        required path,
        intent,
        latencyMs,
        required success,
        promptVersion,
        testInput,
        testOutput,
      }) => Future.error(StateError('disk full')),
    );

    test('keeps the good answer', () async {
      client.next = '{"intent": "recall", "item": "susi", "originalText": "Eh yung susi?"}';
      final p = await failingLog().extractIntent(
        IntentRequest(transcript: 'Eh yung susi?', now: now),
      );
      expect(p?.item, 'susi');
    });

    test('still returns null on a failed call, without throwing', () async {
      client.error = const SocketException('no route');
      final svc = failingLog();
      expect(await svc.phraseEverydayReply('Uulan ba?'), isNull);
      expect(svc.lastFailure, AiFailure.offline);
    });
  });

  test('test mode is read at each call, not once at startup', () async {
    var testMode = false;
    final inputs = <String?>[];
    final svc = GeminiAiService(
      client: client,
      testMode: () => testMode,
      onLog: ({
        required task,
        required path,
        intent,
        latencyMs,
        required success,
        promptVersion,
        testInput,
        testOutput,
      }) async => inputs.add(testInput),
    );
    client.next =
        '{"intent": "recall", "item": "susi", "originalText": "Eh yung susi?"}';
    final req = IntentRequest(transcript: 'Eh yung susi?', now: now);
    await svc.extractIntent(req);
    testMode = true;
    await svc.extractIntent(req);
    expect(inputs, [null, 'Eh yung susi?']);
  });

  test('a network error returns null', () async {
    client.error = Exception('offline');
    expect(await ai.phraseEverydayReply('Uulan ba?'), isNull);
  });

  test('failures are classified and cleared by the next success', () async {
    final cases = <Object, AiFailure>{
      const SocketException('no route'): AiFailure.offline,
      TimeoutException('slow'): AiFailure.timeout,
      GeminiHttpException(403, 'PERMISSION_DENIED'): AiFailure.rejected,
      GeminiHttpException(400, 'API_KEY_INVALID'): AiFailure.rejected,
      GeminiHttpException(429, null): AiFailure.limited,
      GeminiHttpException(503, null): AiFailure.failed,
      const FormatException('bad'): AiFailure.failed,
    };
    for (final c in cases.entries) {
      client.error = c.key;
      expect(await ai.phraseEverydayReply('Uulan ba?'), isNull);
      expect(ai.lastFailure, c.value, reason: '${c.key}');
    }
    client
      ..error = null
      ..next = 'Opo.';
    expect(await ai.phraseEverydayReply('Uulan ba?'), 'Opo.');
    expect(ai.lastFailure, isNull);
  });

  test('the daily cap stops calls before they are sent', () async {
    callsToday = AppConfig.dailyAiRequestCap;
    client.next = 'Opo.';
    expect(await ai.phraseEverydayReply('Uulan ba?'), isNull);
    expect(client.turns, isNull);
    expect(ai.lastFailure, AiFailure.limited);
  });

  // testWidgets runs on fake time, so the 8 s timeout passes at once.
  testWidgets('a call that hangs gives up at the timeout', (tester) async {
    client.hang = true;
    String? result = 'unset';
    ai.phraseEverydayReply('Uulan ba?').then((r) => result = r);
    await tester.pump(AppConfig.aiTimeout + const Duration(seconds: 1));
    expect(result, isNull);
    expect(logs, [(AiTask.reply, false)]);
  });

  test('everyday replies get the history as alternating turns', () async {
    client.next = 'Maaraw po bukas.';
    final reply = await ai.phraseEverydayReply(
      'Eh sa Lunes?',
      history: const [
        GeminiTurn(fromUser: false, text: 'Kumusta po?'),
        GeminiTurn(fromUser: true, text: 'Uulan ba bukas?'),
        GeminiTurn(fromUser: false, text: 'Hindi po.'),
        GeminiTurn(fromUser: false, text: 'Maaraw po.'),
      ],
    );
    expect(reply, 'Maaraw po bukas.');
    expect(client.turns!.map((t) => t.fromUser), [true, false, true]);
    expect(client.turns!.last.text, 'Eh sa Lunes?');
    expect(client.turns![1].text, 'Hindi po.\nMaaraw po.');
  });

  group('reply guard', () {
    test('needs "po"', () {
      expect(AiJsonValidator.reply('Maaraw bukas.'), isNull);
    });

    test('never lets a dose through', () {
      expect(AiJsonValidator.reply('Uminom po kayo ng 500 mg.'), isNull);
    });

    test('keeps at most three sentences and drops markdown', () {
      expect(
        AiJsonValidator.reply('**Opo.** Isa po. Dalawa po. Tatlo po.'),
        'Opo. Isa po. Dalawa po.',
      );
    });
  });

  // Privacy rule 2 lives in the adapter: callers pass raw text.
  group('name masking and the online switch', () {
    late bool enabled;

    setUp(() {
      enabled = true;
      ai = GeminiAiService(
        client: client,
        names: () => ['Lola Rosa', null],
        enabled: () => enabled,
      );
    });

    String sent() => client.turns!.map((t) => t.text).join('\n');

    test('intent: names hidden in the request, restored in fields', () async {
      Future<ParsedIntent?> ask(String json) {
        client.next = json;
        return ai.extractIntent(
          IntentRequest(
            transcript: 'Tandaan mo, kay Rosa ito',
            now: now,
            history: const ['Senior: Si Rosa ay anak ko'],
          ),
        );
      }

      // Each intent keeps different fields, so three answers cover all four.
      final where = await ask(
        '{"intent": "save_item_location", "item": "regalo ni [PANGALAN1]", '
        '"place": "kwarto ni [PANGALAN1]", "originalText": "x"}',
      );
      expect(sent(), isNot(contains('Rosa')));
      expect(sent(), contains('[PANGALAN1]'));
      expect(where?.item, 'regalo ni Rosa');
      expect(where?.place, 'kwarto ni Rosa');
      final med = await ask(
        '{"intent": "log_medicine", "medicineName": "gamot ni [PANGALAN1]", '
        '"originalText": "x"}',
      );
      expect(med?.medicineName, 'gamot ni Rosa');
      final info = await ask(
        '{"intent": "save_personal_info", '
        '"originalText": "ang anak ko ay si [PANGALAN1]"}',
      );
      expect(info?.content, 'ang anak ko ay si Rosa');
    });

    test('document: OCR and question hidden, quote restored', () async {
      client.next =
          '{"found": true, "answer": "Para kay [PANGALAN1]", '
          '"quotedLine": "Pangalan: [PANGALAN1] Santos"}';
      final a = await ai.answerDocumentQuestion(
        'Pangalan: Rosa Santos\nTotal: P 500',
        'Para kanino ito, Rosa?',
      );
      expect(sent(), isNot(contains('Rosa')));
      expect(a?.answer, 'Para kay Rosa');
      expect(a?.quotedLine, 'Pangalan: Rosa Santos');
    });

    test('everyday: question and history hidden, reply restored', () async {
      client.next = 'Opo, mabait po si [PANGALAN1].';
      final r = await ai.phraseEverydayReply(
        'Mabait ba si Rosa?',
        history: const [GeminiTurn(fromUser: true, text: 'Kilala mo si Rosa?')],
      );
      expect(sent(), isNot(contains('Rosa')));
      expect(r, 'Opo, mabait po si Rosa.');
    });

    test('switched off: nothing is sent and the reason is offline', () async {
      enabled = false;
      client.next = 'Opo.';
      expect(await ai.phraseEverydayReply('Uulan ba?'), isNull);
      expect(client.turns, isNull);
      expect(ai.lastFailure, AiFailure.offline);
    });
  });
}
