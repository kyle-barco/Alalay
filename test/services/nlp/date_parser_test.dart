import 'package:alalay/services/nlp/date_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = DateParser();
  final now = DateTime(2026, 11, 23, 10); // Monday

  List<DateTime> dates(String text) =>
      parser.findDates(text, now: now).map((m) => m.date).toList();

  group('dates on documents', () {
    test('numeric, month first as on Philippine bills', () {
      expect(dates('Due: 11/30/26'), [DateTime(2026, 11, 30)]);
      expect(dates('Due: 11/30/2026'), [DateTime(2026, 11, 30)]);
      expect(dates('Petsa 30/11/2026'), [DateTime(2026, 11, 30)]);
      expect(dates('2026-12-05'), [DateTime(2026, 12, 5)]);
    });

    test('English month names', () {
      expect(dates('Due Date: Nov 30, 2026'), [DateTime(2026, 11, 30)]);
      expect(dates('November 30 2026'), [DateTime(2026, 11, 30)]);
      expect(dates('30 Nov 2026'), [DateTime(2026, 11, 30)]);
      expect(dates('30-Nov-2026'), [DateTime(2026, 11, 30)]);
      expect(dates('Dec. 5'), [DateTime(2026, 12, 5)]);
    });

    test('Filipino month names', () {
      expect(dates('30 Nobyembre 2026'), [DateTime(2026, 11, 30)]);
      expect(dates('Nobyembre 30, 2026'), [DateTime(2026, 11, 30)]);
      expect(dates('ika-5 ng Disyembre'), [DateTime(2026, 12, 5)]);
      // No year, already months past: next year's January.
      expect(dates('Enero 15'), [DateTime(2027, 1, 15)]);
    });

    test('month-year expiry dates mean the end of that month', () {
      expect(dates('EXP 11/2027'), [DateTime(2027, 11, 30)]);
      expect(dates('Exp: Feb 2028'), [DateTime(2028, 2, 29)]);
    });

    test('"may" is a month only with a year', () {
      expect(dates('may 5 na tableta'), isEmpty);
      expect(dates('May 5, 2027'), [DateTime(2027, 5, 5)]);
    });

    test('amounts, phone and account numbers are not dates', () {
      expect(dates('Amount Due ₱1,250.00'), isEmpty);
      expect(dates('0917-123-4567'), isEmpty);
      expect(dates('Account No. 123-45-6789'), isEmpty);
    });

    test('impossible dates are skipped', () {
      expect(dates('02/30/2026'), isEmpty);
      expect(dates('13/13/2026'), isEmpty);
    });

    test('several dates in order', () {
      expect(dates('From Oct 15, 2026 to Nov 14, 2026'), [
        DateTime(2026, 10, 15),
        DateTime(2026, 11, 14),
      ]);
    });
  });

  group('times', () {
    test('Filipino "alas" with and without a period', () {
      expect(parser.findTime('alas tres ng hapon'), (hour: 15, minute: 0));
      expect(parser.findTime('alas-otso ng umaga'), (hour: 8, minute: 0));
      expect(parser.findTime('alas otso ng gabi'), (hour: 20, minute: 0));
      expect(parser.findTime('alas dose ng tanghali'), (hour: 12, minute: 0));
      expect(parser.findTime('alas singko y medya'), (hour: 17, minute: 30));
    });

    test('without a period: 1-6 afternoon, 7-11 morning', () {
      expect(parser.findTime('alas tres'), (hour: 15, minute: 0));
      expect(parser.findTime('alas otso'), (hour: 8, minute: 0));
    });

    test('am/pm and clock times', () {
      expect(parser.findTime('10:30 AM'), (hour: 10, minute: 30));
      expect(parser.findTime('3pm'), (hour: 15, minute: 0));
      expect(parser.findTime('12 am'), (hour: 0, minute: 0));
      expect(parser.findTime('8:00 ng gabi'), (hour: 20, minute: 0));
      expect(parser.findTime('14:00'), (hour: 14, minute: 0));
      expect(parser.findTime('walang oras'), isNull);
    });
  });

  group('spoken "when"', () {
    test('"bukas ng alas tres" is tomorrow at 3 in the afternoon', () {
      final w = parser.parseWhen('bukas ng alas tres', now: now)!;
      expect(w.dateTime, DateTime(2026, 11, 24, 15));
      expect(w.hasDate, isTrue);
      expect(w.hasTime, isTrue);
    });

    test('a time only: today if ahead, else tomorrow', () {
      expect(
        parser.parseWhen('alas tres', now: now)!.dateTime,
        DateTime(2026, 11, 23, 15),
      );
      expect(
        parser.parseWhen('alas otso ng umaga', now: now)!.dateTime,
        DateTime(2026, 11, 24, 8),
      );
    });

    test('a day only defaults to 8 in the morning and says no time', () {
      final w = parser.parseWhen('sa makalawa', now: now)!;
      expect(w.dateTime, DateTime(2026, 11, 25, 8));
      expect(w.hasTime, isFalse);
    });

    test('weekday names mean the next one', () {
      expect(
        parser.parseWhen('sa Lunes ng alas nuwebe', now: now)!.dateTime,
        DateTime(2026, 11, 30, 9),
      );
      expect(
        parser.parseWhen('Biyernes', now: now)!.dateTime,
        DateTime(2026, 11, 27, 8),
      );
    });

    test('"mamayang gabi alas siyete" is tonight', () {
      expect(
        parser
            .parseWhen('mamayang gabi alas siyete ng gabi', now: now)!
            .dateTime,
        DateTime(2026, 11, 23, 19),
      );
    });

    test('nothing about time -> null', () {
      expect(parser.parseWhen('uminom ng gamot', now: now), isNull);
    });
  });
}
