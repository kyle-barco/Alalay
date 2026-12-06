import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const m = TextMatcher();

  group('normalize', () {
    test('lower case, no punctuation, no filler words', () {
      expect(m.normalize('Yung SALAMIN ko po!'), 'salamin');
      expect(m.normalize("'Yung susi sa bahay?"), 'susi bahay');
      expect(m.normalize('Naka-lock na ang pinto.'), 'nakalock na pinto');
      expect(m.normalize('Niña, Ñ'), 'nina n');
    });
  });

  group('levenshtein', () {
    test('known distances', () {
      expect(m.levenshtein('salamin', 'salamin'), 0);
      expect(m.levenshtein('salamin', 'salamim'), 1);
      expect(m.levenshtein('kitten', 'sitting'), 3);
      expect(m.levenshtein('', 'abc'), 3);
    });
  });

  group('wordsMatch by length', () {
    test('short words (<=3) must be exact', () {
      expect(m.wordsMatch('ref', 'ref'), isTrue);
      expect(m.wordsMatch('ref', 'reg'), isFalse);
    });
    test('4 to 7 letters allow 1 edit', () {
      expect(m.wordsMatch('susi', 'susy'), isTrue);
      expect(m.wordsMatch('salamin', 'salamim'), isTrue);
      expect(m.wordsMatch('salamin', 'salimim'), isFalse);
    });
    test('8+ letters allow 2 edits', () {
      expect(m.wordsMatch('cellphone', 'selphone'), isTrue);
      // 3 edits even after phonetic normalization: too different.
      expect(m.wordsMatch('kalamansi', 'kalabasa'), isFalse);
      // e/i spelling variants of one word now match ("medicine").
      expect(m.wordsMatch('medisina', 'medecine'), isTrue);
    });
  });

  group('phrase and answer matching', () {
    test('every query word must appear', () {
      expect(m.phraseMatches('susi', 'susi ng bahay'), isTrue);
      expect(m.phraseMatches('susi bahay', 'susi'), isFalse);
      expect(m.phraseMatches('po', 'anything'), isFalse); // empty after filler
    });

    test('Sanayin answers', () {
      final keywords = ['ibabaw', 'ref'];
      expect(m.answerMatches('Nasa ibabaw po ng ref', keywords), isTrue);
      expect(
        m.answerMatches('nasa ibabaw ng mesa', keywords, requireAll: true),
        isFalse,
      );
      expect(m.answerMatches('Hindi ko po maalala', keywords), isFalse);
    });

    test('lineCoverage tolerates OCR noise', () {
      const ocr = 'MERALCO\nAm0unt Due  P1,250.00\nDue Date Nov 30 2026';
      expect(m.lineCoverage('Amount Due P1,250.00', ocr), greaterThan(0.6));
      expect(m.lineCoverage('Pay with GCash today', ocr), lessThan(0.3));
    });
  });

  group('Synonyms', () {
    final s = Synonyms();

    test('canonical forms', () {
      expect(s.canonicalize('antipara'), 'salamin');
      expect(s.canonicalize('Yung eyeglasses ko po'), 'salamin');
      expect(s.canonicalize('salamin sa mata'), 'salamin');
      expect(s.canonicalize('keys'), 'susi');
      expect(s.canonicalize('susi ng bahay'), 'susi');
      expect(s.canonicalize('tsinelas'), 'tsinelas');
      expect(s.canonicalize('payong na pula'), 'payong na pula');
    });

    test('variants share the canonical form', () {
      expect(s.variantsOf('glasses'), containsAll(['salamin', 'antipara']));
    });
  });

  group('Filipino phonetic matching and keyword recall (SA-06)', () {
    const m = TextMatcher();

    test('matches common Tagalog/Taglish STT phonetic variants', () {
      expect(m.wordsMatch('telepono', 'telefono'), isTrue);
      expect(m.wordsMatch('kape', 'kafe'), isTrue);
      expect(m.wordsMatch('benta', 'venta'), isTrue);
      expect(m.wordsMatch('mesa', 'misa'), isTrue);
      expect(m.wordsMatch('doktor', 'duktur'), isTrue);
      expect(m.wordsMatch('pera', 'peda'), isTrue);
    });

    test(
      'does not match short unrelated words after phonetic normalization',
      () {
        expect(m.wordsMatch('aso', 'pusa'), isFalse);
        expect(m.wordsMatch('mesa', 'baso'), isFalse);
        expect(m.wordsMatch('oo', 'hindi'), isFalse);
      },
    );

    test('keywordRecall ignores extra polite or conversational words', () {
      final recall = m.keywordRecall(
        'Nasa ibabaw po ng misa sa kusina ko iniwan',
        const ['ibabaw', 'mesa', 'kusina'],
      );
      expect(recall, 1.0);
      expect(
        m.answerMatches('Nasa ibabaw po ng misa sa kusina ko iniwan', const [
          'ibabaw',
          'mesa',
          'kusina',
        ]),
        isTrue,
      );
    });

    test('answerMatches rejects partial 1-of-3 hit when minRecall is 0.5', () {
      expect(
        m.answerMatches('Nasa kusina po', const ['ibabaw', 'mesa', 'kusina']),
        isFalse,
      );
    });
  });
}
