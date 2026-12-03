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

/// Answers with [next], or throws / hangs, and records what it was sent.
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
}
