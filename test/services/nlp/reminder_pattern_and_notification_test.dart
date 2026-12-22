import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/reminder_response.dart';
import 'package:alalay/services/nlp/practice_question_builder.dart';
import 'package:alalay/services/nlp/reminder_pattern_detector.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Dynamic Paalala notification content', () {
    test('generates contextual messages for medicine, appointment, call, place, and general', () {
      expect(
        ReplyTemplates.alertQuestion(ReminderType.medicine, 'gamot'),
        'Oras na po para uminom ng gamot. Nainom na po ba ninyo?',
      );
      expect(
        ReplyTemplates.alertQuestion(ReminderType.medicine, 'Losartan'),
        'Oras na po para uminom ng Losartan. Nainom na po ba ninyo ito?',
      );
      expect(
        ReplyTemplates.alertQuestion(ReminderType.appointment, 'checkup'),
        'Oras na po para sa inyong checkup. Nakapunta na po ba kayo?',
      );
      expect(
        ReplyTemplates.alertQuestion(ReminderType.custom, 'tawagan si Ana'),
        'Oras na po para tawagan si Ana. Natawagan na po ba ninyo siya?',
      );
      expect(
        ReplyTemplates.alertQuestion(
          ReminderType.custom,
          'pumunta sa palengke',
        ),
        'Oras na po para pumunta sa palengke. Natuloy po ba kayo?',
      );
      expect(
        ReplyTemplates.alertQuestion(
          ReminderType.custom,
          'magbayad ng kuryente',
        ),
        'Paalala po: Oras na para magbayad ng kuryente. Nagawa na po ba ninyo?',
      );
    });
  });

  group('PracticeQuestionBuilder.buildFromReminder', () {
    const builder = PracticeQuestionBuilder();
    final now = DateTime(2026, 12, 10, 14, 0);

    test(
      'asks about recorded time only when medicine reminder was answered yes',
      () {
        final answered = Reminder(
          id: 1,
          type: ReminderType.medicine,
          title: 'gamot',
          dueAt: DateTime(2026, 12, 9, 15, 0),
        );
        final response = ReminderResponse(
          reminderId: 1,
          answer: ReminderAnswer.oo,
          answeredAt: DateTime(2026, 12, 9, 15, 10),
        );
        final q = builder.buildFromReminder(answered, now, response: response);
        expect(q, isNotNull);
        expect(q!.question, contains('minarkahang nainom'));
      },
    );

    test('asks recall confirmation when reminder was not answered', () {
      final unconfirmed = Reminder(
        type: ReminderType.custom,
        title: 'pumunta sa palengke',
        dueAt: DateTime(2026, 12, 9, 9, 0),
      );
      final q = builder.buildFromReminder(unconfirmed, now);
      expect(q, isNotNull);
      expect(q!.question, contains('Natuloy po ba kayo?'));
    });
  });

  group('ReminderPatternDetector', () {
    const detector = ReminderPatternDetector(threshold: 3);

    test('detects recurring pattern across distinct days and ignores same-day duplicates', () {
      final history = [
        Reminder(
          type: ReminderType.medicine,
          title: 'gamot',
          dueAt: DateTime(2026, 12, 7, 15, 0),
        ),
        Reminder(
          type: ReminderType.medicine,
          title: 'gamot',
          dueAt: DateTime(2026, 12, 7, 15, 5),
        ),
        Reminder(
          type: ReminderType.medicine,
          title: 'gamot',
          dueAt: DateTime(2026, 12, 8, 15, 0),
        ),
        Reminder(
          type: ReminderType.medicine,
          title: 'gamot',
          dueAt: DateTime(2026, 12, 9, 15, 0),
        ),
      ];
      final patterns = detector.detect(
        history,
        now: DateTime(2026, 12, 10, 10, 0),
      );
      expect(patterns.length, 1);
      expect(patterns.first.occurrences, 3);
      expect(
        patterns.first.question,
        contains('Nakalimutan po ba ninyo itong i-set?'),
      );

      // Suppressed when a matching reminder already exists today.
      final withToday = detector.detect(
        history,
        now: DateTime(2026, 12, 10, 10, 0),
        existingToday: [
          Reminder(
            type: ReminderType.medicine,
            title: 'gamot',
            dueAt: DateTime(2026, 12, 10, 15, 0),
          ),
        ],
      );
      expect(withToday, isEmpty);

      // Dismissed occurrenceKey is not returned again today, but tomorrow still triggers.
      final afterDismiss = detector.detect(
        history,
        now: DateTime(2026, 12, 10, 10, 0),
        dismissedKeys: {patterns.first.occurrenceKey},
      );
      expect(afterDismiss, isEmpty);

      final nextDay = detector.detect(
        history,
        now: DateTime(2026, 12, 11, 10, 0),
        dismissedKeys: {patterns.first.occurrenceKey},
      );
      expect(nextDay.length, 1);
    });

    test('weekly pattern only triggers on the established weekday', () {
      final history = [
        Reminder(
          type: ReminderType.custom,
          title: 'pumunta sa palengke',
          dueAt: DateTime(2026, 11, 28, 9, 0),
        ),
        Reminder(
          type: ReminderType.custom,
          title: 'pumunta sa palengke',
          dueAt: DateTime(2026, 12, 5, 9, 0),
        ),
        Reminder(
          type: ReminderType.custom,
          title: 'pumunta sa palengke',
          dueAt: DateTime(2026, 12, 12, 9, 0),
        ),
      ];
      expect(
        detector.detect(history, now: DateTime(2026, 12, 10, 8, 0)),
        isEmpty,
      );
      final sat = detector.detect(history, now: DateTime(2026, 12, 19, 8, 0));
      expect(sat.length, 1);
      expect(sat.first.question, contains('Sabado'));
    });
  });
}
