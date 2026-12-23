import 'package:alalay/models/detected_date.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/services/nlp/voice_planner.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/recording_script.dart';

void main() {
  final script = RecordingScript.load();
  final planner = script.planner();
  final now = DateTime(2026, 11, 23, 10); // Lunes

  Memory medicineLog(DateTime at) => Memory(
    category: MemoryCategory.medicineLog,
    item: 'Gamot sa umaga',
    source: MemorySource.paalala,
    createdAt: at,
  );
  Reminder medicineAt(DateTime at, {String title = 'Gamot sa gabi'}) =>
      Reminder(type: ReminderType.medicine, title: title, dueAt: at);

  group('one recording (FR-1)', () {
    test('a fixed sentence plays its own recording', () {
      expect(planner.plan(ReplyTemplates.setupDone), ['setup_done']);
      expect(planner.plan('  Naitala ko \n na po. '), ['saved']);
    });

    test('a changed word never plays the old recording', () {
      expect(planner.plan('Naitala ko na.'), isNull);
    });

    test('the label "Gamot" and the joining word "gamot" stay apart', () {
      expect(planner.plan('Gamot'), ['chip_gamot']);
      expect(planner.plan('Itatala ko po: gamot'), [
        'part_itatala_ko',
        'name_gamot',
      ]);
    });
  });

  // Text → the exact recordings, in order.
  final joined = <String, List<String>>{
    ReplyTemplates.reminderSet(DateTime(2026, 11, 30, 8, 15)): [
      'part_ipapaalala_sa',
      'weekday_1',
      'month_11',
      'num_30',
      'hour_08',
      'num_15',
      'day_part_umaga',
    ],
    ReplyTemplates.reminderPairSet(
      DateTime(2026, 11, 29, 19),
      DateTime(2026, 11, 30, 8),
    ): [
      'part_ipapaalala_sa',
      'weekday_7',
      'month_11',
      'num_29',
      'time_07_gabi',
      'part_at_sa',
      'weekday_1',
      'month_11',
      'num_30',
      'time_08_umaga',
    ],
    ReplyTemplates.confirmMedicine('Gamot sa altapresyon', [
      '8:00 ng umaga',
      '8:00 ng gabi',
    ], 7): [
      'part_itatala_ko',
      'name_altapresyon',
      'part_tuwing',
      'time_08_umaga',
      'part_at',
      'time_08_gabi',
      'part_days_7',
      'part_tama_po_ba',
    ],
    ReplyTemplates.confirmMedicine('Gamot sa ubo', [
      '12:00 ng tanghali',
    ], null): [
      'part_itatala_ko',
      'name_ubo',
      'part_tuwing',
      'time_12_tanghali',
      'part_walang_katapusan',
      'part_tama_po_ba',
    ],
    ReplyTemplates.savedMemory(medicineLog(now)): [
      'part_naitala_ko',
      'part_nakainom_ng',
      'name_umaga',
    ],
    ReplyTemplates.recall(medicineLog(DateTime(2026, 11, 23, 8, 15)), now): [
      'part_kaninang',
      'hour_08',
      'num_15',
      'day_part_umaga',
      'part_itinala_ninyo',
      'part_nakainom_ng',
      'name_umaga',
    ],
    ReplyTemplates.recall(medicineLog(DateTime(2026, 11, 22, 8)), now): [
      'part_kahapon_ng',
      'time_08_umaga',
      'part_itinala_ninyo',
      'part_nakainom_ng',
      'name_umaga',
    ],
    ReplyTemplates.recall(medicineLog(DateTime(2026, 11, 21, 8)), now): [
      'part_noong',
      'month_11',
      'num_21',
      'part_itinala_ninyo',
      'part_nakainom_ng',
      'name_umaga',
    ],
    ReplyTemplates.remindersToday([
      medicineAt(DateTime(2026, 11, 23, 12), title: 'Gamot sa tanghali'),
      medicineAt(DateTime(2026, 11, 23, 20)),
    ]): [
      'part_may_2',
      'name_tanghali',
      'time_12_tanghali',
      'name_gabi',
      'time_08_gabi',
    ],
    ReplyTemplates.nextReminder(medicineAt(DateTime(2026, 11, 23, 20))): [
      'part_susunod_sa',
      'weekday_1',
      'month_11',
      'num_23',
      'time_08_gabi',
      'name_gabi',
    ],
    ReplyTemplates.patternAccepted(
      'Gamot sa vitamins',
      DateTime(2026, 11, 23, 20),
    ): [
      'part_naidagdag',
      'name_vitamins',
      'part_ngayong',
      'time_08_gabi',
    ],
    ReplyTemplates.askReminderWhatFor(DateTime(2026, 12, 1, 15, 30)): [
      'part_ano_ipaalala_sa',
      'weekday_2',
      'month_12',
      'num_01',
      'hour_03',
      'num_half',
      'day_part_hapon',
    ],
  };

  group('joined recordings (FR-2, FR-5)', () {
    joined.forEach((text, clips) {
      test(text, () => expect(planner.plan(text), clips));
    });

    test('one missing recording means no recordings at all', () {
      joined.forEach((text, clips) {
        for (final id in clips.toSet()) {
          expect(
            script.planner(without: id).plan(text),
            isNull,
            reason: '"$text" without $id',
          );
        }
      });
    });

    test('every minute of the day, in both ways the app writes it', () {
      for (var m = 0; m < 24 * 60; m++) {
        final at = DateTime(2026, 11, 23, m ~/ 60, m % 60);
        final spoken = planner.plan(ReplyTemplates.localTime(at));
        final label = planner.plan(StringsFil.upcomingLabel(at, at));
        expect(spoken?.first, 'part_ngayon_ay', reason: '$at');
        expect(label?.first, 'part_mamayang', reason: '$at');
        expect(label!.skip(1), spoken!.skip(1), reason: '$at');
      }
    });

    test('every day of a leap year, in all three ways the app writes it', () {
      for (var i = 0; i < 366; i++) {
        final d = DateTime(2028, 1, 1 + i, 8);
        final date = [
          'weekday_${d.weekday}',
          'month_${d.month.toString().padLeft(2, '0')}',
          'num_${d.day.toString().padLeft(2, '0')}',
        ];
        expect(planner.plan(ReplyTemplates.localDate(d)), [
          'part_ngayon_ay',
          ...date,
          'year_2028',
        ]);
        expect(
          planner.plan(StringsFil.upcomingLabel(d, DateTime(2027, 12, 1))),
          [...date.skip(1), 'time_08_umaga'],
        );
        for (final (label, id) in const [
          (DateLabel.dueDate, 'part_date_due'),
          (DateLabel.checkup, 'part_date_checkup'),
          (DateLabel.expiry, 'part_date_expiry'),
          (DateLabel.generic, 'part_date_generic'),
        ]) {
          final offer = DetectedDate(date: d, label: label, sourceLine: '');
          expect(planner.plan(ReplyTemplates.dateOffer(offer)), [
            id,
            ...date,
            'part_gusto_paalalahanan',
          ]);
        }
      }
    });
  });

  test('"may" (there is) before a count is not the month of May', () {
    expect(planner.plan('May 2 gamot'), isNull);
    expect(planner.plan('May 2'), isNull);
    expect(planner.plan('Mayo 2'), ['month_05', 'num_02']);
    expect(planner.plan('May 2, 8:00 AM'), [
      'month_05',
      'num_02',
      'time_08_umaga',
    ]);
  });

  test('text the recordings cannot say in full is refused', () {
    for (final text in [
      '',
      ' ... ',
      '10',
      '500 mg',
      'Losartan',
      'Naitala ko po: salamin, nasa ibabaw ng ref.',
      ReplyTemplates.confirmMedicine('Losartan', ['8:00 ng umaga'], 7),
      ReplyTemplates.confirmMedicine('Gamot sa ubo', ['8:00 ng umaga'], 4),
      ReplyTemplates.localDate(DateTime(2031, 1, 1)),
    ]) {
      expect(planner.plan(text), isNull, reason: text);
    }
  });

  test('a long text with many possible splits is answered at once', () {
    final small = VoicePlanner(
      whole: const {},
      parts: const {'a': 'po', 'b': 'po po'},
      numbers: const {},
    );
    // Without remembering dead ends this would try about 2^140 splits.
    expect(small.plan('${'po ' * 200}hindi'), isNull);
    expect(small.plan('po po po'), ['b', 'a']);
  });
}
