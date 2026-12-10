import 'package:alalay/controllers/library_controller.dart';
import 'package:alalay/controllers/shell_controller.dart';
import 'package:alalay/models/app_permission.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/lai/lai_screen.dart';
import 'package:alalay/views/screens/shell/main_shell.dart';
import 'package:alalay/views/widgets/caption_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alalay/views/widgets/alalay_icons.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  T read<T>(WidgetTester tester) =>
      Provider.of<T>(tester.element(find.byType(MainShell)), listen: false);

  Future<TestDevices> pumpHome(WidgetTester tester, {double text = 1}) async {
    final devices = TestDevices();
    devices.permissions.states[AppPermission.microphone] =
        PermissionState.granted;
    await pumpAlalay(
      tester,
      database: database,
      settings: AppSettings(setupDone: true, textSize: text),
      devices: devices,
    );
    return devices;
  }

  /// Something Lai says on the Library tab.
  Future<void> librarySays(WidgetTester tester, String text) async {
    read<ShellController>(tester).select(AppTab.library);
    await tester.pump();
    await tester.runAsync(() => read<LibraryController>(tester).say(text));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400)); // grows in
  }

  for (final scale in const [1.0, 2.2]) {
    testWidgets('a Library message floats above the navbar with no Ulitin '
        'pill; a drag down closes it (CC-01, ${scale}x)', (tester) async {
      await pumpHome(tester, text: scale);
      const said = 'Wala pa pong naitala.';
      await librarySays(tester, said);

      final message = find.descendant(
        of: find.byType(CaptionView),
        matching: find.text(said),
      );
      expect(message, findsOneWidget);
      expect(find.text(StringsFil.captionTapRepeat), findsOneWidget);
      expect(find.text(StringsFil.ulitin), findsNothing);
      expect(find.text(StringsFil.masMabagal), findsNothing);
      // Above the navbar, not over it.
      final card = tester.getRect(find.byType(CaptionView));
      final bar = tester.getRect(find.byKey(const ValueKey('tab-home')));
      expect(card.bottom, lessThanOrEqualTo(bar.top));
      expect(tester.takeException(), isNull);

      await tester.drag(message, const Offset(0, 300));
      await tester.pumpAndSettle(); // shrinks back into the Lai button
      expect(find.byType(CaptionView), findsNothing);
    });
  }

  testWidgets('the Lai button talks on Home; a save asks Oo / Hindi in the '
      'floating message and Oo saves it (CH-01, CC-03)', (tester) async {
    final devices = await pumpHome(tester);
    devices.speech.queue.add(
      const SpeechResult(text: 'Tandaan mo, nasa mesa ang susi ko'),
    );
    await tester.tap(find.byKey(const ValueKey('tab-lai')));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));

    expect(read<ShellController>(tester).tab, AppTab.home);
    expect(find.text(StringsFil.oo), findsOneWidget);
    await tester.tap(find.text(StringsFil.oo));
    await settle(tester);
    const matcher = TextMatcher();
    final saved = await tester.runAsync(
      () => MemoryRepository(database, Synonyms(matcher), matcher).listActive(),
    );
    expect(saved, hasLength(1));
  });

  testWidgets('a drag up on the Lai button opens the chat page', (
    tester,
  ) async {
    await pumpHome(tester);
    await tester.fling(
      find.byKey(const ValueKey('lai-fab')),
      const Offset(0, -200),
      1000,
    );
    await tester.pumpAndSettle();
    expect(read<ShellController>(tester).tab, AppTab.lai);
  });

  testWidgets('only the Lai button is pulled: it turns into an up arrow '
      'with the chat page hanging under it, the navbar stays; a short pull '
      'slides back, a long one opens the chat, where it is the mic', (
    tester,
  ) async {
    await pumpHome(tester);
    final fab = find.byKey(const ValueKey('lai-fab'));
    final home = find.byKey(const ValueKey('tab-home'));
    final barTop = tester.getRect(home).top;
    final fabTop = tester.getRect(fab).top;
    Finder glyph(AlalayGlyph g) => find.descendant(
      of: fab,
      matching: find.byWidgetPredicate((w) => w is AlalayIcon && w.glyph == g),
    );
    // The mic on Home (Lai's face is on the Magsalita card).
    expect(glyph(AlalayGlyph.mic), findsOneWidget);
    expect(glyph(AlalayGlyph.lai), findsNothing);

    // A short pull: the button follows the finger, the bar does not.
    var gesture = await tester.startGesture(tester.getCenter(fab));
    await gesture.moveBy(const Offset(0, -20)); // past the drag slop
    await gesture.moveBy(const Offset(0, -100));
    await tester.pump();
    expect(tester.getRect(fab).top, closeTo(fabTop - 100, 1));
    expect(tester.getRect(home).top, barTop);
    await tester.pumpAndSettle();
    expect(glyph(AlalayGlyph.arrowUp), findsOneWidget);
    // The chat page's top edge runs through the button's middle.
    expect(
      tester.getRect(find.byType(LaiScreen)).top,
      closeTo(tester.getRect(fab).center.dy, 1),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(read<ShellController>(tester).tab, AppTab.home);
    expect(tester.getRect(fab).top, fabTop);
    expect(glyph(AlalayGlyph.mic), findsOneWidget);

    // A long, slow pull opens the chat; the button is back as the mic.
    gesture = await tester.startGesture(tester.getCenter(fab));
    await gesture.moveBy(const Offset(0, -20));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.getRect(fab).top, lessThan(fabTop - 300));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(read<ShellController>(tester).tab, AppTab.lai);
    expect(tester.getRect(fab).top, fabTop);
    expect(tester.getRect(home).top, barTop);
    expect(glyph(AlalayGlyph.mic), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('urgent words said on Home open the call sheet there (CH-11)', (
    tester,
  ) async {
    final devices = await pumpHome(tester);
    devices.speech.queue.add(const SpeechResult(text: 'Masakit ang dibdib ko'));
    await tester.tap(find.byKey(const ValueKey('tab-lai')));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(read<ShellController>(tester).tab, AppTab.home);
    expect(find.text(StringsFil.tawag911), findsOneWidget);
    // The floating message steps aside so it never covers the sheet.
    expect(find.byType(CaptionView), findsNothing);
  });
}
