import 'package:alalay/models/detected_date.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 10); // Monday

  Memory salamin(DateTime at) => Memory(
    category: MemoryCategory.itemLocation,
    item: 'salamin',
    place: 'ibabaw ng ref',
    createdAt: at,
    source: MemorySource.lai,
  );

  int sentences(String text) => RegExp(r'[.?!](\s|$)').allMatches(text).length;

  test('Sanayin miss feedback stays within 3 sentences for a long note (CC-02)', () {
    final reply = ReplyTemplates.practiceWrong(
      'Sabi ng doktor, bumalik sa Disyembre. Magdala ng resulta. Mag-ayuno.',
    );
    expect(
      reply,
      'Ayos lang po. Ang itinala ninyo: Sabi ng doktor, bumalik sa Disyembre.',
    );
    expect(sentences(reply), lessThanOrEqualTo(3));
    expect(
      ReplyTemplates.practiceWrong('mesa'),
      'Ayos lang po. Ang itinala ninyo: mesa',
    );
  });

  test('save by default: Lai says what it saved (concept wording)', () {
    expect(
      ReplyTemplates.savedMemory(salamin(now)),
      'Naitala ko po: salamin, nasa ibabaw ng ref.',
    );
  });

  test('ask-first wording when auto-save is off', () {
    expect(
      ReplyTemplates.confirmSave(salamin(now)),
      'Itatala ko po: salamin, nasa ibabaw ng ref. Tama po ba?',
    );
  });

  test('"sa ..." places become "nasa ..."', () {
    final m = Memory(
      category: MemoryCategory.itemLocation,
      item: 'susi',
      place: 'sa loob ng bag',
      createdAt: now,
      source: MemorySource.lai,
    );
    expect(ReplyTemplates.describe(m), 'susi, nasa loob ng bag');
  });

  test('recall today gives the time', () {
    final reply = ReplyTemplates.recall(
      salamin(DateTime(2026, 11, 23, 8, 15)),
      now,
    );
    expect(reply, startsWith('Kaninang 8:15 ng umaga po'));
    expect(reply, contains('nasa ibabaw ng ref'));
    expect(sentences(reply), lessThanOrEqualTo(3));
  });

  test('recall older than 3 days adds the age note', () {
    final reply = ReplyTemplates.recall(
      salamin(DateTime(2026, 11, 18, 19)),
      now,
    );
    expect(
      reply,
      contains('Medyo matagal na po ito, noong Miyerkules, Nobyembre 18.'),
    );
    expect(sentences(reply), lessThanOrEqualTo(3));
  });

  test('clock phrases', () {
    expect(
      ReplyTemplates.clockPhrase(DateTime(2026, 1, 1, 0, 5)),
      '12:05 ng umaga',
    );
    expect(
      ReplyTemplates.clockPhrase(DateTime(2026, 1, 1, 12, 0)),
      '12:00 ng tanghali',
    );
    expect(
      ReplyTemplates.clockPhrase(DateTime(2026, 1, 1, 15, 0)),
      '3:00 ng hapon',
    );
    expect(
      ReplyTemplates.clockPhrase(DateTime(2026, 1, 1, 19, 30)),
      '7:30 ng gabi',
    );
  });

  test('medicine repeat-back says the duration, never a dose', () {
    expect(
      ReplyTemplates.confirmMedicine('Gamot sa umaga', ['8:00 ng umaga'], 7),
      'Itatala ko po: Gamot sa umaga, tuwing 8:00 ng umaga, sa loob ng 7 '
      'araw. Tama po ba?',
    );
    expect(
      ReplyTemplates.confirmMedicine('Gamot sa presyon', [
        '8:00 ng umaga',
        '8:00 ng gabi',
      ], null),
      contains('araw-araw na walang katapusan'),
    );
  });

  test('date offer names the label and the day', () {
    final offer = DetectedDate(
      date: DateTime(2026, 11, 30),
      label: DateLabel.dueDate,
      sourceLine: 'Due Date: Nov 30, 2026',
    );
    expect(
      ReplyTemplates.dateOffer(offer),
      'May petsa po rito: huling araw ng bayad, Lunes, Nobyembre 30. '
      'Gusto po ba ninyong paalalahanan ko kayo?',
    );
  });

  test('every fixed reply is at most three sentences and uses "po"', () {
    final m = salamin(now);
    final offer = DetectedDate(
      date: DateTime(2026, 11, 30),
      label: DateLabel.checkup,
      sourceLine: 'Balik: Nov 30',
    );
    for (final reply in [
      ReplyTemplates.saved,
      ReplyTemplates.cancelled,
      ReplyTemplates.notFound,
      ReplyTemplates.needInternet,
      ReplyTemplates.pakiulit,
      ReplyTemplates.deleted,
      ReplyTemplates.undone,
      ReplyTemplates.edited,
      ReplyTemplates.unchanged,
      ReplyTemplates.stopped,
      ReplyTemplates.medicalRefusal,
      ReplyTemplates.urgent,
      ReplyTemplates.readLabel('Losartan, inumin pagkatapos kumain'),
      ReplyTemplates.labelReferral,
      ReplyTemplates.setupWelcome,
      ReplyTemplates.setupConsent,
      ReplyTemplates.setupConsentRequired,
      ReplyTemplates.setupPhone,
      ReplyTemplates.setupLock,
      ReplyTemplates.largestTextConfirm,
      ReplyTemplates.pinSaved,
      ReplyTemplates.pinMismatch,
      ReplyTemplates.pinInvalid,
      ReplyTemplates.fingerprintMissing,
      ReplyTemplates.setupReading,
      ReplyTemplates.setupReadingChosen,
      ReplyTemplates.setupListening,
      ReplyTemplates.listeningSample,
      ReplyTemplates.setupVoiceCheck,
      ReplyTemplates.speechTestPrompt,
      ReplyTemplates.speechPackMissing,
      ReplyTemplates.speechNotHeard,
      ReplyTemplates.setupMedicines,
      ReplyTemplates.medicineDoseRejected,
      ReplyTemplates.medicineNeedsTime,
      ReplyTemplates.medicineBadDays,
      ReplyTemplates.noMedicines,
      ReplyTemplates.confirmMedicine('Gamot', ['8:00 ng umaga'], 7),
      ReplyTemplates.setupPractice,
      ReplyTemplates.setupFamily,
      ReplyTemplates.invalidPhone,
      ReplyTemplates.setupPermissions,
      ReplyTemplates.permissionCamera,
      ReplyTemplates.permissionMicrophone,
      ReplyTemplates.permissionNotifications,
      ReplyTemplates.permissionExactAlarms,
      ReplyTemplates.permissionFullScreen,
      ReplyTemplates.permissionBattery,
      ReplyTemplates.permissionDenied,
      ReplyTemplates.setupDone,
      ReplyTemplates.savedMemory(m),
      ReplyTemplates.confirmSave(m),
      ReplyTemplates.confirmDelete(m),
      ReplyTemplates.confirmEdit(m),
      ReplyTemplates.basahinIntro,
      ReplyTemplates.hintTooDark,
      ReplyTemplates.hintTooFar,
      ReplyTemplates.hintNoText,
      ReplyTemplates.hintReady,
      ReplyTemplates.cameraUnavailable,
      ReplyTemplates.reading,
      ReplyTemplates.noTextFound,
      ReplyTemplates.ocrFailed,
      ReplyTemplates.doneReading,
      ReplyTemplates.askPrompt,
      ReplyTemplates.askNotFoundOffline,
      ReplyTemplates.documentAnswer('Amount Due: ₱1,250.00'),
      ReplyTemplates.dateOffer(offer),
      ReplyTemplates.reminderSet(DateTime(2026, 11, 30, 8)),
      ReplyTemplates.reminderPast,
      ReplyTemplates.libraryEmpty,
      ReplyTemplates.locked,
      ReplyTemplates.unlockFailed,
      ReplyTemplates.eraseConfirm1,
      ReplyTemplates.eraseConfirm2,
      ReplyTemplates.erased,
    ]) {
      expect(sentences(reply), lessThanOrEqualTo(3), reason: reply);
      expect(reply.toLowerCase(), contains('po'), reason: reply);
    }
  });
}
