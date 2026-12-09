import 'dart:convert';
import 'dart:io';

import 'package:alalay/services/ai/gemini_client.dart';
import 'package:alalay/services/ai/local_llm_service.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeEngine implements LocalEngine {
  bool installedNow = true;
  String? path;
  String answer = 'Magandang araw po. Mabuti po ako.';
  Duration delay = Duration.zero;
  bool throwOnGenerate = false;
  int uninstalls = 0;
  List<GeminiTurn>? lastTurns;

  @override
  Future<bool> isInstalled() async => installedNow;

  @override
  Future<String?> install(
    String url,
    void Function(double progress) onProgress,
  ) async {
    onProgress(1);
    installedNow = true;
    return path;
  }

  @override
  void cancelInstall() {}

  @override
  Future<void> uninstall() async {
    uninstalls++;
    installedNow = false;
  }

  @override
  Future<String> generate({
    required String system,
    required List<GeminiTurn> turns,
  }) async {
    lastTurns = turns;
    if (throwOnGenerate) throw StateError('native failure');
    await Future<void>.delayed(delay);
    return answer;
  }
}

void main() {
  late Directory dir;
  late File model;
  late String goodSha;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('local_llm_test');
    model = File('${dir.path}/model.litertlm')
      ..writeAsBytesSync(utf8.encode('fake model bytes'));
    goodSha = sha256.convert(utf8.encode('fake model bytes')).toString();
  });

  tearDown(() => dir.delete(recursive: true));

  EdgeAiLocalLlmService service(
    _FakeEngine e, {
    String url = 'https://example.com/m.litertlm',
    String? sha,
    int expectedBytes = 0,
    Duration timeout = const Duration(milliseconds: 200),
  }) => EdgeAiLocalLlmService(
    e,
    url: url,
    sha256Hex: sha ?? goodSha,
    expectedBytes: expectedBytes,
    timeout: timeout,
  );

  group('download', () {
    test('keeps the model when the checksum matches', () async {
      final e = _FakeEngine()..path = model.path;
      final progress = <double>[];
      expect(await service(e).download(onProgress: progress.add), isTrue);
      expect(e.uninstalls, 0);
      expect(progress, [1.0]);
    });

    test('accepts an upper-case checksum', () async {
      final e = _FakeEngine()..path = model.path;
      expect(await service(e, sha: goodSha.toUpperCase()).download(), isTrue);
    });

    test('a wrong checksum removes the model', () async {
      final e = _FakeEngine()..path = model.path;
      expect(await service(e, sha: 'a' * 64).download(), isFalse);
      expect(e.uninstalls, 1);
      expect(e.installedNow, isFalse);
    });

    test('an engine failure removes the model and returns false', () async {
      final e = _FakeEngine()..path = '${dir.path}/missing.litertlm';
      expect(await service(e).download(), isFalse);
      expect(e.uninstalls, 1);
    });

    test('rejects non-HTTPS URLs before downloading', () async {
      final e = _FakeEngine()..path = model.path;
      expect(
        await service(e, url: 'http://example.com/m.litertlm').download(),
        isFalse,
      );
      expect(e.uninstalls, 0);
    });

    test('removes the model when expectedBytes does not match', () async {
      final e = _FakeEngine()..path = model.path;
      expect(await service(e, expectedBytes: 999999).download(), isFalse);
      expect(e.uninstalls, 1);
    });

    test('without a checksum there is nothing to download', () async {
      final e = _FakeEngine()..path = model.path;
      final s = service(e, sha: '');
      expect(s.available, isFalse);
      expect(await s.download(), isFalse);
    });

    test('without a URL there is nothing to download', () async {
      final s = service(_FakeEngine(), url: '');
      expect(s.available, isFalse);
      expect(await s.installed(), isFalse);
    });
  });

  group('reply', () {
    test(
      'returns the checked answer and sends history then question',
      () async {
        final e = _FakeEngine();
        final answer = await service(e).reply(
          'Kumusta ka?',
          history: const [GeminiTurn(fromUser: true, text: 'Hello')],
        );
        expect(answer, 'Magandang araw po. Mabuti po ako.');
        expect(e.lastTurns!.map((t) => t.text), ['Hello', 'Kumusta ka?']);
        expect(e.lastTurns!.last.fromUser, isTrue);
      },
    );

    test('null when the model is not installed', () async {
      final e = _FakeEngine()..installedNow = false;
      expect(await service(e).reply('Hello'), isNull);
      expect(e.lastTurns, isNull);
    });

    test('null when the engine throws', () async {
      final e = _FakeEngine()..throwOnGenerate = true;
      expect(await service(e).reply('Hello'), isNull);
    });

    test('null when the model is slower than the timeout', () async {
      final e = _FakeEngine()..delay = const Duration(seconds: 1);
      expect(await service(e).reply('Hello'), isNull);
    });

    test('null when the answer has no "po"', () async {
      final e = _FakeEngine()..answer = 'Mabuti naman.';
      expect(await service(e).reply('Hello'), isNull);
    });

    test('null when the answer names a dose', () async {
      final e = _FakeEngine()..answer = 'Uminom po ng 500 mg ngayon.';
      expect(await service(e).reply('Hello'), isNull);
    });
  });
}
