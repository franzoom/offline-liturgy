import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../tool/web_server/app.dart';

/// Integration test of the web server: one real server on a free port, loaded
/// once (the liturgical data takes a few seconds to load).
void main() {
  late HttpServer server;
  late HttpClient client;

  setUpAll(() async {
    server = await (await WebApp.create()).serve(port: 0);
    client = HttpClient()..autoUncompress = true;
  });

  tearDownAll(() async {
    client.close(force: true);
    await server.close(force: true);
  });

  Future<(int, String, HttpHeaders)> get(String path) async {
    final req = await client.getUrl(
        Uri(scheme: 'http', host: '127.0.0.1', port: server.port, path: path));
    req.followRedirects = false;
    final res = await req.close();
    final body =
        await res.transform(const Utf8Decoder(allowMalformed: true)).join();
    return (res.statusCode, body, res.headers);
  }

  test('healthz answers ok', () async {
    final (status, body, _) = await get('/healthz');
    expect(status, 200);
    expect(body, 'ok');
  });

  test('the home page lists the places of the picker', () async {
    final (status, body, _) = await get('/');
    expect(status, 200);
    expect(body, contains('/lyon/'));
    expect(body, contains('/switzerland/'));
  });

  test('Lauds of Christmas 2026 in Lyon', () async {
    final (status, body, headers) = await get('/lyon/2026-12-25/laudes');
    expect(status, 200);
    expect(body, contains('Nativité du Seigneur'));
    expect(body, contains('Cantique de Zacharie'));
    expect(headers.value('cache-control'), contains('max-age'));
  });

  test('Vespers are served for the same day', () async {
    final (status, body, _) = await get('/lyon/2026-12-25/vepres');
    expect(status, 200);
    expect(body, contains('Cantique de la Vierge Marie'));
  });

  test('a place without a date or office redirects', () async {
    final (status, _, headers) = await get('/lyon/2026-12-25');
    expect(status, 302);
    expect(headers.value('location'), '/lyon/2026-12-25/laudes');
    expect((await get('/lyon')).$1, 302);
  });

  test('the place chooser keeps the day and the office', () async {
    final (status, body, _) = await get('/lieux/2026-12-25/vepres');
    expect(status, 200);
    expect(body, contains('/lyon/2026-12-25/vepres'));
  });

  test('static files are served, nothing else', () async {
    expect((await get('/style.css')).$1, 200);
    expect((await get('/fonts/LibertinusSerif-Regular.woff2')).$1, 200);
    expect((await get('/pubspec.yaml')).$1, 404);
    expect((await get('/fonts/../../pubspec.yaml')).$1, 404);
  });

  test('invalid places, dates and offices are refused', () async {
    expect((await get('/inconnu/2026-12-25/laudes')).$1, 404);
    expect((await get('/lyon/2026-02-31/laudes')).$1, 404);
    expect((await get('/lyon/1800-01-01/laudes')).$1, 404);
    expect((await get('/lyon/26-12-25/laudes')).$1, 404);
    expect((await get('/lyon/2026-12-25/complies')).$1, 404);
    expect((await get('/lyon/2026-12-25/laudes/extra')).$1, 404);
  });

  test('the default celebration is the ferial day, not an optional memorial',
      () async {
    // Simple mode: no choice between celebrations, one page per office.
    final (status, body, _) = await get('/lyon/2026-12-21/laudes');
    expect(status, 200);
    expect(body, isNot(contains('Choisir l’office')));
  });
}
