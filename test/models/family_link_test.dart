import 'package:alalay/models/family_link.dart';
import 'package:alalay/models/family_message.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 10);

  Matcher invalidField(String field) => throwsA(
    isA<ValidationException>().having((e) => e.field, 'field', field),
  );

  group('FamilyLink.validate', () {
    test('an empty link is valid', () {
      expect(const FamilyLink().validate, returnsNormally);
    });

    test('rejects a malformed family phone', () {
      expect(
        const FamilyLink(familyPhone: '12ab').validate,
        invalidField('family_phone'),
      );
    });

    test('urgent alerts need a family number', () {
      expect(
        const FamilyLink(urgentAlertEnabled: true).validate,
        invalidField('urgent_alert'),
      );
      expect(
        const FamilyLink(
          urgentAlertEnabled: true,
          familyPhone: '0917 123 4567',
        ).validate,
        returnsNormally,
      );
    });

    test('a blank phone counts as no phone', () {
      const link = FamilyLink(familyPhone: '   ');
      expect(link.hasPhone, isFalse);
      expect(link.validate, returnsNormally);
    });
  });

  group('FamilyLink state and maps', () {
    test('isPaired needs a pairing id and both consents', () {
      expect(const FamilyLink().isPaired, isFalse);
      expect(
        FamilyLink(pairingId: 'p', seniorConsentDate: now).isPaired,
        isFalse,
      );
      expect(
        FamilyLink(
          pairingId: 'p',
          seniorConsentDate: now,
          familyConsentDate: now,
        ).isPaired,
        isTrue,
      );
    });

    test('round-trips shared items and flags', () {
      final link = FamilyLink(
        memberName: 'Ate Liza',
        pairingId: 'p1',
        familyPhone: '09171234567',
        seniorConsentDate: now,
        familyConsentDate: now,
        sharedItems: {FamilyShareItem.medicine, FamilyShareItem.homeChecks},
        urgentAlertEnabled: true,
        familyMayAddMedicine: true,
      );
      final copy = FamilyLink.fromMap(link.toMap());
      expect(copy.toMap(), link.toMap());
      expect(copy.sharedItems, link.sharedItems);
    });

    test('fromMap drops unknown share items', () {
      final link = FamilyLink.fromMap({
        'shared_items': 'medicine|location|appointments|',
        'urgent_alert': 0,
        'family_may_add_medicine': 0,
      });
      expect(link.sharedItems, {
        FamilyShareItem.medicine,
        FamilyShareItem.appointments,
      });
    });

    test('FamilyShareItem.tryParse returns null for unknown values', () {
      expect(
        FamilyShareItem.tryParse('home_checks'),
        FamilyShareItem.homeChecks,
      );
      expect(FamilyShareItem.tryParse('practice_results'), isNull);
    });
  });

  group('FamilyMessage', () {
    test('expires only after 30 days', () {
      final msg = FamilyMessage(
        type: FamilyMessageType.dailySummary,
        sentAt: now,
      );
      expect(msg.isExpired(now.add(const Duration(days: 30))), isFalse);
      expect(
        msg.isExpired(now.add(const Duration(days: 30, minutes: 1))),
        isTrue,
      );
    });

    test('markSeen keeps the content and sets seenAt', () {
      final msg = FamilyMessage(
        id: 3,
        type: FamilyMessageType.familyReply,
        sentAt: now,
        body: 'Kumusta po',
      );
      expect(msg.isSeen, isFalse);
      final seen = msg.markSeen(now);
      expect(seen.isSeen, isTrue);
      expect(seen.id, 3);
      expect(seen.body, 'Kumusta po');
    });

    test('round-trips, and an unknown type is rejected', () {
      final msg = FamilyMessage(
        id: 1,
        type: FamilyMessageType.urgentAlert,
        sentAt: now,
        seenAt: now,
        body: '  ',
      );
      final map = msg.toMap();
      expect(map['body'], isNull);
      expect(FamilyMessage.fromMap(map).type, FamilyMessageType.urgentAlert);
      expect(
        () => FamilyMessage.fromMap({...map, 'type': 'nope'}),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}
