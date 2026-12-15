import 'package:alalay/services/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Captures the plugin callbacks so a test can play the recognizer's events.
class _FakeStt extends Fake implements SpeechToText {
  SpeechErrorListener? onError;
  SpeechStatusListener? onStatus;
  SpeechResultListener? onResult;
  List<LocaleName> availableLocales = const [];
  bool throwOnLocales = false;
  bool initResult = true;
  bool listeningFlag = false;
  int cancelCalls = 0;
  final List<SpeechListenOptions?> listenOptionsHistory = [];

  @override
  bool get isListening => listeningFlag;

  @override
  dynamic noSuchMethod(Invocation i) {
    switch (i.memberName) {
      case #initialize:
        onError = i.namedArguments[#onError] as SpeechErrorListener?;
        onStatus = i.namedArguments[#onStatus] as SpeechStatusListener?;
        return Future.value(initResult);
      case #listen:
        onResult = i.namedArguments[#onResult] as SpeechResultListener?;
        listenOptionsHistory.add(
          i.namedArguments[#listenOptions] as SpeechListenOptions?,
        );
        listeningFlag = true;
        return Future<void>.value();
      case #stop:
        listeningFlag = false;
        return Future<void>.value();
      case #cancel:
        cancelCalls++;
        listeningFlag = false;
        return Future<void>.value();
      case #locales:
        if (throwOnLocales) return Future<List<LocaleName>>.error('boom');
        return Future.value(availableLocales);
    }
    return super.noSuchMethod(i);
  }

  void say(String words, {bool last = true}) => onResult!(
    SpeechRecognitionResult([
      SpeechRecognitionWords(words, null, 0.9),
    ], (last ? ResultType.finalResult : ResultType.partial).value),
  );

  void fail(String errorMsg, {bool permanent = true}) =>
      onError!(SpeechRecognitionError(errorMsg, permanent));
}

void main() {
  late _FakeStt stt;
  late SpeechToTextService speech;
  SpeechResult? result;

  void start({String localeId = 'fil-PH', bool onDevice = false}) {
    result = null;
    speech
        .listenOnce(localeId: localeId, onDevice: onDevice)
        .then((r) => result = r);
  }

  setUp(() {
    stt = _FakeStt();
    speech = SpeechToTextService(stt, () async => null, false);
  });

  group('Filipino speech recognition detection', () {
    test(
      'detects online-only Filipino support from native Android 13+ check',
      () async {
        speech = SpeechToTextService(
          stt,
          () async => {
            'recognitionAvailable': true,
            'onDeviceAvailable': true,
            'checkedSupport': true,
            'onlineLanguages': ['en-US', 'fil-PH'],
            'installedOnDeviceLanguages': ['en-US'],
            'supportedOnDeviceLanguages': ['en-US'],
          },
          true,
        );

        final support = await speech.checkFilipinoSupport();
        expect(support.supported, isTrue);
        expect(support.offlineInstalled, isFalse);
        expect(support.preferredLocale, 'fil-PH');
        expect(await speech.hasFilipinoLocale(), isTrue);
      },
    );

    test(
      'detects installed offline Filipino pack from native Android 13+ check',
      () async {
        speech = SpeechToTextService(
          stt,
          () async => {
            'recognitionAvailable': true,
            'onDeviceAvailable': true,
            'checkedSupport': true,
            'onlineLanguages': ['fil-PH'],
            'installedOnDeviceLanguages': ['fil-PH'],
            'supportedOnDeviceLanguages': ['fil-PH'],
          },
          true,
        );

        final support = await speech.checkFilipinoSupport();
        expect(support.supported, isTrue);
        expect(support.offlineInstalled, isTrue);
        expect(support.preferredLocale, 'fil-PH');
      },
    );

    test('reports unavailable when Filipino is genuinely absent', () async {
      speech = SpeechToTextService(
        stt,
        () async => {
          'recognitionAvailable': true,
          'onDeviceAvailable': true,
          'checkedSupport': true,
          'onlineLanguages': ['en-US', 'es-ES'],
          'installedOnDeviceLanguages': ['en-US'],
          'supportedOnDeviceLanguages': ['en-US'],
        },
        true,
      );

      final support = await speech.checkFilipinoSupport();
      expect(support.supported, isFalse);
      expect(support.offlineInstalled, isFalse);
      expect(await speech.hasFilipinoLocale(), isFalse);
    });

    test(
      'falls back to speech_to_text locales() when native check is unavailable',
      () async {
        stt.availableLocales = [
          LocaleName('en_US', 'English'),
          LocaleName('tl_PH', 'Tagalog (Philippines)'),
        ];
        final support = await speech.checkFilipinoSupport();
        expect(support.supported, isTrue);
        expect(support.offlineInstalled, isNull);
        expect(support.preferredLocale, 'tl-PH');
      },
    );

    test(
      'errors during locales lookup never become a false positive',
      () async {
        stt.throwOnLocales = true;
        final support = await speech.checkFilipinoSupport();
        expect(support.supported, isFalse);
        expect(await speech.hasFilipinoLocale(), isFalse);
      },
    );

    test('rejects malformed or non-Filipino language identifiers', () {
      expect(SpeechToTextService.isFilipinoLocaleId('fil-PH'), isTrue);
      expect(SpeechToTextService.isFilipinoLocaleId('fil_PH'), isTrue);
      expect(SpeechToTextService.isFilipinoLocaleId('fil'), isTrue);
      expect(SpeechToTextService.isFilipinoLocaleId('tl-PH'), isTrue);
      expect(SpeechToTextService.isFilipinoLocaleId('tl'), isTrue);
      expect(SpeechToTextService.isFilipinoLocaleId('en-PH'), isFalse);
      expect(SpeechToTextService.isFilipinoLocaleId('filipino'), isFalse);
      expect(SpeechToTextService.isFilipinoLocaleId(''), isFalse);
    });
  });

  group('Voice input lifecycle', () {
    testWidgets('words that arrive after the mic stops are kept', (
      tester,
    ) async {
      start();
      await tester.pump();
      stt.onStatus!(SpeechToText.notListeningStatus);
      await tester.pump(const Duration(seconds: 1));
      expect(result, isNull, reason: 'the turn must still wait for the words');

      stt.say('Ano ang kabisera ng Pilipinas');
      await tester.pump();
      expect(result?.text, 'Ano ang kabisera ng Pilipinas');
      expect(result?.errorCode, isNull);
      await tester.pump(SpeechToTextService.finalWait);
    });

    testWidgets(
      'words arriving after premature empty doneStatus are still captured',
      (tester) async {
        start();
        await tester.pump();
        stt.onStatus!(SpeechToText.doneStatus);
        await tester.pump(const Duration(milliseconds: 300));
        expect(result, isNull);

        stt.say('Magandang umaga');
        await tester.pump();
        expect(result?.text, 'Magandang umaga');
        expect(result?.errorCode, isNull);
      },
    );

    testWidgets('done with no words resolves as no-match after finalWait', (
      tester,
    ) async {
      start();
      await tester.pump();
      stt.onStatus!(SpeechToText.doneStatus);
      await tester.pump(SpeechToTextService.finalWait);
      expect(result?.hasText, isFalse);
      expect(result?.errorCode, 'error_no_match');
      expect(result?.speechNotUnderstood, isTrue);
      expect(result?.timedOut, isFalse);
    });

    testWidgets('distinguishes silence timeout from recognition error', (
      tester,
    ) async {
      start();
      await tester.pump();
      stt.fail('error_speech_timeout', permanent: true);
      await tester.pump();
      expect(result?.timedOut, isTrue);
      expect(result?.speechNotUnderstood, isFalse);

      start();
      await tester.pump();
      stt.fail('error_audio_error', permanent: true);
      await tester.pump();
      expect(result?.timedOut, isFalse);
      expect(result?.noMatch, isFalse);
      expect(result?.errorCode, 'error_audio_error');
    });

    testWidgets(
      'preserves recognized partial words on trailing no_match error',
      (tester) async {
        start();
        await tester.pump();
        stt.say('Magandang umaga', last: false);
        stt.fail('error_no_match', permanent: true);
        await tester.pump();
        expect(result?.hasText, isTrue);
        expect(result?.text, 'Magandang umaga');
        expect(result?.errorCode, isNull);
      },
    );

    testWidgets('cancels stale listening session before starting a retry', (
      tester,
    ) async {
      stt.listeningFlag = true;
      start();
      await tester.pump();
      expect(stt.cancelCalls, 1);
      stt.say('Kumusta');
      await tester.pump();
      expect(result?.text, 'Kumusta');
    });

    testWidgets('if done never comes, the last partial is used', (
      tester,
    ) async {
      start();
      await tester.pump();
      stt.say('Saket', last: false);
      stt.onStatus!(SpeechToText.notListeningStatus);
      await tester.pump(SpeechToTextService.finalWait);
      expect(result?.text, 'Saket');
    });

    testWidgets('safety timeout completes a stalled listen turn as timedOut', (
      tester,
    ) async {
      start();
      await tester.pump(SpeechToTextService.safetyTimeout);
      expect(result?.timedOut, isTrue);
      expect(result?.hasText, isFalse);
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
  });

  group('iOS recognizer error codes map like the Android ones', () {
    test('error_retry (heard nothing) is a timeout', () {
      expect(const SpeechResult(errorCode: 'error_retry').timedOut, isTrue);
      expect(const SpeechResult(errorCode: 'error_retry').noMatch, isTrue);
    });

    test('a missing on-device model is an unavailable language', () {
      expect(
        const SpeechResult(errorCode: 'error_assets_not_installed')
            .languageUnavailable,
        isTrue,
      );
    });

    test('a lost link to the recognizer is a network error', () {
      for (final code in [
        'error_speech_recognizer_connection_invalidated',
        'error_speech_recognizer_connection_interrupted',
      ]) {
        expect(SpeechResult(errorCode: code).isNetworkError, isTrue);
      }
    });

    test('the Android codes still map as before', () {
      expect(
        const SpeechResult(errorCode: 'error_speech_timeout').timedOut,
        isTrue,
      );
      expect(
        const SpeechResult(errorCode: 'error_network').isNetworkError,
        isTrue,
      );
      expect(const SpeechResult(errorCode: 'error_no_match').timedOut, isFalse);
      expect(const SpeechResult().isNetworkError, isFalse);
    });
  });
}
