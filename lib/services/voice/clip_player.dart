import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../utils/logger.dart';

/// Plays recordings of the voice. Abstract so tests need no audio plugin.
abstract class ClipPlayer {
  /// Plays [assets] one after another without a gap and completes when they
  /// end. Returns true when they were played or stopped, and false when they
  /// could not be played, so the caller can speak another way.
  Future<bool> play(
    List<String> assets, {
    required double speed,
    required double volume,
  });

  Future<void> stop();
}

/// [ClipPlayer] over just_audio. Nothing starts until the first recording.
///
/// The app handles audio focus and interruptions itself: the plugin's own
/// handling resumes in the middle of a sentence after a call, and never
/// completes when Android refuses the focus.
class JustAudioClipPlayer implements ClipPlayer {
  /// Tests pass a fake [audio] and [session].
  JustAudioClipPlayer([this._injectedAudio, this._injectedSession]);

  final AudioPlayer? _injectedAudio;
  final AudioSession? _injectedSession;

  /// Longer than any recording, even at the slowest speed. Playback that
  /// never reports its end must not leave the app waiting.
  static const Duration _limit = Duration(minutes: 2);

  /// The same iOS session as `FlutterTtsService`, so recordings, the phone
  /// voice and the microphone share it. Other sound is lowered on Android.
  static final _sessionConfig = AudioSessionConfiguration(
    avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
    avAudioSessionCategoryOptions:
        AVAudioSessionCategoryOptions.defaultToSpeaker |
        AVAudioSessionCategoryOptions.allowBluetooth |
        AVAudioSessionCategoryOptions.allowBluetoothA2dp |
        AVAudioSessionCategoryOptions.mixWithOthers,
    avAudioSessionMode: AVAudioSessionMode.voicePrompt,
    androidAudioAttributes: const AndroidAudioAttributes(
      contentType: AndroidAudioContentType.speech,
      usage: AndroidAudioUsage.media,
    ),
    androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
  );

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<(AudioPlayer, AudioSession)>? _ready;
  AudioPlayer? _player;
  AudioSession? _session;

  /// The playback in progress; completes with the result of [play].
  Completer<bool>? _current;

  /// The last stop, so a new playback never starts before it is done.
  Future<void> _releasing = Future.value();

  /// Events from before the clips are loaded belong to an older playback.
  bool _loaded = false;

  Future<(AudioPlayer, AudioSession)> _create() async {
    // The plugin copies each asset to a cache once and never refreshes it, so
    // after an app update the old recording would still play.
    try {
      await AudioPlayer.clearAssetCache();
    } catch (_) {
      // No cache folder yet.
    }
    final session = _session = _injectedSession ?? await AudioSession.instance;
    await session.configure(_sessionConfig);
    final player = _player =
        _injectedAudio ??
        AudioPlayer(
          handleInterruptions: false,
          handleAudioSessionActivation: false,
        );
    player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) _finish(true);
    });
    player.errorStream.listen((_) => _finish(false));
    // A call, an alarm or another app: stop. "Ulitin" says it again.
    session.interruptionEventStream.listen((event) {
      if (event.begin && event.type != AudioInterruptionType.duck) {
        unawaited(stop());
      }
    });
    // Headphones pulled out: iOS stops the sound without saying so.
    session.becomingNoisyEventStream.listen((_) => unawaited(stop()));
    return (player, session);
  }

  void _finish(bool played) {
    final current = _current;
    if (!_loaded || current == null || current.isCompleted) return;
    current.complete(played);
  }

  @override
  Future<bool> play(
    List<String> assets, {
    required double speed,
    required double volume,
  }) async {
    // Registered before the first wait, so a stop or a newer playback that
    // comes meanwhile always finds this one.
    final stopped = stop();
    final mine = _current = Completer<bool>();
    _loaded = false;
    try {
      await stopped;
      final (player, session) = await (_ready ??= _create());
      // The microphone changes the iOS session, so it is set every time.
      if (_isIOS) await session.configure(_sessionConfig);
      await player.setVolume(volume);
      await player.setSpeed(speed);
      if (mine.isCompleted) return true;
      await player.setAudioSources([
        for (final asset in assets) AudioSource.asset(asset),
      ]);
      if (mine.isCompleted) {
        if (_current == null) await player.stop();
        return true;
      }
      _loaded = true;
      // Without the focus it plays anyway: a reminder is never silent.
      await session.setActive(true);
      // Stopped meanwhile: playing now would start the player again.
      if (mine.isCompleted) return true;
      unawaited(
        player.play().catchError((Object _) {
          _finish(false);
        }),
      );
      return await mine.future.timeout(_limit, onTimeout: () => true);
    } catch (e, stack) {
      if (_player == null) _ready = null; // set up again next time
      if (mine.isCompleted) return true; // stopped while loading
      AppLogger.error('Recording failed to play', e, stack);
      return false;
    } finally {
      if (identical(_current, mine)) {
        _current = null;
        await (_releasing = _release());
      }
    }
  }

  @override
  Future<void> stop() async {
    final current = _current;
    if (current == null) return _releasing;
    _current = null;
    if (!current.isCompleted) current.complete(true);
    await (_releasing = _release());
  }

  Future<void> _release() async {
    try {
      await _player?.stop();
      // On iOS the session stays on: the phone voice and microphone share it.
      if (!_isIOS && _current == null) await _session?.setActive(false);
    } catch (e, stack) {
      AppLogger.error('Recording failed to stop', e, stack);
    }
  }
}
