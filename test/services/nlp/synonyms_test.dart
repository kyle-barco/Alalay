import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final synonyms = Synonyms();
  const matcher = TextMatcher();

  group('Synonyms', () {
    test('every word maps to the first word of its group', () {
      for (final group in Synonyms.groups) {
        final canonical = matcher.normalize(group.first);
        for (final word in group) {
          expect(synonyms.canonicalize(word), canonical, reason: word);
        }
      }
    });

    test('no word belongs to two groups', () {
      final seen = <String, String>{};
      for (final group in Synonyms.groups) {
        for (final word in group) {
          final key = matcher.normalize(word);
          final owner = seen[key];
          expect(
            owner == null || owner == group.first,
            isTrue,
            reason: '"$word" is in "$owner" and "${group.first}"',
          );
          seen[key] = group.first;
        }
      }
    });

    test('maps Taglish phrases and leaves unknown words alone', () {
      expect(synonyms.canonicalize('Yung antipara ko'), 'salamin');
      expect(synonyms.canonicalize('payong'), 'payong');
      expect(synonyms.canonicalize('lampshade'), 'lampshade');
      expect(synonyms.canonicalize(''), '');
    });

    test('variantsOf includes the canonical form and its synonyms', () {
      final v = synonyms.variantsOf('eyeglasses');
      expect(v, containsAll(['salamin', 'antipara', 'eyeglasses']));
      expect(v.contains('susi'), isFalse);
    });
  });
}
