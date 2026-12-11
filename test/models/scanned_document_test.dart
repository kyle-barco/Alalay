import 'package:alalay/models/detected_date.dart';
import 'package:alalay/models/scanned_document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScannedDocument normalization', () {
    test(
      'preserves rawText, detectedType, extractedDates, and candidateAmounts',
      () {
        final now = DateTime(2026, 12, 9);
        final futureDate = DetectedDate(
          date: DateTime(2026, 12, 20),
          label: DateLabel.dueDate,
          sourceLine: 'Due Date: Dec 20, 2026',
        );
        final doc = ScannedDocument(
          lines: const [
            TextLine(
              text: 'MERALCO BILL',
              top: 10,
              left: 20,
              width: 100,
              height: 20,
              words: [
                TextWord(
                  text: 'MERALCO',
                  left: 20,
                  top: 10,
                  width: 60,
                  height: 20,
                ),
              ],
            ),
            TextLine(text: 'Due Date: Dec 20, 2026', top: 40, left: 20),
          ],
          capturedAt: now,
          rawText: 'RAW TEXT',
          detectedType: DocumentType.bill,
          extractedDates: [futureDate],
          candidateAmounts: const [
            CandidateAmount(
              amount: 1250.5,
              line: 'Amount Due: P1,250.50',
              isAmountDue: true,
            ),
          ],
          candidatePhoneNumbers: const [
            CandidatePhoneNumber(
              raw: '0917-123-4567',
              normalized: '09171234567',
              sourceLine: 'Contact: 0917-123-4567',
              label: 'Contact',
            ),
          ],
          candidateLocations: const [
            CandidateLocation(
              text: 'Brgy. Malagasang 1-G, Imus, Cavite',
              sourceLine: 'Address: Brgy. Malagasang 1-G, Imus, Cavite',
              label: 'Address',
            ),
          ],
        );

        expect(doc.rawText, 'RAW TEXT');
        expect(doc.detectedType, DocumentType.bill);
        expect(doc.extractedDates, [futureDate]);
        expect(doc.extractedDates.single.isFuture(now), isTrue);
        expect(doc.candidateAmounts.single.amount, 1250.5);
        expect(doc.candidatePhoneNumbers.single.normalized, '09171234567');
        expect(doc.candidateLocations.single.label, 'Address');
        expect(doc.lines.first.words.single.text, 'MERALCO');
      },
    );

    test('groups multi-column blocks before sorting top-to-bottom', () {
      final doc = ScannedDocument(
        lines: const [
          TextLine(text: 'Left 1', top: 10, left: 10, blockIndex: 0),
          TextLine(text: 'Right 1', top: 12, left: 200, blockIndex: 1),
          TextLine(text: 'Left 2', top: 30, left: 10, blockIndex: 0),
          TextLine(text: 'Right 2', top: 32, left: 200, blockIndex: 1),
        ],
        capturedAt: DateTime(2026, 12, 9),
      );

      expect(doc.lines.map((l) => l.text).toList(), [
        'Left 1',
        'Left 2',
        'Right 1',
        'Right 2',
      ]);
    });
  });

  group('DetectedDate.isFuture', () {
    test('distinguishes past, today, and future dates', () {
      final now = DateTime(2026, 12, 9, 10, 0);
      final past = DetectedDate(
        date: DateTime(2026, 12, 8),
        label: DateLabel.dueDate,
        sourceLine: 'Dec 8',
      );
      final future = DetectedDate(
        date: DateTime(2026, 12, 10),
        label: DateLabel.expiry,
        sourceLine: 'Exp Dec 10',
      );

      expect(past.isFuture(now), isFalse);
      expect(future.isFuture(now), isTrue);
      expect(future.offersReminder(now), isTrue);
    });
  });
}
