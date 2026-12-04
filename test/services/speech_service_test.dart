import 'package:alalay/services/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Captures the plugin callbacks so a test can play the recognizer's events.
class _FakeStt extends Fake implements SpeechToText {
  SpeechStatusListener? onStatus;
  SpeechResultListener? onResult;

  @override
  dynamic noSuchMethod(Invocation i) {
    switch (i.memberName) {
      case #initialize:
        onStatus = i.namedArguments[#onStatus] as SpeechStatusListener?;
        return Future.value(true);
      case #listen:
        onResult = i.namedArguments[#onResult] as SpeechResultListener?;
        return Future<void>.value();
      case #stop:
        return Future<void>.value();
    }
    return super.noSuchMethod(i);
  }

  void say(String words, {bool last = true}) => onResult!(
    SpeechRecognitionResult([
      SpeechRecognitionWords(words, null, 0.9),
    ], (last ? ResultType.finalResult : ResultType.partial).value),
  );
}

void main() {
  late _FakeStt stt;
  late SpeechToTextService speech;
  SpeechResult? result;

  void start() {
    result = null;
    speech.listenOnce(localeId: 'fil-PH').then((r) => result = r);
  }

  setUp(() {
    stt = _FakeStt();
    speech = SpeechToTextService(stt);
  });

  testWidgets('words that arrive after the mic stops are kept', (tester) async {
    start();
    await tester.pump();
    stt.onStatus!(SpeechToText.notListeningStatus);
    await tester.pump(const Duration(seconds: 1));
    expect(result, isNull, reason: 'the turn must still wait for the words');

    stt.say('Ano ang kabisera ng Pilipinas');
    await tester.pump();
    expect(result?.text, 'Ano ang kabisera ng Pilipinas');
    expect(result?.errorCode, isNull);
    // Let the fallback timer run out.
    await tester.pump(SpeechToTextService.finalWait);
  });

  testWidgets('done with no words is a no-match', (tester) async {
    start();
    await tester.pump();
    stt.onStatus!(SpeechToText.doneStatus);
    await tester.pump();
    expect(result?.hasText, isFalse);
    expect(result?.errorCode, 'error_no_match');
  });

  testWidgets('if done never comes, the last partial is used', (tester) async {
    start();
    await tester.pump();
    stt.say('Saket', last: false);
    stt.onStatus!(SpeechToText.notListeningStatus);
    await tester.pump(SpeechToTextService.finalWait);
    expect(result?.text, 'Saket');
  });

  testWidgets('a stale fallback timer does not end the next turn', (
    tester,
  ) async {
    start();
    await tester.pump();
    stt.onStatus!(SpeechToText.notListeningStatus);
    stt.say('una');
    await tester.pump();
    expect(result?.text, 'una');

    start(); // second turn, while turn 1's fallback timer is still pending
    await tester.pump(SpeechToTextService.finalWait);
    expect(result, isNull);

    stt.say('pangalawa');
    await tester.pump();
    expect(result?.text, 'pangalawa');
  });
}
