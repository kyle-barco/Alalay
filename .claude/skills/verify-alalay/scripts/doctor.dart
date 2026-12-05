// Read-only health check for the verify-alalay web lane.
// Usage: dart .claude/skills/verify-alalay/scripts/doctor.dart <port> [pid]
// Exit 0 = worth driving. Each line is OK / WARN / FAIL.
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  var failed = false;
  void report(String level, String msg) {
    stdout.writeln('$level  $msg');
    if (level == 'FAIL') failed = true;
  }

  final bundle = File('build/web/main.dart.js');
  if (!bundle.existsSync()) {
    report(
      'FAIL',
      'build/web/main.dart.js missing: flutter build web --release',
    );
    exit(1);
  }

  // Stale build: any Dart source or pubspec newer than the bundle.
  final built = bundle.lastModifiedSync();
  final sources = [
    ...Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart')),
    File('pubspec.yaml'),
  ];
  final newer = sources.where((f) => f.lastModifiedSync().isAfter(built));
  if (newer.isEmpty) {
    report('OK', 'build/web is newer than lib/ and pubspec.yaml ($built)');
  } else {
    report(
      'FAIL',
      'stale build: ${newer.length} file(s) newer, e.g. '
          '${newer.first.path}. Rebuild, then restart the server.',
    );
  }

  // A compiled-in Gemini key makes Lai answers non-deterministic.
  final js = bundle.readAsStringSync();
  if (RegExp(r'AIza[0-9A-Za-z_\-]{35}').hasMatch(js)) {
    report(
      'WARN',
      'a Gemini key is compiled in: online AI answers vary. '
          'Rebuild without --dart-define-from-file for rules-only proofs.',
    );
  } else {
    report('OK', 'no Gemini key in the bundle (offline rules only)');
  }

  if (args.isEmpty) {
    report('WARN', 'no port given: server not checked');
  } else {
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 3);
      final req = await client.getUrl(
        Uri.parse('http://127.0.0.1:${args[0]}/__doctor'),
      );
      final res = await req.close();
      final body = jsonDecode(await res.transform(utf8.decoder).join()) as Map;
      client.close();
      if (body['app'] != 'alalay-web') {
        report('FAIL', 'port ${args[0]} is not a verify-alalay server');
      } else if (args.length > 1 && '${body['pid']}' != args[1]) {
        report(
          'FAIL',
          'port ${args[0]} is owned by pid ${body['pid']}, '
              'not ${args[1]}: another run\'s server. Do not drive it.',
        );
      } else {
        report(
          'OK',
          'serving ${body['url']} pid=${body['pid']} '
              'built=${body['built']}',
        );
      }
    } catch (e) {
      report('FAIL', 'no server on port ${args[0]}: $e');
    }
  }
  exit(failed ? 1 : 0);
}
