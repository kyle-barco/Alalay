import 'dart:async';

import 'package:alalay/controllers/screen_reader_controller.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _ThrowingTts extends FakeTts {
  @override
  Future<void> speak(String text, {bool slower = false}) async {
    throw StateError('TTS engine unavailable');
  }
}

void main() {
  test(
    'reads non-empty lines sequentially in order and stops at the end',
    () async {
      final tts = FakeTts();
      final feedback = FakeFeedback();
      final c = ScreenReaderController(tts: tts, feedback: feedback);

      final lines = <String?>[];
      c.addListener(() => lines.add(c.currentLine));

      await c.toggle(['Card 1 Title', '  ', 'Card 1 Body', '', 'Card 2 Title']);

      expect(tts.spoken, ['Card 1 Title', 'Card 1 Body', 'Card 2 Title']);
      expect(feedback.played, [FeedbackPattern.reply]);
      expect(c.isReading, isFalse);
      expect(c.currentLine, isNull);
      expect(c.currentIndex, isNull);
      expect(c.isSpeakingLine('Card 1 Title'), isFalse);
      expect(lines, [
        null,
        'Card 1 Title',
        'Card 1 Body',
        'Card 2 Title',
        null,
      ]);
    },
  );

  test(
    'toggle while reading stops immediately and skips remaining lines',
    () async {
      final tts = FakeTts();
      final feedback = FakeFeedback();
      final c = ScreenReaderController(tts: tts, feedback: feedback);

      final hold = Completer<void>();
      tts.hold = hold;

      final reading = c.toggle(['Line 1', 'Line 2', 'Line 3']);
      expect(c.isReading, isTrue);
      expect(c.currentLine, 'Line 1');
      expect(c.currentIndex, 0);
      expect(c.isSpeakingLine('Line 1'), isTrue);
      expect(c.isSpeakingLine('Line 2'), isFalse);
      expect(tts.spoken, ['Line 1']);

      // Second tap stops reading immediately.
      await c.toggle(['Line 1', 'Line 2', 'Line 3']);
      expect(c.isReading, isFalse);
      expect(c.currentLine, isNull);
      expect(c.currentIndex, isNull);
      expect(c.isSpeakingLine('Line 1'), isFalse);
      expect(tts.stops, 1);

      // Release the held first utterance; remaining lines must not be spoken.
      hold.complete();
      await reading;

      expect(tts.spoken, ['Line 1']);
      expect(c.isReading, isFalse);
    },
  );

  test('ignores empty line lists without activating reading state', () async {
    final tts = FakeTts();
    final feedback = FakeFeedback();
    final c = ScreenReaderController(tts: tts, feedback: feedback);

    await c.toggle(['', '   ']);

    expect(tts.spoken, isEmpty);
    expect(c.isReading, isFalse);
  });

  test('handles TTS errors gracefully and resets isReading to false', () async {
    final tts = _ThrowingTts();
    final feedback = FakeFeedback();
    final c = ScreenReaderController(tts: tts, feedback: feedback);

    await c.toggle(['Unang linya']);

    expect(c.isReading, isFalse);
  });

  test('dispose while reading stops TTS cleanly', () async {
    final tts = FakeTts();
    final feedback = FakeFeedback();
    final c = ScreenReaderController(tts: tts, feedback: feedback);

    final hold = Completer<void>();
    tts.hold = hold;

    final reading = c.toggle(['Line 1', 'Line 2']);
    expect(c.isReading, isTrue);

    c.dispose();
    expect(tts.stops, 1);

    hold.complete();
    await reading;
    expect(tts.spoken, ['Line 1']);
  });
}
