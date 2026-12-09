import 'package:alalay/services/nlp/local_questions.dart';
import 'package:alalay/services/nlp/name_mask.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NameMask', () {
    final mask = NameMask(['Lola Rosa', null, 'Juan dela Cruz', 'Maria']);

    test('hides names, keeps kinship words', () {
      final out = mask.mask('Sabi ni Lola Rosa, tatawag si Juan at si maria.');
      expect(out, isNot(contains('Rosa')));
      expect(out, isNot(contains('Juan')));
      expect(out.toLowerCase(), isNot(contains('maria')));
      expect(out, contains('Lola [PANGALAN'));
    });

    test('masks whole words only', () {
      expect(mask.mask('Mariano'), 'Mariano');
      expect(mask.mask('rosas'), 'rosas');
    });

    test('unmask restores the names', () {
      const text = 'Tatawag si Juan kay Rosa.';
      expect(mask.unmask(mask.mask(text)), text);
    });

    test('an unknown token is left alone', () {
      expect(mask.unmask('[PANGALAN99]'), '[PANGALAN99]');
    });

    test('no names, no change', () {
      expect(NameMask(const []).mask('Nasaan ang susi?'), 'Nasaan ang susi?');
    });

    test('masks and unmasks phone numbers and emails without touching dates', () {
      final m = NameMask(['Rosa']);
      const text =
          'Tumawag si Rosa sa 0917 123 4567 o rosa@example.com noong 2026-12-08.';
      final masked = m.mask(text);
      expect(masked, isNot(contains('0917 123 4567')));
      expect(masked, isNot(contains('rosa@example.com')));
      expect(masked, contains('[TELEPONO1]'));
      expect(masked, contains('[EMAIL1]'));
      expect(masked, contains('2026-12-08'));
      expect(m.unmask(masked), text);
    });
  });

  group('LocalQuestions', () {
    const cases = {
      'Anong oras na po?': LocalQuestion.time,
      'What time is it?': LocalQuestion.time,
      'Anong araw ngayon?': LocalQuestion.date,
      'Anong petsa ngayon po?': LocalQuestion.date,
      'Ano ang paalala ko ngayon?': LocalQuestion.remindersToday,
      'May paalala ba ako ngayon?': LocalQuestion.remindersToday,
      'Ano ang susunod na paalala?': LocalQuestion.nextReminder,
      'Ano ang kaya mong gawin?': LocalQuestion.help,
      'Kumusta ka, Lai?': LocalQuestion.greeting,
      'Magandang umaga po': LocalQuestion.greeting,
      'Salamat po': LocalQuestion.thanks,
    };
    cases.forEach((text, expected) {
      test(text, () => expect(LocalQuestions.match(text), expected));
    });

    test('recall and save sentences are left to the parser', () {
      for (final text in [
        'Anong oras ako uminom ng gamot?',
        'Nasaan ang salamin ko?',
        'Tandaan mo, nasa mesa ang susi',
        'Kumusta ang panahon bukas?',
      ]) {
        expect(LocalQuestions.match(text), isNull, reason: text);
      }
    });
  });
}
