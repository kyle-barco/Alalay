import 'package:alalay/config/app_config.dart';
import 'package:alalay/config/prompts.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/services/ai/gemini_client.dart';
import 'package:alalay/services/ai/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Live smoke test against the real Gemini API: proves that Lai's actual
/// requests (full intent schema, validator, name masking) get real answers.
/// Skipped without a key, so CI and plain `flutter test` stay offline. Run:
///   flutter test test/services/ai/gemini_live_test.dart --dart-define-from-file=secrets.json
void main() {
  const noKey = AppConfig.geminiApiKey == '';
  late GeminiAiService ai;

  setUp(() {
    ai = GeminiAiService(
      client: HttpGeminiClient(AppConfig.geminiApiKey),
      names: () => ['Lola Nena'],
    );
  });

  group(
    'live Gemini',
    skip: noKey ? 'no GEMINI_API_KEY compiled in' : null,
    () {
      test('host is reachable', () async {
        expect(await ai.reachable(), isTrue);
      });

      test('intent: a general question is everyday_question', () async {
        final intent = await ai.extractIntent(
          IntentRequest(
            transcript: 'Ano ang kabisera ng Japan?',
            now: DateTime(2026, 12, 6, 10),
          ),
        );
        expect(ai.lastFailure, isNull);
        expect(intent?.intent, IntentType.everydayQuestion);
      });

      test('everyday reply is Filipino with po', () async {
        final reply = await ai.phraseEverydayReply(
          'Ano ang kabisera ng Japan?',
        );
        expect(ai.lastFailure, isNull);
        expect(reply, isNotNull);
        expect(reply!.toLowerCase(), contains('tokyo'));
        expect(RegExp(r'\b(po|opo)\b').hasMatch(reply.toLowerCase()), isTrue);
      });

      test('follow-up uses the chat history', () async {
        final reply = await ai.phraseEverydayReply(
          'Ilan ang tao doon?',
          history: const [
            GeminiTurn(fromUser: true, text: 'Ano ang kabisera ng Japan?'),
            GeminiTurn(
              fromUser: false,
              text: 'Tokyo po ang kabisera ng Japan.',
            ),
          ],
        );
        expect(ai.lastFailure, isNull);
        expect(reply, isNotNull);
        expect(reply!.toLowerCase(), contains('tokyo'));
      });
    },
  );
}
