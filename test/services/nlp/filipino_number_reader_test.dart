import 'package:alalay/services/nlp/filipino_number_reader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const reader = FilipinoNumberReader();
  NumberReading? read(String words) => reader.readAt(words.split(' '), 0);

  void reads(String words, List<String> clips) {
    final r = read(words);
    expect(r?.clips, clips, reason: words);
    expect(r?.words, words.split(' ').length, reason: words);
  }

  test('times: on the hour, half past, and any other minute', () {
    reads('8:00 ng umaga', ['time_08_umaga']);
    reads('8:15 ng umaga', ['hour_08', 'num_15', 'day_part_umaga']);
    reads('3:30 ng hapon', ['hour_03', 'num_half', 'day_part_hapon']);
    reads('12:05 ng tanghali', ['hour_12', 'num_05', 'day_part_tanghali']);
  });

  test('AM and PM become the Filipino part of the day', () {
    reads('12:00 am', ['time_12_umaga']);
    reads('11:59 am', ['hour_11', 'num_59', 'day_part_umaga']);
    reads('12:00 pm', ['time_12_tanghali']);
    reads('5:00 pm', ['time_05_hapon']);
    reads('6:00 pm', ['time_06_gabi']);
  });

  test('dates: with or without the weekday and year, long or short month', () {
    reads('nobyembre 30', ['month_11', 'num_30']);
    reads('nob 30', ['month_11', 'num_30']);
    reads('lunes nobyembre 30 2026', [
      'weekday_1',
      'month_11',
      'num_30',
      'year_2026',
    ]);
  });

  test('stops at the end of the time or date', () {
    expect(read('8:00 ng umaga at 8:00 ng gabi')?.words, 3);
    expect(read('linggo mayo 3 8:00 ng umaga')?.words, 3);
  });

  test('anything that is not a full time or date is left alone', () {
    for (final words in [
      '10',
      '500 mg',
      '8:00',
      '8:00 ng',
      '8:00 ng isda',
      '13:00 ng hapon',
      '0:30 ng umaga',
      '8:75 ng umaga',
      'lunes',
      'nobyembre',
      'nobyembre 0',
      'nobyembre 32',
      'nobyembre ₱30',
      '30 nobyembre',
    ]) {
      expect(read(words), isNull, reason: words);
    }
  });
}
