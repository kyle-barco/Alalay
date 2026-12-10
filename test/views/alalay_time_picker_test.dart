import 'package:alalay/config/theme.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/widgets/alalay_time_picker.dart';
import 'package:alalay/views/widgets/time_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {ThemeData? theme, double textScale = 1.0}) {
  return MaterialApp(
    theme: theme ?? AlalayTheme.light(),
    builder: (context, w) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: w!,
    ),
    home: Scaffold(
      body: Center(
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
}

void main() {
  group('AlalayTimePicker', () {
    testWidgets('renders title, three wheels, colon, and no text inputs', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          AlalayTimePicker(
            initialTime: const TimeOfDay(hour: 9, minute: 0),
            onChanged: (_) {},
          ),
        ),
      );

      expect(find.text(StringsFil.timePickerTitle), findsOneWidget);
      expect(find.text(':'), findsOneWidget);
      expect(find.byKey(const Key('time_picker_hour_wheel')), findsOneWidget);
      expect(find.byKey(const Key('time_picker_minute_wheel')), findsOneWidget);
      expect(find.byKey(const Key('time_picker_period_wheel')), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('independently scrolls hour, minute, and AM/PM columns', (
      tester,
    ) async {
      TimeOfDay? latest;
      await tester.pumpWidget(
        _wrap(
          AlalayTimePicker(
            initialTime: const TimeOfDay(hour: 9, minute: 0),
            onChanged: (t) => latest = t,
          ),
        ),
      );

      // Drag hour wheel up by 1 item (9 -> 10).
      await tester.drag(
        find.byKey(const Key('time_picker_hour_wheel')),
        const Offset(0, -AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();
      expect(latest, const TimeOfDay(hour: 10, minute: 0));

      // Drag minute wheel up by 2 items (00 -> 02).
      await tester.drag(
        find.byKey(const Key('time_picker_minute_wheel')),
        const Offset(0, -AlalayTheme.timePickerItemExtent * 2),
      );
      await tester.pumpAndSettle();
      expect(latest, const TimeOfDay(hour: 10, minute: 2));

      // Drag AM/PM wheel up by 1 item (AM -> PM).
      await tester.drag(
        find.byKey(const Key('time_picker_period_wheel')),
        const Offset(0, -AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();
      expect(latest, const TimeOfDay(hour: 22, minute: 2));
    });

    testWidgets('loops hour (12 <-> 1) and minute (59 <-> 00) boundaries', (
      tester,
    ) async {
      TimeOfDay? latest;
      await tester.pumpWidget(
        _wrap(
          AlalayTimePicker(
            initialTime: const TimeOfDay(hour: 0, minute: 0), // 12:00 AM
            onChanged: (t) => latest = t,
          ),
        ),
      );

      // Hour 12 -> 1 (AM -> 01:00).
      await tester.drag(
        find.byKey(const Key('time_picker_hour_wheel')),
        const Offset(0, -AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();
      expect(latest, const TimeOfDay(hour: 1, minute: 0));

      // Hour 1 -> 12 (AM -> 00:00).
      await tester.drag(
        find.byKey(const Key('time_picker_hour_wheel')),
        const Offset(0, AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();
      expect(latest, const TimeOfDay(hour: 0, minute: 0));

      // Minute 00 -> 59.
      await tester.drag(
        find.byKey(const Key('time_picker_minute_wheel')),
        const Offset(0, AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();
      expect(latest, const TimeOfDay(hour: 0, minute: 59));

      // Minute 59 -> 00.
      await tester.drag(
        find.byKey(const Key('time_picker_minute_wheel')),
        const Offset(0, -AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();
      expect(latest, const TimeOfDay(hour: 0, minute: 0));
    });

    testWidgets('handles 12:00 PM (noon) and bounded AM/PM wheel', (
      tester,
    ) async {
      TimeOfDay? latest;
      await tester.pumpWidget(
        _wrap(
          AlalayTimePicker(
            initialTime: const TimeOfDay(hour: 12, minute: 0), // 12:00 PM
            onChanged: (t) => latest = t,
          ),
        ),
      );

      // Dragging PM further down-list (upward drag) stays on PM.
      await tester.drag(
        find.byKey(const Key('time_picker_period_wheel')),
        const Offset(0, -AlalayTheme.timePickerItemExtent * 2),
      );
      await tester.pumpAndSettle();
      expect(latest, isNull); // unchanged

      // Dragging back to AM yields 00:00.
      await tester.drag(
        find.byKey(const Key('time_picker_period_wheel')),
        const Offset(0, AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();
      expect(latest, const TimeOfDay(hour: 0, minute: 0));
    });

    testWidgets('exposes Filipino semantics for each column', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrap(
            AlalayTimePicker(
              initialTime: const TimeOfDay(hour: 9, minute: 5),
              onChanged: (_) {},
            ),
          ),
        );

        expect(
          find.bySemanticsLabel(StringsFil.timePickerHourLabel),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(StringsFil.timePickerMinuteLabel),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(StringsFil.timePickerPeriodLabel),
          findsOneWidget,
        );
      } finally {
        semantics.dispose();
      }
    });

    testWidgets(
      'showAlalayTimePicker returns picked time on Save and null on Cancel',
      (tester) async {
        TimeOfDay? result;
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showAlalayTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 8, minute: 0),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        await tester.drag(
          find.byKey(const Key('time_picker_hour_wheel')),
          const Offset(0, -AlalayTheme.timePickerItemExtent),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(StringsFil.saveLabel));
        await tester.pumpAndSettle();
        expect(result, const TimeOfDay(hour: 9, minute: 0));

        // Open again and cancel.
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(StringsFil.dateNo));
        await tester.pumpAndSettle();
        expect(result, isNull);
      },
    );

    testWidgets(
      'NF-07: no overflow at 360x740 with 2.2x text scale in Light and Dark',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final theme in [AlalayTheme.light(), AlalayTheme.dark()]) {
          await tester.pumpWidget(
            _wrap(
              Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showAlalayTimePicker(
                      context: context,
                      initialTime: const TimeOfDay(hour: 21, minute: 45),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
              theme: theme,
              textScale: 2.2,
            ),
          );

          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.text(StringsFil.dateNo));
          await tester.pumpAndSettle();
        }
      },
    );
  });
}
