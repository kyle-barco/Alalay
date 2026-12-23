import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/recording_script.dart';

/// Keeps the recording script and the app's words the same (custom-voice
/// FR-1). When this fails, a spoken text changed: update the script, and
/// record that line again if it was already recorded.
void main() {
  final script = RecordingScript.load();

  /// Constants whose app text is still the old one, with the reason.
  const waiting = {
    'setupListening', // adviser: hide Tono? (PRD open question 1)
  };

  test('the script has every line once', () {
    expect(script.ids, hasLength(452));
    expect(script.ids.toSet(), hasLength(452));
    expect(script.whole.values.toSet(), hasLength(script.whole.length));
  });

  test('every fixed reply has a line with the same words', () {
    final source = File('lib/utils/reply_templates.dart').readAsStringSync();
    final constant = RegExp(
      r"static const String (\w+) =\s*((?:'(?:[^'\\]|\\.)*'\s*)+);",
    );
    final piece = RegExp(r"'((?:[^'\\]|\\.)*)'");
    final recorded = script.whole.values.toSet();
    final missing = <String>[];
    var checked = 0;
    for (final m in constant.allMatches(source)) {
      final text = piece.allMatches(m.group(2)!).map((p) => p.group(1)).join();
      checked++;
      if (!recorded.contains(text)) missing.add(m.group(1)!);
    }
    expect(checked, 'static const String '.allMatches(source).length);
    expect(missing, waiting);
  });
}
