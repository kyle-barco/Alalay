import 'package:alalay/config/theme.dart';
import 'package:alalay/views/widgets/alalay_icons.dart';
import 'package:alalay/views/widgets/page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The header's spacing grows with the text size: the discs never touch
/// the title, the status line is never cut, and the page keeps a gap under
/// the wave.
void main() {
  Future<void> pump(WidgetTester tester, double scale) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AlalayTheme.dark(),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            textScaler: TextScaler.linear(scale),
          ),
          child: const Scaffold(
            body: Column(
              children: [
                PageHeader(
                  title: 'Lai',
                  caption: 'Walang online AI · Filipino',
                  centerTitle: false,
                  leading: HeaderDisc(filled: true, icon: AlalayGlyph.chat),
                  trailing: HeaderDisc(icon: AlalayGlyph.volume),
                ),
                Expanded(child: Placeholder(key: ValueKey('body'))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  for (final scale in [1.0, 1.4]) {
    testWidgets('at ${scale}x the avatar keeps 8 dp from the title, the '
        'status is whole, and the body clears the wave', (tester) async {
      await pump(tester, scale);
      final discs = find.byType(HeaderDisc);
      final avatar = tester.getRect(
        find.descendant(of: discs.first, matching: find.byType(Container)),
      );
      final title = tester.getRect(find.text('Lai'));
      expect(title.left - avatar.right, greaterThanOrEqualTo(8));

      final caption = tester.widget<Text>(
        find.text('Walang online AI · Filipino'),
      );
      expect(caption.maxLines, greaterThan(1));
      expect(tester.takeException(), isNull);

      final header = tester.getRect(find.byType(HeaderSurface));
      final body = tester.getRect(find.byKey(const ValueKey('body')));
      expect(
        body.top - header.bottom,
        greaterThanOrEqualTo(AlalayTheme.underWave),
      );
    });
  }
}
