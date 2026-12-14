import 'package:alalay/services/tts_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Records what the service asks of the TTS plugin.
class _FakeFlutterTts extends Fake implements FlutterTts {
  _FakeFlutterTts({this.available = const {}, this.installed = const {}});

  final Set<String> available;
  final Set<String> installed;
  int installedChecks = 0;
  bool? sharedInstance;
  IosTextToSpeechAudioCategory? category;
  List<IosTextToSpeechAudioCategoryOptions>? options;

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) async => 1;

  @override
  void setProgressHandler(ProgressHandler callback) {}

  @override
  void setErrorHandler(ErrorHandler handler) {}

  @override
  Future<dynamic> setSharedInstance(bool sharedSession) async {
    sharedInstance = sharedSession;
  }

  @override
  Future<dynamic> setIosAudioCategory(
    IosTextToSpeechAudioCategory category,
    List<IosTextToSpeechAudioCategoryOptions> options, [
    IosTextToSpeechAudioMode mode = IosTextToSpeechAudioMode.defaultMode,
  ]) async {
    this.category = category;
    this.options = options;
  }

  @override
  Future<dynamic> isLanguageAvailable(String language) async =>
      available.contains(language);

  @override
  Future<dynamic> isLanguageInstalled(String language) async {
    installedChecks++;
    return installed.contains(language);
  }
}

void main() {
  group('on an iPhone', () {
    test('an available Filipino voice counts without isLanguageInstalled, '
        'which iOS does not have', () async {
      final tts = _FakeFlutterTts(available: {'fil-PH'});
      final service = FlutterTtsService(tts, true);
      expect(await service.isFilipinoVoiceAvailable(), isTrue);
      expect(tts.installedChecks, 0);
    });

    test('speech plays through the speaker and with the Silent switch on, '
        'in one session with the microphone', () async {
      final tts = _FakeFlutterTts();
      await FlutterTtsService(tts, true).isFilipinoVoiceAvailable();
      expect(tts.sharedInstance, isTrue);
      expect(tts.category, IosTextToSpeechAudioCategory.playAndRecord);
      expect(
        tts.options,
        contains(IosTextToSpeechAudioCategoryOptions.defaultToSpeaker),
      );
    });
  });

  group('on Android', () {
    test('the voice must also be installed', () async {
      final tts = _FakeFlutterTts(available: {'fil-PH'});
      final service = FlutterTtsService(tts, false);
      expect(await service.isFilipinoVoiceAvailable(), isFalse);
      expect(tts.installedChecks, greaterThan(0));
      expect(tts.sharedInstance, isNull, reason: 'no iOS audio session');
    });

    test('an installed Filipino voice counts', () async {
      final tts = _FakeFlutterTts(available: {'fil-PH'}, installed: {'fil-PH'});
      expect(
        await FlutterTtsService(tts, false).isFilipinoVoiceAvailable(),
        isTrue,
      );
    });
  });
}
