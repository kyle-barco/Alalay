import 'package:alalay/controllers/spoken_reply_mixin.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:alalay/services/tts_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _Speaker extends ChangeNotifier with SpokenReplyMixin {
  _Speaker(this.tts, this.feedback);

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;

  void poke() => safeNotify();
}

void main() {
  late FakeTts tts;
  late FakeFeedback feedback;
  late _Speaker speaker;

  setUp(() {
    tts = FakeTts();
    feedback = FakeFeedback();
    speaker = _Speaker(tts, feedback);
  });

  test('say shows the caption, vibrates and speaks (CC-01, CC-02)', () async {
    await speaker.say('Kumusta po', pattern: FeedbackPattern.confirm);
    expect(speaker.caption, 'Kumusta po');
    expect(tts.spoken, ['Kumusta po']);
    expect(feedback.played, [FeedbackPattern.confirm]);
    expect(speaker.isSpeaking, isFalse);
  });

  test('say uses the reply pattern by default', () async {
    await speaker.say('Opo');
    expect(feedback.played, [FeedbackPattern.reply]);
  });

  test('Ulitin replays the caption; Mas mabagal replays it slower', () async {
    await speaker.say('Isa pa po');
    await speaker.repeatCaption();
    await speaker.repeatSlower();
    expect(tts.spoken, ['Isa pa po', 'Isa pa po', 'Isa pa po']);
    expect(tts.slowerFlags, [false, false, true]);
  });

  test('replay with no caption says nothing', () async {
    await speaker.repeatCaption();
    expect(tts.spoken, isEmpty);
    expect(feedback.played, isEmpty);
  });

  test('no vibration when feedback is switched off', () async {
    feedback.enabled = false;
    await speaker.say('Tahimik po');
    expect(feedback.played, isEmpty);
    expect(tts.spoken, ['Tahimik po']);
  });

  test('safeNotify after dispose does not throw', () {
    speaker.dispose();
    expect(speaker.poke, returnsNormally);
  });
}
