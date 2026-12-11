import 'dart:async';

import 'package:alalay/config/theme.dart';
import 'package:alalay/controllers/shell_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/widgets/page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  testWidgets(
    'Home speaker button reads cards top-to-bottom, fills yellow while active, and stops on second tap',
    (tester) async {
      final now = DateTime(2026, 11, 23, 10);
      await tester.runAsync(
        () => ReminderRepository(database, FixedClock(now)).insert(
          Reminder(
            type: ReminderType.medicine,
            title: 'Uminom ng Losartan',
            dueAt: DateTime(2026, 11, 23, 18),
          ),
        ),
      );

      final devices = await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(
          setupDone: true,
          seniorName: 'Lola Rosa',
          setupTasksDone: {
            SetupTask.medicines,
            SetupTask.family,
            SetupTask.practice,
            SetupTask.phoneLock,
          },
        ),
      );
      await settleUntil(tester, find.text('Uminom ng Losartan'));

      final speakerFinder = find.byType(ScreenReaderButton);
      expect(speakerFinder, findsOneWidget);

      // Idle state: outlined disc (not filled) and "Basahin ang screen" label.
      HeaderDisc disc() => tester.widget<HeaderDisc>(
        find.descendant(of: speakerFinder, matching: find.byType(HeaderDisc)),
      );
      expect(disc().filled, isFalse);
      expect(disc().label, StringsFil.readScreen);

      // Hold the first utterance so we can inspect active state & toggle-to-stop.
      final hold = Completer<void>();
      devices.tts.hold = hold;

      await tester.tap(speakerFinder);
      await tester.pump();

      expect(disc().filled, isTrue);
      expect(disc().label, StringsFil.stopReadingScreen);
      expect(devices.tts.spoken, ['Magandang umaga, Lola Rosa']);

      // The actively read line is highlighted with yellow + underline; others are not.
      final activeGreeting = tester.widget<Text>(
        find.text('Magandang umaga, Lola Rosa'),
      );
      expect(activeGreeting.style?.backgroundColor, AlalayTheme.highlight);
      expect(activeGreeting.style?.color, AlalayTheme.onAccent);
      expect(activeGreeting.style?.decoration, TextDecoration.underline);
      final idleHeadline = tester.widget<Text>(
        find.text(StringsFil.homeHeadline),
      );
      expect(idleHeadline.style?.backgroundColor, isNull);

      // Second tap stops reading, restores default icon colors, and clears highlight.
      await tester.tap(speakerFinder);
      await tester.pump();
      hold.complete();
      await tester.pump();

      expect(disc().filled, isFalse);
      expect(disc().label, StringsFil.readScreen);
      expect(devices.tts.stops, greaterThanOrEqualTo(1));
      final stoppedGreeting = tester.widget<Text>(
        find.text('Magandang umaga, Lola Rosa'),
      );
      expect(stoppedGreeting.style?.backgroundColor, isNull);

      // Tap again with no hold: reads every card top-to-bottom in order.
      devices.tts.spoken.clear();
      devices.tts.hold = null;

      await tester.tap(speakerFinder);
      await settle(tester, rounds: 4);

      expect(devices.tts.spoken, [
        'Magandang umaga, Lola Rosa',
        StringsFil.homeHeadline,
        StringsFil.anoIto,
        StringsFil.anoItoHint,
        StringsFil.magsalita,
        StringsFil.kausapinHint,
        StringsFil.nextReminder,
        'Uminom ng Losartan',
        StringsFil.upcomingLabel(DateTime(2026, 11, 23, 18), now),
        StringsFil.todayPractice,
        StringsFil.practiceNotYet,
      ]);
      expect(disc().filled, isFalse);
    },
  );

  testWidgets('Features speaker button reads all cards top-to-bottom', (
    tester,
  ) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await settle(tester);

    await tester.tap(find.text(StringsFil.tabFeatures));
    await settle(tester);

    final speakerFinder = find.byType(ScreenReaderButton);
    expect(speakerFinder, findsOneWidget);

    await tester.tap(speakerFinder);
    await settle(tester, rounds: 4);

    expect(devices.tts.spoken.first, StringsFil.featuresTitle);
    expect(
      devices.tts.spoken.indexOf(StringsFil.basahinTitle),
      lessThan(devices.tts.spoken.indexOf(StringsFil.paalalaTitle)),
    );
    expect(
      devices.tts.spoken.indexOf(StringsFil.paalalaTitle),
      lessThan(devices.tts.spoken.indexOf(StringsFil.sanayinTitle)),
    );
    expect(
      devices.tts.spoken.indexOf(StringsFil.sanayinTitle),
      lessThan(devices.tts.spoken.indexOf(StringsFil.pakingganTitle)),
    );
    expect(devices.tts.spoken.last, StringsFil.featuresFooter);
  });

  testWidgets(
    'Library speaker button reads sections and memories top-to-bottom',
    (tester) async {
      const matcher = TextMatcher();
      await tester.runAsync(
        () => MemoryRepository(database, Synonyms(matcher), matcher).save(
          Memory(
            category: MemoryCategory.itemLocation,
            item: 'salamin',
            place: 'ibabaw ng ref',
            createdAt: DateTime(2026, 11, 23, 8, 15),
            source: MemorySource.lai,
          ),
        ),
      );

      final devices = await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(setupDone: true),
      );
      await settle(tester);

      await tester.tap(find.byKey(const ValueKey('tab-library')));
      await settleUntil(tester, find.text('Salamin'));

      final speakerFinder = find.byType(ScreenReaderButton);
      expect(speakerFinder, findsOneWidget);

      await tester.tap(speakerFinder);
      await settle(tester, rounds: 4);

      expect(devices.tts.spoken, [
        StringsFil.libraryTitle,
        StringsFil.librarySubtitle,
        'Ngayon',
        'Salamin',
        'ibabaw ng ref · 8:15 AM',
        StringsFil.chipLabel(MemoryCategory.itemLocation),
      ]);
    },
  );

  testWidgets(
    'Profile speaker button reads header, Pamilya, and settings rows',
    (tester) async {
      final devices = await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(setupDone: true, seniorName: 'Lola Rosa'),
      );
      await settle(tester);

      await tester.tap(find.text(StringsFil.tabProfile));
      await settle(tester);

      final speakerFinder = find.byType(ScreenReaderButton);
      expect(speakerFinder, findsOneWidget);

      await tester.tap(speakerFinder);
      await settle(tester, rounds: 4);

      expect(devices.tts.spoken.first, 'Lola Rosa');
      expect(devices.tts.spoken, contains(StringsFil.pamilyaTitle));
      expect(
        devices.tts.spoken.indexOf(StringsFil.settingsText),
        lessThan(devices.tts.spoken.indexOf(StringsFil.settingsVoiceName)),
      );
      expect(
        devices.tts.spoken.indexOf(StringsFil.settingsVoiceName),
        lessThan(devices.tts.spoken.indexOf(StringsFil.settingsTheme)),
      );
      expect(
        devices.tts.spoken.indexOf(StringsFil.settingsTheme),
        lessThan(devices.tts.spoken.indexOf(StringsFil.settingsLock)),
      );
      expect(
        devices.tts.spoken.indexOf(StringsFil.settingsLock),
        lessThan(devices.tts.spoken.indexOf(StringsFil.settingsTerms)),
      );
      expect(devices.tts.spoken.last, StringsFil.settingsAll);
    },
  );

  testWidgets('switching tabs stops active screen reading', (tester) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await settle(tester);

    final hold = Completer<void>();
    devices.tts.hold = hold;

    await tester.tap(find.byType(ScreenReaderButton));
    await tester.pump();
    expect(devices.tts.spoken.length, 1);

    // Switch tab while reading.
    final shell = tester
        .element(find.byType(ScreenReaderButton))
        .read<ShellController>();
    shell.select(AppTab.profile);
    await tester.pump();
    hold.complete();
    await tester.pump();

    expect(devices.tts.stops, greaterThanOrEqualTo(1));
    expect(devices.tts.spoken.length, 1);
  });

  testWidgets('Home speaker button fits at 2.2x text size without overflow', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        textSize: AppSettings.maxTextSize,
      ),
    );
    await settle(tester);

    expect(find.byType(ScreenReaderButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
