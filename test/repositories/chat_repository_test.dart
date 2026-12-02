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

  setUp(() async {
    database = await openTestDatabase();
    chat = ChatRepository(database);
  });

  tearDown(() => database.close());

  LaiMessage msg(String text) =>
      LaiMessage(kind: LaiMessageKind.user, text: text, at: at);

  test('LaiMessage round-trips through the database', () async {
    final saved = await chat.insert(
      LaiMessage(
        kind: LaiMessageKind.saved,
        text: 'Naitala ko na po.',
        at: at,
        savedCategory: MemoryCategory.itemLocation,
        fallback: true,
        failed: true,
      ),
    );
    final back = (await chat.recent()).single;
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

  test('keeps only the newest messages, oldest first', () async {
    for (var i = 0; i < AppConfig.chatHistoryLimit + 5; i++) {
      await chat.insert(msg('m$i'));
    }
    final all = await chat.recent(limit: 1000);
    expect(all, hasLength(AppConfig.chatHistoryLimit));
    expect(all.first.text, 'm5');
    expect(all.last.text, 'm${AppConfig.chatHistoryLimit + 4}');
  });

  test('update changes the retry flag', () async {
    final m = await chat.insert(msg('x').copyWith(failed: true));
    await chat.update(m.copyWith(failed: false));
    expect((await chat.recent()).single.failed, isFalse);
  });

  test('clear and Burahin lahat both empty the chat', () async {
    await chat.insert(msg('a'));
    await chat.clear();
    expect(await chat.recent(), isEmpty);
    await chat.insert(msg('b'));
    await SettingsRepository(database).eraseAllData();
    expect(await chat.recent(), isEmpty);
  });
}
