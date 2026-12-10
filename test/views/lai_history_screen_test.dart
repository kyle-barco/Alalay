import 'package:alalay/controllers/lai_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/repositories/chat_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/lai/lai_screen.dart';
import 'package:alalay/views/screens/lai_history/lai_history_screen.dart';
import 'package:alalay/views/widgets/confirm_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  /// Real database time, then the screen animations to their end.
  Future<void> done(WidgetTester tester) async {
    await settle(tester);
    await tester.pumpAndSettle();
  }

  Future<void> openLai(WidgetTester tester, {double text = 2.2}) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: AppSettings(setupDone: true, textSize: text),
    );
    await tester.longPress(find.text(StringsFil.tabLai).last);
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byTooltip(StringsFil.sendAnswer));
    await done(tester);
  }

  Future<void> openHistory(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel(StringsFil.laiHistory).first);
    await done(tester);
    expect(find.byType(LaiHistoryPanel), findsOneWidget);
  }

  T read<T>(WidgetTester tester) =>
      tester.element(find.byType(LaiScreen)).read<T>();

  testWidgets('☰ opens the panel from the icon; Bagong usapan is a small row '
      'that gives an empty chat, and the old chat can be continued '
      '(FR-1, FR-4, FR-7, NF-07)', (tester) async {
    await openLai(tester);
    await send(tester, 'Nasaan ang susi ko?');
    expect(find.text(ReplyTemplates.notFound), findsWidgets);

    await openHistory(tester);
    expect(find.text('Nasaan ang susi ko?'), findsWidgets);
    expect(find.textContaining(StringsFil.openNow), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'fits at 2.2x text');

    await tester.tap(find.bySemanticsLabel(StringsFil.bagongUsapan));
    await done(tester);
    expect(find.byType(LaiHistoryPanel), findsNothing);
    expect(read<LaiController>(tester).messages, isEmpty);

    await openHistory(tester);
    await tester.tap(
      find
          .textContaining(
            StringsFil.dayTime(
              DateTime(2026, 11, 23, 10),
              DateTime(2026, 11, 23, 10),
            ),
          )
          .first,
    );
    await done(tester);
    expect(find.byType(LaiHistoryPanel), findsNothing);
    expect(find.text(ReplyTemplates.notFound), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('⋯ → Burahin asks Oo / Hindi first; Hindi keeps it, Oo '
      'removes it (FR-6, CC-03)', (tester) async {
    await openLai(tester, text: 1.0);
    await send(tester, 'Nasaan ang susi ko?');
    await openHistory(tester);
    // A compact row, not the big yellow action button.
    expect(
      tester.getSize(find.bySemanticsLabel(StringsFil.bagongUsapan)).height,
      lessThan(80),
    );

    Future<void> askDelete() async {
      await tester.tap(find.byTooltip(StringsFil.moreActions));
      await tester.pumpAndSettle();
      await tester.tap(find.text(StringsFil.burahin));
      await tester.pumpAndSettle();
      expect(find.text(ReplyTemplates.confirmDeleteSession), findsWidgets);
      // Centred on the screen, not on the narrower panel.
      final card = tester.getCenter(find.byType(ConfirmCard));
      final screen = tester.getCenter(find.byType(LaiScreen));
      expect(card.dx, moreOrLessEquals(screen.dx, epsilon: 1));
    }

    await askDelete();
    await tester.tap(find.text(StringsFil.hindi).last);
    await tester.pumpAndSettle();
    expect(find.byTooltip(StringsFil.moreActions), findsOneWidget);

    await askDelete();
    await tester.tap(find.text(StringsFil.oo).last);
    await done(tester);
    expect(find.byTooltip(StringsFil.moreActions), findsNothing);
    expect(find.text(StringsFil.emptyUsapan), findsOneWidget);
    final left = await tester.runAsync(
      () => ChatRepository(database).sessions(),
    );
    expect(left, isEmpty);
    expect(read<LaiController>(tester).messages, isEmpty);
  });

  Finder closeButton() => find.descendant(
    of: find.byType(LaiHistoryPanel),
    matching: find.bySemanticsLabel(StringsFil.isara),
  );

  testWidgets('✕ sits where the ☰ was; ✕ and the scrim close the panel', (
    tester,
  ) async {
    await openLai(tester, text: 1.0);
    final menu = tester.getCenter(
      find.bySemanticsLabel(StringsFil.laiHistory).first,
    );
    await openHistory(tester);
    final close = tester.getCenter(closeButton());
    expect((close - menu).distance, lessThan(1));
    expect(find.text(StringsFil.laiTitle), findsWidgets);
    await tester.tap(closeButton());
    await done(tester);
    expect(find.byType(LaiHistoryPanel), findsNothing);

    await openHistory(tester);
    await tester.tapAt(const Offset(10, 400)); // the scrim, left of the panel
    await done(tester);
    expect(find.byType(LaiHistoryPanel), findsNothing);
  });

  testWidgets('⋯ offers I-pin, Palitan ang pangalan, I-archive and Burahin; '
      'pin, rename and archive move the chat', (tester) async {
    await openLai(tester, text: 1.0);
    await send(tester, 'Nasaan ang susi ko?');
    await openHistory(tester);

    Future<void> menu(String item) async {
      await tester.tap(find.byTooltip(StringsFil.moreActions).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await done(tester);
    }

    await tester.tap(find.byTooltip(StringsFil.moreActions));
    await tester.pumpAndSettle();
    for (final item in [
      StringsFil.iPin,
      StringsFil.palitanAngPangalan,
      StringsFil.iArchive,
      StringsFil.burahin,
    ]) {
      expect(find.text(item), findsOneWidget);
    }
    await tester.tapAt(const Offset(10, 10)); // close the menu
    await tester.pumpAndSettle();

    await menu(StringsFil.iPin);
    expect(find.text(StringsFil.nakaPin), findsOneWidget);

    await menu(StringsFil.palitanAngPangalan);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Ang susi',
    );
    await tester.tap(find.text(StringsFil.saveLabel));
    await done(tester);
    expect(find.text('Ang susi'), findsOneWidget);

    await menu(StringsFil.iArchive);
    expect(find.text(StringsFil.nakaPin), findsNothing);
    expect(find.text('Ang susi'), findsNothing);
    await tester.tap(find.text(StringsFil.archivedCount(1)));
    await tester.pumpAndSettle();
    expect(find.text('Ang susi'), findsOneWidget);

    final saved = await tester.runAsync(
      () => ChatRepository(database).sessions(),
    );
    expect(saved!.single.title, 'Ang susi');
    expect(saved.single.archived, isTrue);
    expect(saved.single.pinned, isFalse);
    expect(tester.takeException(), isNull);
  });
}
