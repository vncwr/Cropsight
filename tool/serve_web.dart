import 'dart:io';

const Map<String, String> _mimeTypes = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.tflite': 'application/octet-stream',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.txt': 'text/plain; charset=utf-8',
};

Future<void> main(List<String> args) async {
  var port = 8765;
  var dirPath = 'build/web';
  for (final arg in args) {
    if (arg.startsWith('--port=')) {
      port = int.tryParse(arg.substring(7)) ?? port;
    } else if (arg.startsWith('--dir=')) {
      dirPath = arg.substring(6);
    }
  }

  final webRoot = Directory(dirPath);
  if (!webRoot.existsSync()) {
    stderr.writeln('Error: "$dirPath" not found. Run "flutter build web --release" first.');
    exit(1);
  }

  final rootAbs = webRoot.resolveSymbolicLinksSync();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('CropSight Web server listening on http://127.0.0.1:$port/');
  stdout.writeln('Press Ctrl+C to stop.');

  await for (final req in server) {
    var relPath = Uri.decodeComponent(req.uri.path);
    if (relPath == '/' || relPath.isEmpty) relPath = '/index.html';
    if (relPath.startsWith('/')) relPath = relPath.substring(1);

    var target = File('$rootAbs${Platform.pathSeparator}${relPath.replaceAll('/', Platform.pathSeparator)}');
    if (!target.existsSync()) {
      target = File('$rootAbs${Platform.pathSeparator}index.html');
    }

    final resolved = target.resolveSymbolicLinksSync();
    if (!resolved.startsWith(rootAbs)) {
      req.response.statusCode = HttpStatus.forbidden;
      await req.response.close();
      continue;
    }

    final dot = resolved.lastIndexOf('.');
    final ext = dot >= 0 ? resolved.substring(dot).toLowerCase() : '';
    req.response.headers.contentType = ContentType.parse(
      _mimeTypes[ext] ?? 'application/octet-stream',
    );
    await req.response.addStream(target.openRead());
    await req.response.close();
  }
}
