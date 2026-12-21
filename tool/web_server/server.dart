/// Web server entry point.
///
///   dart run tool/web_server/server.dart [--host 127.0.0.1] [--port 8080] [--root .]
///
/// `--root` is the directory holding `assets/` and `tool/` (the repository).
/// Put a reverse proxy (HTTPS, compression) in front of it in production.
library;

import 'dart:io';

import 'app.dart';

Future<void> main(List<String> args) async {
  final options = <String, String>{};
  for (var i = 0; i < args.length - 1; i++) {
    if (args[i].startsWith('--')) options[args[i].substring(2)] = args[++i];
  }
  final root = options['root'];
  if (root != null) Directory.current = root;

  final app = await WebApp.create();
  final server = await app.serve(
    host: options['host'] ?? '127.0.0.1',
    port: int.parse(options['port'] ?? '8080'),
  );
  stdout
      .writeln('Serveur prêt : http://${server.address.host}:${server.port}/');

  Future<void> stop(ProcessSignal _) async {
    await server.close();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen(stop);
  ProcessSignal.sigterm.watch().listen(stop);
}
