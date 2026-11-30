import 'package:alalay/config/theme.dart';
import 'package:alalay/views/widgets/motion/animated_reveal.dart';
import 'package:alalay/views/widgets/motion/motion.dart';
import 'package:alalay/views/widgets/motion/phase_switcher.dart';
import 'package:alalay/views/widgets/motion/press_scale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {bool reduced = false, double scale = 1}) =>
    MaterialApp(
      theme: AlalayTheme.light(),
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduced,
          textScaler: TextScaler.linear(scale),
        ),
        child: c!,
      ),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('Motion.duration is zero when animations are disabled', (
    tester,
  ) async {
    late Duration normal, reduced;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) {
            reduced = Motion.duration(context);
            return const SizedBox();
          },
        ),
        reduced: true,
      ),
    );
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) {
            normal = Motion.duration(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(reduced, Duration.zero);
    expect(normal, AlalayTheme.motionBase);
  });

  testWidgets('PhaseSwitcher cross-fades, and swaps at once when reduced', (
    tester,
  ) async {
    Widget app(String phase, {bool reduced = false}) => _host(
      PhaseSwitcher(child: Text(phase, key: ValueKey(phase))),
      reduced: reduced,
    );
    await tester.pumpWidget(app('a'));
    await tester.pumpWidget(app('b'));
    expect(find.text('a'), findsOneWidget); // still fading out
    await tester.pumpAndSettle();
    expect(find.text('a'), findsNothing);
    expect(find.text('b'), findsOneWidget);

    await tester.pumpWidget(app('d', reduced: true));
    await tester.pumpWidget(app('e', reduced: true));
    await tester.pump();
    expect(find.text('d'), findsNothing);
    expect(find.text('e'), findsOneWidget);
  });

  testWidgets('AnimatedReveal and PressScale fit at 2.2x text', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        const Column(
          children: [
            AnimatedReveal(show: true, child: Text('Mga gamot ngayon po')),
            PressScale(
              child: ElevatedButton(onPressed: null, child: Text('Oo')),
            ),
          ],
        ),
        scale: 2.2,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Mga gamot ngayon po'), findsOneWidget);
  });

  testWidgets('PressScale shrinks while pressed and restores', (tester) async {
    await tester.pumpWidget(
      _host(
        const Center(
          child: PressScale(
            child: SizedBox(
              width: 100,
              height: 100,
              child: ColoredBox(color: Colors.red),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PressScale)),
    );
    await tester.pump(AlalayTheme.motionFast);
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      AlalayTheme.pressScale,
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });
}
