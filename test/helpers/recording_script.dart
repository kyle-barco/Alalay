import 'dart:io';

import 'package:alalay/services/nlp/voice_planner.dart';

/// The lines the voice owner reads, from
/// `PLAN/custom-voice/RECORDING_SCRIPT.md`. Tests use the real script, so the
/// app's words and the recordings cannot drift apart.
class RecordingScript {
  RecordingScript._(this.whole, this.parts, this.numbers, this.ids);

  factory RecordingScript.load() {
    final whole = <String, String>{};
    final parts = <String, String>{};
    final numbers = <String>{};
    final ids = <String>[];
    for (final line in File(path).readAsLinesSync()) {
      final m = _row.firstMatch(line);
      if (m == null) continue;
      final id = m.group(3)!;
      final text = m.group(1)!.replaceAll(_howToSay, '');
      ids.add(id);
      if (_number.hasMatch(id)) {
        numbers.add(id);
      } else if (m.group(2) == 'parts') {
        parts[id] = text;
      } else if (m.group(2) != null && m.group(2) != 'notifications') {
        whole[id] = text;
      }
    }
    return RecordingScript._(whole, parts, numbers, ids);
  }

  static const path = 'PLAN/custom-voice/RECORDING_SCRIPT.md';

  /// `| ☐ | S1-01 | words | `folder/id.m4a` | ...`; training lines have no
  /// folder and are never played.
  static final _row = RegExp(
    r'^\| . \| S\d+-\d+ \| (.+?) \| `(?:([a-z]+)/)?(\w+)\.(?:m4a|wav)` \|',
  );
  static final _howToSay = RegExp(r'\s*\*\[.*?\]\*');
  static final _number = RegExp(
    r'^(?:time|hour|num|day_part|weekday|month|year)_',
  );

  final Map<String, String> whole;
  final Map<String, String> parts;
  final Set<String> numbers;

  /// Every ID in reading order, training lines included.
  final List<String> ids;

  /// A planner over the whole script, or without the recording [without].
  VoicePlanner planner({String? without}) => VoicePlanner(
    whole: {...whole}..remove(without),
    parts: {...parts}..remove(without),
    numbers: {...numbers}..remove(without),
  );
}
