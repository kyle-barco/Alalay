import 'dart:async';

import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/voice/recorded_voice_tts_service.dart';
import 'package:alalay/services/voice/voice_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

const _saved = 'Naitala ko na po.';
const _typed = 'Naitala ko po: salamin, nasa ibabaw ng ref.';
const _savedFile = 'assets/voice/assistant/saved.m4a';

VoiceManifest _manifest() => VoiceManifest.fromJson(const {
  'clips': {
    'saved': {'file': 'assistant/saved.m4a', 'kind': 'whole', 'text': _saved},
    'part_ngayon_ay': {
      'file': 'parts/part_ngayon_ay.m4a',
      'kind': 'part',
      'text': 'Ngayon po ay',
    },
    'time_08_umaga': {
      'file': 'parts/time_08_umaga.m4a',
      'kind': 'number',
      'text': 'alas-otso ng umaga',
    },
  },
});

void main() {
  late FakeTts phone;
  late FakeClipPlayer player;
  late RecordedVoiceTtsService voice;

  setUp(() {
    phone = FakeTts();
    player = FakeClipPlayer();
    voice = RecordedVoiceTtsService(
      fallback: phone,
      player: player,
      loadManifest: () async => _manifest(),
    );
  });

  test('a recorded sentence plays its file, not the phone voice', () async {
    await voice.speak(_saved);
    expect(player.played, [
      [_savedFile],
    ]);
    expect(phone.spoken, isEmpty);
  });

  test('a time is joined from its pieces, in order', () async {
    await voice.speak('Ngayon po ay 8:00 ng umaga.');
    expect(player.played.single, [
      'assets/voice/parts/part_ngayon_ay.m4a',
      'assets/voice/parts/time_08_umaga.m4a',
    ]);
  });

  test('text without a recording goes to the phone voice', () async {
    await voice.speak(_typed, slower: true);
    expect(player.played, isEmpty);
    expect(phone.spoken, [_typed]);
    expect(phone.slowerFlags, [true]);
  });

  test('a broken recording is said by the phone voice instead', () async {
    player.works = false;
    await voice.speak(_saved);
    expect(phone.spoken, [_saved]);
  });

  test('with no recordings bundled, everything is said as before', () async {
    voice = RecordedVoiceTtsService(
      fallback: phone,
      player: player,
      loadManifest: () async =>
          VoiceManifest.fromJson(const {'clips': <String, dynamic>{}}),
    );
    await voice.speak(_saved);
    expect(phone.spoken, [_saved]);
    expect(player.played, isEmpty);
  });

  test('empty text says nothing', () async {
    await voice.speak('  ');
    expect(phone.spoken, isEmpty);
    expect(player.played, isEmpty);
  });

  test('stop ends the recording and does not start the phone voice', () async {
    player.hold = Completer();
    final speaking = voice.speak(_saved);
    await pumpEventQueue();
    await voice.stop();
    await speaking; // completes
    expect(phone.stops, greaterThan(0));
    expect(phone.spoken, isEmpty);
  });

  test('stop reaches the phone voice at once', () async {
    player.hold = Completer();
    unawaited(voice.speak(_saved));
    await pumpEventQueue();
    final stops = phone.stops;
    final stopping = voice.stop();
    expect(phone.stops, stops + 1);
    await stopping;
  });

  test('a new sentence replaces the one being played', () async {
    player.hold = Completer();
    final first = voice.speak(_saved);
    await pumpEventQueue();
    await voice.speak(_typed);
    await first;
    expect(phone.spoken, [_typed]);
  });

  test('of two quick sentences only the last is said', () async {
    await Future.wait([voice.speak(_typed), voice.speak(_saved)]);
    expect(phone.spoken, isEmpty);
    expect(player.played, hasLength(1));
  });

  test(
    'stop right after speak, before the list is loaded, stays silent',
    () async {
      final speaking = voice.speak(_saved);
      await voice.stop();
      await speaking;
      expect(player.played, isEmpty);
      expect(phone.spoken, isEmpty);
    },
  );

  test('volume and speed settings reach the recordings (SU-03)', () async {
    for (final (rate, speed) in const [
      (0.3, 0.667),
      (0.45, 1.0),
      (0.6, 1.333),
    ]) {
      await voice.applySettings(AppSettings(speechRate: rate, volume: 0.4));
      await voice.speak(_saved);
      expect(player.speeds.last, closeTo(speed, 0.001));
      expect(player.volumes.last, 0.4);
    }
    expect(phone.applied?.volume, 0.4);
  });

  test('"Mas mabagal" slows one playback only (CC-02)', () async {
    await voice.speak(_saved, slower: true);
    await voice.speak(_saved);
    expect(player.speeds, [AppSettings.slowerFactor, 1.0]);
  });
}
