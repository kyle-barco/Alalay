import 'package:alalay/config/theme.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/widgets/pill_segments.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pill choices never cut a word: they stay in a row while the words fit
/// (shrinking a little at most), and stack when they do not.
void main() {
  Future<void> pump(
    WidgetTester tester,
    List<String> labels, {
    double scale = 1.0,
  }) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AlalayTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 740),
            textScaler: TextScaler.linear(scale),
          ),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(AlalayTheme.gutter),
              child: PillSegments(
                labels: labels,
                selected: 1,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  double y(WidgetTester tester, String label) =>
      tester.getCenter(find.text(label)).dy;

  testWidgets('short words stay in one row', (tester) async {
    await pump(tester, const ['A', 'B', 'C']);
    expect(y(tester, 'A'), y(tester, 'C'));
  });

  testWidgets('"Katamtaman" is never cut with an ellipsis', (tester) async {
    await pump(tester, StringsFil.rateNames);
    final text = tester.widget<Text>(find.text(StringsFil.rateNames[1]));
    expect(text.overflow, isNot(TextOverflow.ellipsis));
    expect(text.maxLines, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('at 2.2x text the choices stack, each at least 48 tall', (
    tester,
  ) async {
    await pump(tester, StringsFil.rateNames, scale: 2.2);
    expect(tester.takeException(), isNull);
    final ys = [for (final l in StringsFil.rateNames) y(tester, l)];
    expect(ys[0], lessThan(ys[1]));
    expect(ys[1], lessThan(ys[2]));
    for (final l in StringsFil.rateNames) {
      final pill = find.ancestor(
        of: find.text(l),
        matching: find.byType(AnimatedContainer),
      );
      expect(tester.getSize(pill).height, greaterThanOrEqualTo(48));
    }
  });

  // The test font draws every letter as a square as wide as the font size,
  // so these labels stand in for a long middle word that still fits in one
  // row ("Mabagal / Katamtaman / Mabilis" in Poppins).
  const uneven = ['AB', 'ABCDEFGH', 'A'];

  testWidgets('a long middle word stays in the row and gets more room', (
    tester,
  ) async {
    await pump(tester, uneven);
    final ys = [for (final l in uneven) y(tester, l)];
    expect(ys.toSet(), hasLength(1));
    final mid = find.ancestor(
      of: find.text(uneven[1]),
      matching: find.byType(AnimatedContainer),
    );
    final end = find.ancestor(
      of: find.text(uneven[2]),
      matching: find.byType(AnimatedContainer),
    );
    expect(tester.getSize(mid).width, greaterThan(tester.getSize(end).width));
  });

  test('rowFlex: equal, by word width, or stack', () {
    const style = TextStyle(fontSize: 15);
    List<int>? flex(List<String> labels, double scale) => PillSegments.rowFlex(
      labels: labels,
      width: 320,
      style: style,
      scaler: TextScaler.linear(scale),
      direction: TextDirection.ltr,
    );
    expect(flex(const ['A', 'B', 'C'], 1), [1, 1, 1]);
    expect(flex(const ['A', 'B', 'C'], 2.2), [1, 1, 1]);
    expect(flex(StringsFil.rateNames, 2.2), isNull);
  });
}
