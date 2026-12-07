@Tags(['visual'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:alalay/models/app_settings.dart';
import 'package:alalay/routes/app_routes.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:alalay/controllers/lai_controller.dart';
import 'package:alalay/views/screens/lai/lai_screen.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/controllers/setup_controller.dart';
import 'package:alalay/models/app_permission.dart';
import 'package:alalay/views/screens/setup/setup_screen.dart';
import 'package:alalay/controllers/setup_task_controller.dart';
import 'package:alalay/views/screens/setup_task/setup_task_screen.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

/// Renders screens at 390x844 to PNG so they can be compared with
/// assets/design-reference/png/Light. Run:
///   flutter test test/visual --dart-define=RENDER_OUT=DIR
const _out = String.fromEnvironment('RENDER_OUT');
const _size = Size(390, 844);

/// `--dart-define=THEME=dark` renders the Dark set.
const _dark = String.fromEnvironment('THEME') == 'dark';
const _mode = _dark ? AppThemeMode.dark : AppThemeMode.light;
const _suffix = _dark ? '-Dark' : '-Light';

Future<void> _loadFonts() async {
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ?? 'C:/Users/uyang/flutter';
  Future<ByteData> bytes(String p) async =>
      ByteData.sublistView(await File(p).readAsBytes());
  final poppins = FontLoader('Poppins');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    poppins.addFont(bytes('assets/fonts/Poppins-$w.ttf'));
  }
  await poppins.load();
  final logo = FontLoader('Baloo2Logo')
    ..addFont(bytes('assets/fonts/Baloo2-ExtraBold-logo.ttf'));
  await logo.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      bytes(
        '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
      ),
    );
  await icons.load();
}

Future<void> shot(WidgetTester tester, String name) async {
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$_out/$name$_suffix.png')..createSync(recursive: true);
    f.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  if (!const bool.hasEnvironment('RENDER_OUT')) {
    test(
      'visual renders',
      () {},
      skip: 'pass --dart-define=RENDER_OUT=DIR to render the screens',
    );
    return;
  }
  late AppDatabase database;
  setUpAll(_loadFonts);
  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  testWidgets('tabs', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, themeMode: _mode),
      size: _size,
    );
    await shot(tester, 'Home');
    for (final t in ['library', 'lai', 'features', 'profile']) {
      await tester.tap(find.byKey(ValueKey('tab-$t')));
      await settle(tester);
      await shot(tester, t);
    }
  });
  testWidgets('routes', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        themeMode: _mode,
        seniorName: 'Rosa Mendoza',
      ),
      size: _size,
    );
    await shot(tester, 'HomeNamed');
    await tester.tap(find.byKey(const ValueKey('tab-profile')));
    await settle(tester);
    await shot(tester, 'ProfileNamed');
    for (final r in [AppRoutes.settings, AppRoutes.paalala]) {
      AppRoutes.navigatorKey.currentState!.pushNamed(r);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await shot(tester, 'route${r.replaceAll('/', '_')}');
      AppRoutes.navigatorKey.currentState!.pop();
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
    }
  });
  testWidgets('lai chat', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, themeMode: _mode),
      size: _size,
    );
    await tester.tap(find.byKey(const ValueKey('tab-lai')));
    await settle(tester);
    final c = tester.element(find.byType(LaiScreen)).read<LaiController>();
    await tester.runAsync(
      () => c.handle('Ilang tableta ng gamot ang iinumin ko?'),
    );
    await settle(tester);
    await shot(tester, 'LaiGuard');
    await tester.runAsync(
      () => c.handle('Tandaan mo, nasa mesa ang salamin ko'),
    );
    await settle(tester);
    await shot(tester, 'LaiAsk');
    await tester.runAsync(c.confirm);
    await settle(tester);
    await shot(tester, 'LaiSaved');
  });
  testWidgets('library seeded', (tester) async {
    await tester.runAsync(() async {
      const matcher = TextMatcher();
      final repo = MemoryRepository(database, Synonyms(matcher), matcher);
      final now = DateTime(2026, 11, 23, 10);
      Future<void> save(
        MemoryCategory c,
        String item, {
        String? place,
        String? content,
        DateTime? at,
      }) => repo.save(
        Memory(
          category: c,
          item: item,
          place: place,
          content: content,
          createdAt: at ?? now,
          source: MemorySource.lai,
        ),
      );
      await save(
        MemoryCategory.itemLocation,
        'salamin',
        place: 'Nasa ibabaw ng ref',
        at: DateTime(2026, 11, 23, 8, 15),
      );
      await save(
        MemoryCategory.homeCheck,
        'pinto',
        content: 'Naka-lock',
        at: now.subtract(const Duration(days: 1)),
      );
      await save(
        MemoryCategory.conversationNote,
        'Sabi ng doktor',
        content: 'Bumalik sa Disyembre 5',
        at: now.subtract(const Duration(days: 1)),
      );
    });
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, themeMode: _mode),
      size: _size,
    );
    await tester.tap(find.byKey(const ValueKey('tab-library')));
    await settle(tester);
    await shot(tester, 'LibrarySeeded');
  });
  testWidgets('setup steps', (tester) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(themeMode: _mode),
      size: _size,
    );
    for (final p in SetupController.requiredPermissions) {
      devices.permissions.states[p] = PermissionState.granted;
    }
    await settle(tester);
    final c = tester.element(find.byType(SetupScreen)).read<SetupController>();
    c.setConsent(true);
    var i = 0;
    while (c.step != SetupStep.done) {
      await tester.pump();
      await shot(tester, 'Setup${i++}_${c.step.name}');
      await tester.runAsync(c.next);
      await settle(tester, rounds: 3);
    }
    await shot(tester, 'Setup${i}_done');
  });
  // The largest size a senior can pick (size 3): header spacing and the
  // gap under the wave on every tab.
  testWidgets('tabs at 1.4x', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        themeMode: _mode,
        textSize: 1.4,
      ),
      size: _size,
    );
    await settle(tester);
    await shot(tester, 'Home_1.4x');
    for (final t in ['library', 'lai', 'features', 'profile']) {
      await tester.tap(find.byKey(ValueKey('tab-$t')));
      await settle(tester);
      await shot(tester, '${t}_1.4x');
    }
  });
  testWidgets('home at 2.0x', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        themeMode: _mode,
        textSize: 2.0,
      ),
      size: _size,
    );
    await settle(tester);
    await shot(tester, 'Home_2.0x');
  });
  testWidgets('home setup card', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, themeMode: _mode),
      size: _size,
    );
    await settle(tester);
    await shot(tester, 'HomeSetupCard');
  });
  testWidgets('setup task screens', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, themeMode: _mode),
      size: _size,
    );
    await settle(tester);
    for (final task in SetupTask.values) {
      AppRoutes.navigatorKey.currentState!.pushNamed(
        AppRoutes.setupTask,
        arguments: task,
      );
      await settle(tester, rounds: 3);
      await tester.pump(const Duration(seconds: 1)); // page transition
      await shot(tester, 'SetupTask_${task.name}');
      AppRoutes.navigatorKey.currentState!.pop();
      await settle(tester, rounds: 3);
      await tester.pump(const Duration(seconds: 1));
    }
  });
  for (final size in [1.0, 2.0]) {
    testWidgets('settings pills and family fields at ${size}x', (tester) async {
      await pumpAlalay(
        tester,
        database: database,
        settings: AppSettings(
          setupDone: true,
          themeMode: _mode,
          textSize: size,
        ),
        size: _size,
      );
      await settle(tester);
      AppRoutes.navigatorKey.currentState!.pushNamed(AppRoutes.settings);
      await settle(tester, rounds: 3);
      await tester.pump(const Duration(seconds: 1));
      await tester.scrollUntilVisible(
        find.text(StringsFil.settingsVoiceSpeed),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await shot(tester, 'SettingsPills_${size}x');
      AppRoutes.navigatorKey.currentState!.pushNamed(
        AppRoutes.setupTask,
        arguments: SetupTask.family,
      );
      await settle(tester, rounds: 3);
      await tester.pump(const Duration(seconds: 1));
      await tester.scrollUntilVisible(
        find.text(StringsFil.familyPhoneLabel),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await shot(tester, 'FamilyFields_${size}x');
    });
  }
  testWidgets('setup pin fields', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, themeMode: _mode),
      size: _size,
    );
    await settle(tester);
    AppRoutes.navigatorKey.currentState!.pushNamed(
      AppRoutes.setupTask,
      arguments: SetupTask.phoneLock,
    );
    await settle(tester, rounds: 3);
    await tester.pump(const Duration(seconds: 1));
    final c = tester
        .element(find.byType(SetupTaskScreen))
        .read<SetupTaskController>();
    await tester.runAsync(() => c.setSharedPhone(true));
    await settle(tester, rounds: 3);
    final fields = find.descendant(
      of: find.byType(SetupTaskScreen),
      matching: find.byType(TextField),
    );
    // First field focused and filled, second empty.
    await tester.tap(fields.at(0));
    await tester.enterText(fields.at(0), '12');
    await tester.pumpAndSettle();
    await shot(tester, 'SetupPin_firstFocused');
    // First filled but not focused, second focused.
    await tester.tap(fields.at(1));
    await tester.pumpAndSettle();
    await shot(tester, 'SetupPin_secondFocused');
  });
}
