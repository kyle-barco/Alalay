import 'package:alalay/models/scanned_document.dart';
import 'package:alalay/services/nlp/scam_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const detector = ScamDetector();

  ScannedDocument doc(List<String> lines) => ScannedDocument(
    lines: [
      for (var i = 0; i < lines.length; i++)
        TextLine(text: lines[i], top: i * 10.0, left: 0),
    ],
    capturedAt: DateTime(2026, 12, 3),
  );

  group('ScamDetector', () {
    test('flags PIN and OTP requests', () {
      final result = detector.check(
        doc(['GCash: Ibigay ang inyong OTP para makuha ang refund.']),
      );
      expect(result.isScam, isTrue);
      expect(result.indicators, contains(ScamIndicator.pinOrOtp));
    });

    test('flags unknown links', () {
      final result = detector.check(
        doc(['Click https://bit.ly/fake-bank to verify your account.']),
      );
      expect(result.isScam, isTrue);
      expect(result.indicators, contains(ScamIndicator.unknownLink));
    });

    test('flags prize claims', () {
      final result = detector.check(
        doc(['Congratulations! Nanalo ka ng P50,000 sa raffle!']),
      );
      expect(result.isScam, isTrue);
      expect(result.indicators, contains(ScamIndicator.prizeClaim));
    });

    test('flags multiple indicators together', () {
      final result = detector.check(
        doc([
          'Nanalo ka ng premyo!',
          'Send your OTP at http://claim-prize.xyz/now',
        ]),
      );
      expect(result.isScam, isTrue);
      expect(
        result.indicators,
        containsAll([
          ScamIndicator.pinOrOtp,
          ScamIndicator.unknownLink,
          ScamIndicator.prizeClaim,
        ]),
      );
    });

    test('does not flag normal utility bill', () {
      final result = detector.check(
        doc([
          'MERALCO BILL',
          'Account Number: 1234-5678-90',
          'Total Amount Due: PHP 2,450.00',
          'Due Date: Dec 15, 2026',
        ]),
      );
      expect(result.isScam, isFalse);
      expect(result.indicators, isEmpty);
    });

    test('does not flag normal medicine label', () {
      final result = detector.check(
        doc([
          'Losartan 50mg Tablet',
          'Take 1 tablet once daily',
          'Exp: 12/2027',
        ]),
      );
      expect(result.isScam, isFalse);
    });

    test('does not flag empty document', () {
      final result = detector.check(doc(['   ', '']));
      expect(result.isScam, isFalse);
    });
  });
}
