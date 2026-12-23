import 'dart:convert';

import 'package:flutter/services.dart';

import '../../utils/logger.dart';
import '../nlp/voice_planner.dart';

/// The recordings bundled with the app: `assets/voice/manifest.json`.
class VoiceManifest {
  VoiceManifest._(this._files, this._planner);

  /// Reads `{"clips": {id: {"file", "kind", "text"}}}`. Kinds: `whole` plays
  /// alone, `part` joins by its words, `number` belongs to a time or date.
  factory VoiceManifest.fromJson(Map<String, dynamic> json) {
    final files = <String, String>{};
    final whole = <String, String>{};
    final parts = <String, String>{};
    final numbers = <String>{};
    (json['clips'] as Map<String, dynamic>).forEach((id, value) {
      final clip = value as Map<String, dynamic>;
      files[id] = '$folder/${clip['file'] as String}';
      final text = clip['text'] as String;
      switch (clip['kind']) {
        case 'whole':
          whole[id] = text;
        case 'part':
          parts[id] = text;
        case 'number':
          numbers.add(id);
        case final kind:
          throw FormatException('Unknown kind "$kind" of clip $id');
      }
    });
    return VoiceManifest._(
      files,
      VoicePlanner(whole: whole, parts: parts, numbers: numbers),
    );
  }

  static const String folder = 'assets/voice';
  static const String path = '$folder/manifest.json';

  final Map<String, String> _files;
  final VoicePlanner _planner;

  /// Loads the bundled list. An unreadable one counts as "no recordings", so
  /// the phone voice speaks instead.
  static Future<VoiceManifest> load([AssetBundle? bundle]) async {
    try {
      final text = await (bundle ?? rootBundle).loadString(path);
      return VoiceManifest.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (e, stack) {
      AppLogger.error('Voice manifest unreadable', e, stack);
      return VoiceManifest.fromJson(const {'clips': <String, dynamic>{}});
    }
  }

  /// Asset paths that say [text] in full, in order; null when the recordings
  /// cannot.
  List<String>? assetsFor(String text) =>
      _planner.plan(text)?.map((id) => _files[id]!).toList();
}
