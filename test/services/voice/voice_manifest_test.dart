import 'dart:convert';
import 'dart:io';

import 'package:alalay/services/voice/voice_manifest.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/recording_script.dart';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.text);
  final String? text;

  @override
  Future<ByteData> load(String key) async {
    final t = text;
    if (t == null) throw StateError('no such asset');
    return ByteData.sublistView(utf8.encode(t));
  }
}

void main() {
  test(
    'a missing or damaged list means no recordings, never a crash',
    () async {
      for (final text in [
        null,
        'not json',
        '{}',
        '{"clips": {"a": {"file": "a.m4a", "kind": "typo", "text": "Opo."}}}',
      ]) {
        final manifest = await VoiceManifest.load(_Bundle(text));
        expect(manifest.assetsFor('Opo.'), isNull, reason: text);
      }
    },
  );

  test('the bundled list matches the script and the files', () {
    final script = RecordingScript.load();
    final json = jsonDecode(
      File(VoiceManifest.path).readAsStringSync(),
    ) as Map<String, dynamic>;
    VoiceManifest.fromJson(json); // every entry is well formed
    final clips = json['clips'] as Map<String, dynamic>;
    final listed = <String>{};
    clips.forEach((id, value) {
      final clip = value as Map<String, dynamic>;
      final file = '${VoiceManifest.folder}/${clip['file']}';
      listed.add(file);
      expect(File(file).existsSync(), isTrue, reason: '$id: $file is missing');
      final (kind, text) = script.whole.containsKey(id)
          ? ('whole', script.whole[id])
          : script.parts.containsKey(id)
          ? ('part', script.parts[id])
          : ('number', clip['text']);
      expect(clip['kind'], kind, reason: id);
      expect(clip['text'], text, reason: id);
      if (kind == 'number') expect(script.numbers, contains(id));
    });
    final files = Directory(VoiceManifest.folder)
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path.replaceAll(r'\', '/'))
        .where((f) => f != VoiceManifest.path);
    expect(files.toSet().difference(listed), isEmpty, reason: 'not listed');
  });
}
