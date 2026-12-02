import 'package:alalay/config/theme.dart';
import 'package:alalay/controllers/pakinggan_controller.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/pakinggan/pakinggan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late PakingganController controller;

  setUp(() async {
    db = await openTestDatabase();
    const matcher = TextMatcher();
    controller = PakingganController(
      speech: FakeSpeech(),
      permissions: FakePermissions(),
      memories: MemoryRepository(db, Synonyms(matcher), matcher),
      tts: FakeTts(),
      feedback: FakeFeedback(),
    );
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  testWidgets(
    'PakingganScreen renders without overflow at 2.2x text scale on 360x740',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ChangeNotifierProvider<PakingganController>.value(
          value: controller,
          child: MaterialApp(
            theme: AlalayTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2.2)),
              child: child!,
            ),
            home: const PakingganScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text(StringsFil.pakingganTitle), findsOneWidget);
      expect(find.text(StringsFil.simulan), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
