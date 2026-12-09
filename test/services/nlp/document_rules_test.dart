import 'package:alalay/models/detected_date.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/scanned_document.dart';
import 'package:alalay/services/nlp/document_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  const rules = DocumentRules();
  final now = DateTime(2026, 11, 23, 10);

  final bill = docOf([
    'MERALCO',
    'Account No. 1234567890',
    'Billing Period: Oct 15, 2026 - Nov 14, 2026',
    'Total Amount Due',
    'P 1,250.00',
    'Due Date: Nov 30, 2026',
  ]);

  final medicineBox = docOf([
    'LOSARTAN POTASSIUM',
    '50 mg Film-Coated Tablet',
    'Take 1 tablet once daily or as prescribed',
    'EXP 11/2027',
  ]);

  final checkupSlip = docOf([
    'Barangay Health Center',
    'Balik: Disyembre 5, 2026 10:00 AM',
  ]);

  group('dates', () {
    test('labels come from the words on the line', () {
      final found = rules.detectDates(bill, now: now);
      final due = found.singleWhere((d) => d.label == DateLabel.dueDate);
      expect(due.date, DateTime(2026, 11, 30));
      expect(due.offersReminder(now), isTrue);
      expect(due.reminderType, ReminderType.bill);
    });

    test('past billing-period dates are found but not offered', () {
      final found = rules.detectDates(bill, now: now);
      final offered = found.where((d) => d.offersReminder(now)).toList();
      expect(offered.map((d) => d.date), [DateTime(2026, 11, 30)]);
    });

    test('check-up with a written time; expiry never offered', () {
      final checkup = rules.detectDates(checkupSlip, now: now).single;
      expect(checkup.label, DateLabel.checkup);
      expect(checkup.date, DateTime(2026, 12, 5, 10));
      expect(checkup.hasTime, isTrue);
      expect(checkup.reminderType, ReminderType.appointment);

      final expiry = rules.detectDates(medicineBox, now: now).single;
      expect(expiry.label, DateLabel.expiry);
      expect(expiry.offersReminder(now), isTrue);
    });
  });

  group('amounts', () {
    test('the amount due comes first, read from its own line', () {
      final amounts = rules.amounts(bill);
      expect(amounts.first.amount, 1250.00);
      expect(amounts.first.isAmountDue, isTrue);
      expect(amounts.first.line, 'P 1,250.00');
    });

    test('dates and account numbers are not amounts', () {
      final amounts = rules.amounts(bill);
      expect(amounts.map((a) => a.amount), isNot(contains(30)));
      expect(amounts.map((a) => a.amount), isNot(contains(1234567890)));
    });
  });

  test('medicine labels are recognized', () {
    expect(rules.isMedicineLabel(medicineBox), isTrue);
    expect(rules.isMedicineLabel(bill), isFalse);
  });

  group('offline answers quote the document', () {
    test('"Magkano?" quotes the amount line', () {
      final a = rules.answerOffline('Magkano ang babayaran?', bill, now: now)!;
      expect(a.kind, DocumentQuestion.amount);
      expect(a.quotedLine, 'P 1,250.00');
    });

    test('"Kailan?" quotes the due date line', () {
      final a = rules.answerOffline('Kailan ang huling araw?', bill, now: now)!;
      expect(a.quotedLine, 'Due Date: Nov 30, 2026');
    });

    test('expiry and check-up questions', () {
      expect(
        rules
            .answerOffline('Kailan mag-e-expire?', medicineBox, now: now)!
            .quotedLine,
        'EXP 11/2027',
      );
      expect(
        rules
            .answerOffline('Kailan ang balik ko?', checkupSlip, now: now)!
            .quotedLine,
        'Balik: Disyembre 5, 2026 10:00 AM',
      );
    });

    test('no rule matches -> null (never guess)', () {
      expect(
        rules.answerOffline('Sino ang nagpadala?', bill, now: now),
        isNull,
      );
      expect(rules.answerOffline('Magkano?', checkupSlip, now: now), isNull);
    });
  });

  test('"I-save ito" summary keeps the amount due and the due date', () {
    final s = rules.summarize(bill, now: now);
    expect(s.title, 'MERALCO');
    expect(s.content, 'P 1,250.00; Due Date: Nov 30, 2026');
    expect(s.date, DateTime(2026, 11, 30));
  });

  test('summary falls back to the first lines', () {
    final s = rules.summarize(
      docOf(['Paalala mula sa Barangay', 'Bakuna sa Sabado', 'Magdala ng ID']),
      now: now,
    );
    expect(s.title, 'Paalala mula sa Barangay');
    expect(s.content, 'Bakuna sa Sabado; Magdala ng ID');
  });

  group('an AI quote must come from the document', () {
    test('an exact line', () {
      expect(rules.quotesDocument('Due Date: Nov 30, 2026', bill), isTrue);
    });

    test('a line with OCR noise', () {
      expect(rules.quotesDocument('Due Date: Nov 30 2026', bill), isTrue);
    });

    test('a quote across two neighbouring lines', () {
      expect(rules.quotesDocument('Total Amount Due P 1,250.00', bill), isTrue);
    });

    test('an invented quote', () {
      expect(rules.quotesDocument('Libre na po ngayong buwan', bill), isFalse);
    });

    test('a one-letter OCR line does not vouch for any quote', () {
      final doc = docOf(['MERALCO', 'P', 'Salamat po']);
      expect(rules.quotesDocument('Libre na po ang bayad', doc), isFalse);
    });

    test('an empty quote', () {
      expect(rules.quotesDocument('', bill), isFalse);
    });
  });

  group('classifyType and normalize', () {
    test('classifies bill, receipt, medicineLabel, notice, and unknown', () {
      expect(rules.classifyType(bill), DocumentType.bill);
      expect(
        rules.classifyType(docOf(['Official Receipt', 'Total P250.00'])),
        DocumentType.receipt,
      );
      expect(
        rules.classifyType(docOf(['Losartan 50mg Tablet', 'Take 1 daily'])),
        DocumentType.medicineLabel,
      );
      expect(
        rules.classifyType(docOf(['Barangay Malagasang', 'Paunawa sa lahat'])),
        DocumentType.notice,
      );
      expect(
        rules.classifyType(docOf(['Random note', 'hello world'])),
        DocumentType.unknown,
      );
    });

    test('normalize populates extractedDates and candidateAmounts', () {
      final ref = DateTime(2026, 12, 9);
      final normalized = rules.normalize(
        docOf([
          'MERALCO',
          'Total Amount Due P 1,250.00',
          'Due Date: Dec 20, 2026',
        ]),
        now: ref,
      );

      expect(normalized.detectedType, DocumentType.bill);
      expect(normalized.candidateAmounts.length, 1);
      expect(normalized.candidateAmounts.first.amount, 1250.0);
      expect(normalized.extractedDates.length, 1);
      expect(normalized.extractedDates.first.isFuture(ref), isTrue);
    });

    test('extracts Philippine phone numbers and ignores account numbers', () {
      final doc = docOf([
        'Account No: 1234567890',
        'Customer Service: +63 917 123 4567',
        'Hotline: (02) 8123-4567',
      ]);
      final phones = rules.phoneNumbers(doc);
      expect(phones.length, 2);
      expect(phones[0].normalized, '09171234567');
      expect(phones[0].label, 'Customer Service');
      expect(phones[1].normalized, '0281234567');
    });

    test('extracts Philippine addresses and locations with labels', () {
      final doc = docOf([
        'Venue: Barangay Malagasang 1-G, Imus, Cavite',
        '123 Rizal St., Makati City',
        'Total: P500.00',
      ]);
      final locs = rules.locations(doc);
      expect(locs.length, 2);
      expect(locs[0].label, 'Venue');
      expect(locs[0].text, 'Barangay Malagasang 1-G, Imus, Cavite');
      expect(locs[1].text, '123 Rizal St., Makati City');
    });

    test('classifies form documents', () {
      expect(
        rules.classifyType(
          docOf(['Senior Citizen Application Form', 'Applicant Name:']),
        ),
        DocumentType.form,
      );
    });
  });
}
