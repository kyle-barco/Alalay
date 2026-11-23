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
    source: MemorySource.chat,
  );

  int sentences(String text) =>
      RegExp(r'[.?!](\s|$)').allMatches(text).length;

  test('confirm-before-save repeat-back matches the concept wording', () {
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
      source: MemorySource.chat,
    );
    expect(ReplyTemplates.describe(m), 'susi, nasa loob ng bag');
  });

  test('recall today gives the time', () {
    final reply = ReplyTemplates.recall(salamin(DateTime(2026, 11, 23, 8, 15)), now);
    expect(reply, startsWith('Kaninang 8:15 ng umaga po'));
    expect(reply, contains('nasa ibabaw ng ref'));
    expect(sentences(reply), lessThanOrEqualTo(3));
  });

  test('recall older than 3 days adds the age note', () {
    final reply = ReplyTemplates.recall(salamin(DateTime(2026, 11, 18, 19)), now);
    expect(reply, contains('Medyo matagal na po ito, noong Miyerkules, Nobyembre 18.'));
    expect(sentences(reply), lessThanOrEqualTo(3));
  });

  test('clock phrases', () {
    expect(ReplyTemplates.clockPhrase(DateTime(2026, 1, 1, 0, 5)), '12:05 ng umaga');
    expect(ReplyTemplates.clockPhrase(DateTime(2026, 1, 1, 12, 0)), '12:00 ng tanghali');
    expect(ReplyTemplates.clockPhrase(DateTime(2026, 1, 1, 15, 0)), '3:00 ng hapon');
    expect(ReplyTemplates.clockPhrase(DateTime(2026, 1, 1, 19, 30)), '7:30 ng gabi');
  });

  test('every fixed reply is at most three sentences and uses "po"', () {
    for (final reply in [
      ReplyTemplates.saved,
      ReplyTemplates.notFound,
      ReplyTemplates.needInternet,
      ReplyTemplates.pakiulit,
      ReplyTemplates.medicalRefusal,
      ReplyTemplates.urgent,
      ReplyTemplates.readLabel('Losartan, inumin pagkatapos kumain'),
      ReplyTemplates.setupWelcome,
      ReplyTemplates.setupConsent,
      ReplyTemplates.setupConsentRequired,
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
      ReplyTemplates.medicineNeedsNameAndTime,
      ReplyTemplates.confirmMedicine('Losartan', ['8:00 ng umaga', '8:00 ng gabi']),
      ReplyTemplates.setupPracticeFamily,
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
    ]) {
      expect(sentences(reply), lessThanOrEqualTo(3), reason: reply);
      expect(reply.toLowerCase(), contains('po'), reason: reply);
    }
  });
}
