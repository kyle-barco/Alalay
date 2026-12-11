import 'package:alalay/services/nlp/tts_caption_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mapper = TtsCaptionMapper();

  group('TtsCaptionMapper', () {
    test('maps exact offsets when spokenText matches lineText', () {
      final span = mapper.mapProgress(
        lineText: 'Magandang umaga po',
        spokenText: 'Magandang umaga po',
        start: 10,
        end: 15,
      );
      expect(span, const CaptionWordSpan(10, 15));
    });

    test('maps word across punctuation and whitespace differences', () {
      final span = mapper.mapProgress(
        lineText: 'Total: ₱1,250.00!',
        spokenText: 'Total 1250.00',
        start: 0,
        end: 5,
      );
      expect(span, const CaptionWordSpan(0, 5));
    });

    test('picks closest occurrence when a word repeats', () {
      final span = mapper.mapProgress(
        lineText: 'Oo, tama po, oo!',
        spokenText: 'Oo tama po oo',
        start: 11,
        end: 13,
      );
      expect(span, const CaptionWordSpan(13, 15));
    });

    test('returns null on out-of-range or unmapped progress', () {
      expect(
        mapper.mapProgress(
          lineText: 'Hello world',
          spokenText: 'Hello world',
          start: -1,
          end: 5,
        ),
        isNull,
      );
      expect(
        mapper.mapProgress(
          lineText: 'Hello world',
          spokenText: 'Hello world',
          start: 6,
          end: 99,
        ),
        isNull,
      );
      expect(
        mapper.mapProgress(
          lineText: 'Hello world',
          spokenText: 'Different text',
          start: 0,
          end: 9,
        ),
        isNull,
      );
    });
  });
}
