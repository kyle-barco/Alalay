import 'package:alalay/config/app_config.dart';
import 'package:alalay/models/lai_message.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:alalay/repositories/chat_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late ChatRepository chat;
  final at = DateTime(2026, 11, 23, 10);

  late int session;

  setUp(() async {
    database = await openTestDatabase();
    chat = ChatRepository(database);
    session = (await chat.startSession(at)).id!;
  });

  /// Everything kept in the test's session, oldest first.
  Future<List<LaiMessage>> stored() => chat.messages(session, limit: 1000);

  tearDown(() => database.close());

  LaiMessage msg(String text, {DateTime? when, int? sessionId}) => LaiMessage(
    kind: LaiMessageKind.user,
    text: text,
    at: when ?? at,
    sessionId: sessionId ?? session,
  );

  test('LaiMessage round-trips through the database', () async {
    final saved = await chat.insert(
      LaiMessage(
        kind: LaiMessageKind.saved,
        text: 'Naitala ko na po.',
        at: at,
        savedCategory: MemoryCategory.itemLocation,
        fallback: true,
        failed: true,
        sessionId: session,
      ),
    );
    final back = (await stored()).single;
    expect(back.sessionId, session);
    expect(back.id, saved.id);
    expect(back.kind, LaiMessageKind.saved);
    expect(back.at, at);
    expect(back.savedCategory, MemoryCategory.itemLocation);
    expect(back.fallback, isTrue);
    expect(back.failed, isTrue);
  });

  test('a dose or an empty message is never written', () async {
    expect(
      () => chat.insert(msg('uminom ng 500 mg')),
      throwsA(isA<ValidationException>()),
    );
    expect(() => chat.insert(msg('  ')), throwsA(isA<ValidationException>()));
    expect(
      LaiMessage.safe(
        kind: LaiMessageKind.user,
        text: '2 tableta po',
        at: at,
      ).text,
      '… po',
    );
  });

  test('a session keeps only its newest messages, oldest first', () async {
    for (var i = 0; i < AppConfig.chatHistoryLimit + 5; i++) {
      await chat.insert(msg('m$i'));
    }
    final all = await stored();
    expect(all, hasLength(AppConfig.chatHistoryLimit));
    expect(all.first.text, 'm5');
    expect(all.last.text, 'm${AppConfig.chatHistoryLimit + 4}');
  });

  test('update changes the retry flag', () async {
    final m = await chat.insert(msg('x').copyWith(failed: true));
    await chat.update(m.copyWith(failed: false));
    expect((await stored()).single.failed, isFalse);
  });

  test('a message moves the session on and the first user message titles '
      'it, with any dose blanked', () async {
    final later = at.add(const Duration(minutes: 5));
    await chat.insert(
      LaiMessage(
        kind: LaiMessageKind.reply,
        text: 'Magandang araw po.',
        at: at,
        sessionId: session,
      ),
    );
    await chat.insert(
      LaiMessage.safe(
        kind: LaiMessageKind.user,
        text: 'Uminom ako ng 2 tableta kanina',
        at: later,
      ).copyWith(sessionId: session),
    );
    await chat.insert(msg('Salamat', when: later));
    final s = (await chat.sessions()).single;
    expect(s.title, 'Uminom ako ng … kanina');
    expect(s.lastAt, later);
    expect(s.messageCount, 3);
  });

  test('sessions list newest first, without empty ones', () async {
    await chat.insert(msg('una'));
    final second = await chat.startSession(at.add(const Duration(hours: 1)));
    await chat.insert(
      msg('pangalawa', when: second.lastAt, sessionId: second.id),
    );
    await chat.startSession(at.add(const Duration(hours: 2)));
    final all = await chat.sessions();
    expect(all.map((s) => s.title), ['pangalawa', 'una']);
  });

  test('only the newest 30 sessions are kept', () async {
    await chat.insert(msg('pinakauna'));
    for (var i = 1; i <= AppConfig.sessionKeep; i++) {
      final s = await chat.startSession(at.add(Duration(hours: i)));
      await chat.insert(msg('usapan $i', when: s.lastAt, sessionId: s.id));
    }
    final all = await chat.sessions();
    expect(all, hasLength(AppConfig.sessionKeep));
    expect(all.last.title, 'usapan 1');
    expect(await chat.messages(session), isEmpty, reason: 'oldest dropped');
  });

  test(
    'a pinned chat is never pruned; an archived one is not resumed',
    () async {
      await chat.insert(msg('pinakauna'));
      await chat.setPinned(session, true);
      for (var i = 1; i <= AppConfig.sessionKeep + 2; i++) {
        final s = await chat.startSession(at.add(Duration(hours: i)));
        await chat.insert(msg('usapan $i', when: s.lastAt, sessionId: s.id));
      }
      final all = await chat.sessions();
      expect(all.where((s) => s.pinned).single.title, 'pinakauna');
      expect(all.where((s) => !s.pinned), hasLength(AppConfig.sessionKeep));

      final newest = (await chat.latest())!;
      await chat.setArchived(newest.id!, true);
      expect((await chat.latest())!.id, isNot(newest.id));
      expect((await chat.session(newest.id!))!.archived, isTrue);
    },
  );

  test('rename keeps one line and blanks a dose', () async {
    await chat.insert(msg('una'));
    final s = (await chat.session(session))!;
    final named = await chat.rename(s, 'Gamot  ko\n500 mg');
    expect(named.title, 'Gamot ko …');
    expect((await chat.session(session))!.title, 'Gamot ko …');
  });

  test('an Abiso notice round-trips with its flag', () async {
    await chat.insert(
      LaiMessage(
        kind: LaiMessageKind.reply,
        text: 'May paalala po kayo.',
        at: at,
        sessionId: session,
        notice: true,
      ),
    );
    expect((await stored()).single.notice, isTrue);
  });

  test('deleteSession removes the session and its messages; Burahin lahat '
      'empties everything', () async {
    await chat.insert(msg('a'));
    await chat.deleteSession(session);
    expect(await stored(), isEmpty);
    expect(await chat.sessions(), isEmpty);

    final s = await chat.startSession(at);
    await chat.insert(msg('b', sessionId: s.id));
    await SettingsRepository(database).eraseAllData();
    expect(await chat.sessions(), isEmpty);
    expect(await chat.latest(), isNull);
  });
}
