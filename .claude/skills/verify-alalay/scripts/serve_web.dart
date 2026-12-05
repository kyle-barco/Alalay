// Serves build/web for the verify-alalay web lane.
// Usage: dart .claude/skills/verify-alalay/scripts/serve_web.dart [port] [dir]
// Port 0 (the default) lets the OS pick a free port, so every run gets a new
// browser origin and therefore a new, empty IndexedDB database.
// Prints "SERVING http://127.0.0.1:<port> pid=<pid> ..." when ready.
// Binds 127.0.0.1 only.
import 'dart:io';

const _types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.css': 'text/css',
};

Future<void> main(List<String> args) async {
  final port = int.parse(args.isNotEmpty ? args[0] : '0');
  final root = Directory(args.length > 1 ? args[1] : 'build/web').absolute;
  if (!File('${root.path}/index.html').existsSync()) {
    stderr.writeln('No index.html in ${root.path}; run flutter build web.');
    exit(2);
  }
  // Fails loudly if a fixed port is taken: never share another run's server.
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  final url = 'http://127.0.0.1:${server.port}';
  stdout.writeln('SERVING $url pid=$pid root=${root.path}');
  await for (final req in server) {
    var path = Uri.decodeComponent(req.uri.path);
    if (path == '/' || path.isEmpty) path = '/index.html';
    final file = File('${root.path}$path');
    if (path == '/__doctor') {
      final built = File('${root.path}/main.dart.js').lastModifiedSync();
      req.response
        ..headers.contentType = ContentType.json
        ..write(
          '{"app":"alalay-web","pid":$pid,"url":"$url",'
          '"built":"${built.toIso8601String()}"}',
        );
    } else if (!path.contains('..') && file.existsSync()) {
      final dot = path.lastIndexOf('.');
      final ext = dot < 0 ? '' : path.substring(dot);
      final type = _types[ext] ?? 'application/octet-stream';
      req.response.headers.set('content-type', type);
      req.response.headers.set('cache-control', 'no-store');
      await req.response.addStream(file.openRead());
    } else {
      req.response.statusCode = HttpStatus.notFound;
    }
    await req.response.close();
  }
}
