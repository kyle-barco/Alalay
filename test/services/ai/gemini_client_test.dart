import 'dart:convert';
import 'dart:io';

import 'package:alalay/services/ai/gemini_client.dart';
import 'package:flutter_test/flutter_test.dart';

/// A loopback server stands in for the Gemini REST API.
void main() {
  late HttpServer server;
  late HttpGeminiClient client;
  late int status;
  late String reply;
  HttpRequest? seen;
  Map<String, dynamic>? seenBody;

  setUp(() async {
    status = 200;
    reply = jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': 'Opo, '},
              {'text': 'maaraw po.'},
            ],
          },
        },
      ],
    });
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      seen = req;
      seenBody = jsonDecode(
        await utf8.decoder.bind(req).join(),
      ) as Map<String, dynamic>;
      req.response
        ..statusCode = status
        ..write(reply);
      await req.response.close();
    });
    client = HttpGeminiClient(
      'test-key',
      baseUrl: 'http://${server.address.host}:${server.port}',
      model: 'm',
    );
  });

  tearDown(() => server.close(force: true));

  test('sends the key in a header, roles and the schema in the body', () async {
    final text = await client.generate(
      system: 'SYS',
      turns: const [
        GeminiTurn(fromUser: true, text: 'Q1'),
        GeminiTurn(fromUser: false, text: 'A1'),
        GeminiTurn(fromUser: true, text: 'Q2'),
      ],
      schema: const {'type': 'OBJECT'},
    );

    expect(text, 'Opo, maaraw po.');
    expect(seen!.uri.path, '/v1beta/models/m:generateContent');
    expect(seen!.uri.query, isEmpty, reason: 'the key is never in the URL');
    expect(seen!.headers.value('x-goog-api-key'), 'test-key');
    expect(seenBody!['systemInstruction'], {
      'parts': [
        {'text': 'SYS'},
      ],
    });
    final contents = seenBody!['contents'] as List;
    expect(contents.map((c) => (c as Map)['role']), ['user', 'model', 'user']);
    final config = seenBody!['generationConfig'] as Map;
    expect(config['responseMimeType'], 'application/json');
    expect(config['responseSchema'], {'type': 'OBJECT'});
  });

  test('no schema means plain text output', () async {
    await client.generate(
      system: 'SYS',
      turns: const [GeminiTurn(fromUser: true, text: 'Q')],
    );
    final config = seenBody!['generationConfig'] as Map;
    expect(config.containsKey('responseSchema'), isFalse);
    expect(config.containsKey('responseMimeType'), isFalse);
  });

  for (final code in [400, 403, 429, 500, 503]) {
    test('HTTP $code throws without echoing the key', () async {
      status = code;
      reply = '{"error": "x"}';
      await expectLater(
        client.generate(
          system: 'S',
          turns: const [GeminiTurn(fromUser: true, text: 'Q')],
        ),
        throwsA(
          isA<HttpException>().having(
            (e) => e.message,
            'message',
            allOf(contains('$code'), isNot(contains('test-key'))),
          ),
        ),
      );
    });
  }

  test('an invalid key reports Google\'s reason code, not the body', () async {
    status = 400;
    reply = jsonEncode({
      'error': {
        'message': 'API key not valid: test-key',
        'status': 'INVALID_ARGUMENT',
        'details': [
          {'reason': 'API_KEY_INVALID'},
        ],
      },
    });
    await expectLater(
      client.generate(
        system: 'S',
        turns: const [GeminiTurn(fromUser: true, text: 'Q')],
      ),
      throwsA(
        isA<GeminiHttpException>()
            .having((e) => e.statusCode, 'status', 400)
            .having((e) => e.reason, 'reason', 'API_KEY_INVALID')
            .having((e) => e.message, 'message', isNot(contains('test-key'))),
      ),
    );
  });

  test('a blocked prompt (no candidates) throws', () {
    expect(
      () => HttpGeminiClient.replyText('{"promptFeedback": {}}'),
      throwsFormatException,
    );
  });

  test('an empty answer throws', () {
    expect(
      () => HttpGeminiClient.replyText(
        '{"candidates": [{"content": {"parts": [{"text": "  "}]}}]}',
      ),
      throwsFormatException,
    );
  });

  test('reachable is true for a host that resolves', () async {
    expect(await client.reachable(), isTrue);
  });
}
