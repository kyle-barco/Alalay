import '../../models/app_settings.dart';
import '../../utils/logger.dart';
import '../tts_service.dart';
import 'clip_player.dart';
import 'voice_manifest.dart';

/// Speaks with recordings of a real voice, and with the phone's own voice
/// when a sentence is not recorded or cannot be played (custom-voice FR-1 to
/// FR-4). The senior always hears something.
class RecordedVoiceTtsService implements TtsService {
  RecordedVoiceTtsService({
    required this._fallback,
    required this._player,
    this._loadManifest = VoiceManifest.load,
  });

  /// Recordings are made at the normal speed and still sound natural in this
  /// range.
  static const double minSpeed = 0.6;
  static const double maxSpeed = 1.4;

  final TtsService _fallback;
  final ClipPlayer _player;
  final Future<VoiceManifest> Function() _loadManifest;
  late final Future<VoiceManifest> _manifest = _loadManifest();

  double _speed = 1;
  double _volume = AppSettings.defaultVolume;

  /// Goes up with every [speak] and [stop]; an older run then does nothing.
  int _run = 0;

  @override
  Future<void> applySettings(AppSettings settings) async {
    _speed = (settings.speechRate / AppSettings.defaultSpeechRate).clamp(
      minSpeed,
      maxSpeed,
    );
    _volume = settings.volume;
    await _fallback.applySettings(settings);
  }

  @override
  Future<void> speak(String text, {bool slower = false}) async {
    if (text.trim().isEmpty) return;
    final run = ++_run;
    await _player.stop();
    final assets = (await _manifest).assetsFor(text);
    if (run != _run) return;

    if (assets != null) {
      await _fallback.stop();
      if (run != _run) return;
      final played = await _player.play(
        assets,
        speed: slower ? _speed * AppSettings.slowerFactor : _speed,
        volume: _volume,
      );
      if (played || run != _run) return;
      AppLogger.warn('Recording unavailable; using the phone voice');
    }
    await _fallback.speak(text, slower: slower);
  }

  @override
  Future<void> stop() async {
    _run++;
    await Future.wait([_player.stop(), _fallback.stop()]);
  }

  /// Word positions come from the phone voice only; recordings have none, and
  /// captions then highlight the whole line.
  @override
  Stream<TtsProgress> get progress => _fallback.progress;

  @override
  Future<bool> isFilipinoVoiceAvailable() =>
      _fallback.isFilipinoVoiceAvailable();
}
