import 'dart:async';

import 'package:alalay/services/voice/clip_player.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

/// The audio plugin, reduced to what [JustAudioClipPlayer] uses.
class _FakeAudio extends Fake implements AudioPlayer {
  final _states = StreamController<ProcessingState>.broadcast(sync: true);
  final _errors = StreamController<PlayerException>.broadcast(sync: true);
  int loads = 0;
  int plays = 0;
  bool sounding = false;

  void end() {
    sounding = false;
    _states.add(ProcessingState.completed);
  }

  void fail() => _errors.add(PlayerException(0, 'damaged', 0));

  @override
  Stream<ProcessingState> get processingStateStream => _states.stream;
  @override
  Stream<PlayerException> get errorStream => _errors.stream;
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> audioSources, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) async {
    loads++;
    return null;
  }

  @override
  Future<void> play() async {
    plays++;
    sounding = true;
  }

  @override
  Future<void> stop() async => sounding = false;
}

class _FakeSession extends Fake implements AudioSession {
  /// When set, asking for the audio focus waits for it.
  Completer<void>? hold;
  int configureFailures = 0;
  bool active = false;

  @override
  Future<void> configure(AudioSessionConfiguration configuration) async {
    if (configureFailures-- > 0) throw StateError('busy');
  }

  @override
  Future<bool> setActive(
    bool active, {
    AVAudioSessionSetActiveOptions? avAudioSessionSetActiveOptions,
    AndroidAudioFocusGainType? androidAudioFocusGainType,
    AndroidAudioAttributes? androidAudioAttributes,
    bool? androidWillPauseWhenDucked,
    AudioSessionConfiguration fallbackConfiguration =
        const AudioSessionConfiguration.music(),
  }) async {
    this.active = active;
    if (active) await hold?.future;
    return true;
  }

  @override
  Stream<AudioInterruptionEvent> get interruptionEventStream =>
      const Stream.empty();
  @override
  Stream<void> get becomingNoisyEventStream => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeAudio audio;
  late _FakeSession session;
  late JustAudioClipPlayer player;

  setUp(() {
    audio = _FakeAudio();
    session = _FakeSession();
    player = JustAudioClipPlayer(audio, session);
  });

  Future<bool> play(String asset) =>
      player.play([asset], speed: 1, volume: 0.5);

  /// Lets a playback get as far as it can (the cache folder is real I/O).
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  test('plays to the end, then gives the audio focus back', () async {
    final result = play('a.m4a');
    await settle();
    expect(audio.sounding, isTrue);
    expect(session.active, isTrue);
    audio.end();
    expect(await result, isTrue);
    expect(session.active, isFalse);
  });

  test('a damaged recording reports that it was not played', () async {
    final result = play('a.m4a');
    await settle();
    audio.fail();
    expect(await result, isFalse);
  });

  test('stop while waiting for the audio focus: nothing is heard', () async {
    session.hold = Completer();
    final result = play('a.m4a');
    await settle();
    expect(session.active, isTrue, reason: 'it is waiting for the focus');
    await player.stop();
    session.hold!.complete();
    expect(await result, isTrue);
    await settle();
    expect(audio.plays, 0);
    expect(audio.sounding, isFalse);
    expect(session.active, isFalse);
  });

  test('stop right after play is not missed', () async {
    final result = play('a.m4a');
    await player.stop();
    expect(await result.timeout(const Duration(seconds: 1)), isTrue);
    expect(audio.plays, 0);
  });

  test('of two plays at once only the last is heard, and both end', () async {
    final first = play('a.m4a');
    final second = play('b.m4a');
    expect(await first.timeout(const Duration(seconds: 1)), isTrue);
    await settle();
    expect(audio.plays, 1);
    audio.end();
    expect(await second, isTrue);
    expect(session.active, isFalse);
  });

  test('a failed start is tried again for the next recording', () async {
    session.configureFailures = 1;
    expect(await play('a.m4a'), isFalse);
    final result = play('a.m4a');
    await settle();
    expect(audio.sounding, isTrue);
    audio.end();
    expect(await result, isTrue);
  });
}
