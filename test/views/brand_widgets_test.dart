import 'package:alalay/config/theme.dart';
import 'package:alalay/views/widgets/alalay_icons.dart';
import 'package:alalay/views/widgets/alalay_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AlalayTheme.light(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('the logo builds in every tone and size and is not read', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    for (final tone in AlalayLogoTone.values) {
      for (final size in const [16.0, 24.0, 36.0, 56.0]) {
        await tester.pumpWidget(_host(AlalayLogo(size: size, tone: tone)));
        expect(tester.takeException(), isNull);
        final box = tester.getSize(find.byType(CustomPaint).last);
        expect(box.height, size);
        await tester.pumpWidget(
          _host(AlalayLogo.wordmark(size: size, tone: tone)),
        );
        expect(tester.takeException(), isNull);
      }
    }
    expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
    handle.dispose();
  });

  testWidgets('the logo ignores the text scale', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.2)),
        child: _host(const AlalayLogo(size: 40)),
      ),
    );
    expect(tester.getSize(find.byType(CustomPaint).last).height, 40);
  });

  testWidgets('every glyph paints at its size, centred in a larger box', (
    tester,
  ) async {
    for (final g in AlalayGlyph.values) {
      await tester.pumpWidget(
        _host(SizedBox.square(dimension: 48, child: AlalayIcon(g, size: 22))),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(CustomPaint).last), const Size(22, 22));
    }
  });
}
