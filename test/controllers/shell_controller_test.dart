import 'package:alalay/controllers/shell_controller.dart';
import 'package:alalay/services/clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // testWidgets for its fake timers.
  testWidgets('the pull hint shows for 2 s after a tab switch, at most once '
      'in 10 s, and never for the Lai tab', (tester) async {
    final clock = FixedClock(DateTime(2026, 11, 23, 10));
    final shell = ShellController(clock: clock);

    shell.select(AppTab.lai);
    expect(shell.laiHint, isFalse, reason: 'not when opening the chat');

    shell.select(AppTab.library);
    expect(shell.laiHint, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(shell.laiHint, isFalse);

    clock.advance(const Duration(seconds: 5));
    shell.select(AppTab.home);
    expect(shell.laiHint, isFalse, reason: 'cooling down');

    clock.advance(const Duration(seconds: 5));
    shell.select(AppTab.profile);
    expect(shell.laiHint, isTrue);
    shell.hideLaiHint();
    expect(shell.laiHint, isFalse);
    shell.dispose();
  });
}
