import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Guards against lost "\u" escapes such as "201cLai...201d" (audit #1).
  test('UI and spoken strings have no bare unicode escape codes', () {
    for (final path in [
      'lib/utils/strings_fil.dart',
      'lib/utils/reply_templates.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(
        RegExp(r'(?<!\u)\b20(1[cd]|19|18)[A-Z]').hasMatch(source),
        isFalse,
        reason: path,
      );
    }
  });
}
