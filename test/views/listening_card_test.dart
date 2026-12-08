import 'package:alalay/config/theme.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/widgets/listening_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<List<String>> pumpCard(
    WidgetTester tester, {
    String heard = '',
    double scale = 1,
  }) async {
    final calls = <String>[];
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AlalayTheme.light(),
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        home: Scaffold(
          body: Stack(
            children: [
              const Center(child: Text('Home')),
              ListeningCard(
                heard: heard,
                onDone: () => calls.add('done'),
                onCancel: () => calls.add('cancel'),
                onOpenChat: () => calls.add('chat'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    return calls;
  }

  testWidgets('a small card over the page shows what was heard (CH-02)', (
    tester,
  ) async {
    await pumpCard(tester, heard: 'Nasaan ang susi ko?');
    expect(find.text(StringsFil.nakikinig), findsOneWidget);
    expect(find.text(StringsFil.narinigKoPo), findsOneWidget);
    expect(find.text('“Nasaan ang susi ko?”'), findsOneWidget);
    // Not full screen: the card is narrower than the screen.
    final card = tester.getRect(find.byType(Material).last);
    expect(card.width, lessThan(360));
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Tapos na, Kanselahin, a tap outside and a drag up', (
    tester,
  ) async {
    final calls = await pumpCard(tester);
    await tester.tap(find.text(StringsFil.taposNa));
    await tester.tap(find.text(StringsFil.kanselahin));
    await tester.tapAt(const Offset(10, 10));
    await tester.fling(
      find.text(StringsFil.nakikinig),
      const Offset(0, -200),
      1000,
    );
    await tester.pump();
    expect(calls, ['done', 'cancel', 'cancel', 'chat']);
  });

  testWidgets('no overflow at the largest text size (NF-07)', (tester) async {
    await pumpCard(
      tester,
      heard: 'Paalalahanan mo ako bukas ng alas tres ng hapon',
      scale: 2.2,
    );
    expect(tester.takeException(), isNull);
  });
}
