import 'package:alalay/models/chat_session.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime(2026, 11, 23, 10);

  test('round-trips through a map', () {
    final s = ChatSession(
      id: 4,
      kind: ChatSessionKind.assistant,
      title: 'Nasaan ang susi?',
      startedAt: at,
      lastAt: at.add(const Duration(minutes: 3)),
    );
    final back = ChatSession.fromMap({...s.toMap(), 'message_count': 7});
    expect(back.id, 4);
    expect(back.kind, ChatSessionKind.assistant);
    expect(back.title, s.title);
    expect(back.startedAt, s.startedAt);
    expect(back.lastAt, s.lastAt);
    expect(back.messageCount, 7);
  });

  test('validate rejects a dose, an empty or long title, and time going '
      'backwards', () {
    ChatSession base({String? title, DateTime? last}) => ChatSession(
      kind: ChatSessionKind.lai,
      title: title,
      startedAt: at,
      lastAt: last ?? at,
    );
    base().validate();
    for (final bad in [
      base(title: 'uminom ng 500 mg'),
      base(title: '  '),
      base(title: 'a' * (ChatSession.maxTitle + 1)),
      base(last: at.subtract(const Duration(seconds: 1))),
    ]) {
      expect(bad.validate, throwsA(isA<ValidationException>()));
    }
  });

  test('titleFrom makes one short line with any dose blanked', () {
    expect(ChatSession.titleFrom('  Nasaan\nang   susi? '), 'Nasaan ang susi?');
    expect(ChatSession.titleFrom('2 tableta po'), '… po');
    final long = ChatSession.titleFrom('salita ' * 30);
    expect(long.length, lessThanOrEqualTo(ChatSession.maxTitle));
    expect(long, endsWith('…'));
  });
}
