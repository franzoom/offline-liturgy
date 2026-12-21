/// Web application: renders Lauds and Vespers on demand, straight from the
/// package, in the same HTML as the static site. All the liturgy is computed by
/// `offline_liturgy`; this file only routes requests and caches the results.
///
/// Routes (simple mode: the default celebration of the day only):
///   /                              place chooser (today's Lauds or Vespers)
///   /lieux/YYYY-MM-DD/laudes       place chooser, keeping the day and office
///   `/<place>`                     redirects to today's office
///   `/<place>/YYYY-MM-DD`          redirects to that day's Lauds
///   `/<place>/YYYY-MM-DD/laudes` or `/vepres`   the office
///   /healthz                       liveness probe
library;

import 'dart:io';

import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/assets/libraries/hymns_library.dart';

import '../static_site/markup.dart';
import '../static_site/office_bodies.dart';
import '../static_site/page.dart';

/// Dates outside this range are refused: each new year costs a calendar build.
const _firstYear = 1970;
const _lastYear = 2100;

/// Calendars kept per place (each one covers two liturgical years).
const _calendarsPerPlace = 4;

/// Rendered pages kept in memory.
const _pageCacheSize = 1500;

class WebApp {
  WebApp._(
      this._data, this._loader, this._ourFather, this._places, this._assets);

  final LiturgyData _data;
  final FileSystemDataLoader _loader;
  final String? _ourFather;

  /// Places the picker of the app offers, in picker order: (id, depth).
  final List<(String id, int depth, String name)> _places;
  final Map<String, _Asset> _assets;

  final _calendars = <String, List<Calendar>>{};
  final _pages = <String, Future<String?>>{};

  /// Loads the liturgical data once; run from the directory holding `assets/`
  /// and `tool/`.
  static Future<WebApp> create() async {
    final data = await LiturgyData.load();
    final loader = FileSystemDataLoader();
    final ourFather = await hymnsLibrary.get('notre-pere', loader);
    final places = <(String, int, String)>[];
    void walk(List<LocationNode> nodes, int depth) {
      for (final node in nodes) {
        places.add((node.location.id, depth, node.location.frenchName));
        walk(node.children, depth + 1);
      }
    }

    walk(data.locationTree, 0);
    return WebApp._(data, loader, ourFather?.content, places, _loadAssets());
  }

  /// Starts listening; the returned server's `port` is the bound port.
  Future<HttpServer> serve({String host = '127.0.0.1', int port = 8080}) async {
    final server = await HttpServer.bind(host, port);
    server.listen(_handle);
    return server;
  }

  Future<void> _handle(HttpRequest req) async {
    try {
      if (req.method != 'GET' && req.method != 'HEAD') {
        return await _send(req, 405, 'Méthode non autorisée', text: true);
      }
      final segments = [
        for (final s in req.uri.pathSegments)
          if (s.isNotEmpty) s
      ];
      await _route(req, segments);
    } catch (e, st) {
      stderr.writeln('${DateTime.now().toIso8601String()} ${req.uri}: $e\n$st');
      try {
        await _sendPage(req, 500, _errorPage('Erreur interne du serveur.'));
      } catch (_) {}
    }
  }

  Future<void> _route(HttpRequest req, List<String> s) async {
    if (s.isEmpty) {
      final today = _parisToday();
      return _sendPage(
          req, 200, _chooserPage(today, _defaultOffice(), root: true));
    }
    if (s.length == 1 && s[0] == 'healthz') {
      return _send(req, 200, 'ok', text: true, cache: false);
    }
    final asset = _assets[s.join('/')];
    if (asset != null) return _sendAsset(req, asset);

    if (s[0] == 'lieux' && s.length == 3) {
      final date = _parseDate(s[1]);
      final office = _parseOffice(s[2]);
      if (date == null || office == null) return _notFound(req);
      return _sendPage(req, 200, _chooserPage(date, office));
    }

    final place = s[0];
    if (!_places.any((p) => p.$1 == place)) return _notFound(req);
    if (s.length == 1) {
      return _redirect(
          req, '/$place/${isoDate(_parisToday())}/${_defaultOffice().slug}');
    }
    final date = _parseDate(s[1]);
    if (date == null) return _notFound(req);
    if (s.length == 2) return _redirect(req, '/$place/${isoDate(date)}/laudes');
    final office = _parseOffice(s[2]);
    if (s.length != 3 || office == null) return _notFound(req);

    final html = await _office(place, date, office);
    if (html == null) return _notFound(req);
    return _sendPage(req, 200, html);
  }

  // ---- rendering ----------------------------------------------------------

  /// The office page, cached. Null when the day has no such office.
  Future<String?> _office(String place, DateTime date, OfficeKind office) {
    final key = '$place/${isoDate(date)}/${office.slug}';
    final cached = _pages.remove(key);
    if (cached != null) {
      _pages[key] = cached; // most recently used goes last
      return cached;
    }
    final future = _render(place, date, office);
    _pages[key] = future;
    // A failed render must not be cached.
    future.catchError((Object _) {
      _pages.remove(key);
      return null;
    });
    while (_pages.length > _pageCacheSize) {
      _pages.remove(_pages.keys.first);
    }
    return future;
  }

  Future<String?> _render(
      String place, DateTime date, OfficeKind office) async {
    final calendar = _calendarFor(place, date);
    final celebrations = switch (office) {
      OfficeKind.laudes => await morningDetection(calendar, date, _loader),
      OfficeKind.vepres => await vespersDetection(calendar, date, _loader),
    };
    // Simple mode: the default celebration only (the first, already sorted by
    // precedence), without the choice between memorials.
    final ctx = celebrations.values.firstOrNull;
    if (ctx == null) return null;

    final String body;
    switch (office) {
      case OfficeKind.laudes:
        body = morningBody(await morningExport(ctx), ctx, _ourFather);
      case OfficeKind.vepres:
        body = vespersBody(await vespersExport(ctx), ctx, _ourFather);
    }
    final site = SiteContext(
      date: date,
      first: DateTime(_firstYear),
      last: DateTime(_lastYear, 12, 31),
      locationName: _data.locationData[place]?.frenchName ?? place,
      assetRoot: '/',
      homeHref: '/',
      dayHref: (d, o) => '/$place/${isoDate(d)}/${o.slug}',
      officeHref: (o) => '/$place/${isoDate(date)}/${o.slug}',
      locationHref: '/lieux/${isoDate(date)}/${office.slug}',
    );
    return officePage(site,
        office: office, ctx: ctx, variants: const [], current: 0, body: body);
  }

  /// A calendar of [place] containing [date], built on demand.
  Calendar _calendarFor(String place, DateTime date) {
    final list = _calendars.putIfAbsent(place, () => []);
    for (final c in list) {
      if (c.getDayContent(date) != null) return c;
    }
    final calendar = getCalendar(Calendar(), date, place, _data);
    list.insert(0, calendar);
    if (list.length > _calendarsPerPlace) list.removeLast();
    return calendar;
  }

  String _chooserPage(DateTime date, OfficeKind office, {bool root = false}) {
    final items = StringBuffer('<ul class="places">\n');
    var depth = 0;
    for (final (id, d, name) in _places) {
      while (depth < d) {
        items.write('<ul>');
        depth++;
      }
      while (depth > d) {
        items.write('</ul>');
        depth--;
      }
      items.write('<li><a href="/$id/${isoDate(date)}/${office.slug}">'
          '${escapeHtml(name)}</a></li>\n');
    }
    while (depth-- > 0) {
      items.write('</ul>');
    }
    items.write('</ul>');
    return simplePage(
      title: 'Liturgie des Heures – choisir un lieu',
      root: '/',
      header: '<a class="home" href="/">Liturgie des Heures</a>'
          '<nav class="date"><span>Choisir un lieu</span></nav>',
      body: '<article class="office"><section><h2>Lieu</h2>\n$items</section>'
          '</article>',
    );
  }

  String _errorPage(String message) => simplePage(
        title: 'Liturgie des Heures',
        root: '/',
        header: '<a class="home" href="/">Liturgie des Heures</a>',
        body: '<article class="office"><p class="error">'
            '${escapeHtml(message)}</p>'
            '<p><a href="/">Choisir un lieu</a></p></article>',
      );

  // ---- parsing ------------------------------------------------------------

  /// A strict `YYYY-MM-DD` within the supported years, else null.
  DateTime? _parseDate(String text) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) return null;
    final d = DateTime.tryParse(text);
    if (d == null || isoDate(d) != text) return null; // e.g. 2026-02-31
    if (d.year < _firstYear || d.year > _lastYear) return null;
    return DateTime(d.year, d.month, d.day);
  }

  OfficeKind? _parseOffice(String slug) {
    for (final o in OfficeKind.values) {
      if (o.slug == slug) return o;
    }
    return null;
  }

  OfficeKind _defaultOffice() =>
      _parisNow().hour < 15 ? OfficeKind.laudes : OfficeKind.vepres;

  // ---- responses ----------------------------------------------------------

  Future<void> _notFound(HttpRequest req) =>
      _sendPage(req, 404, _errorPage('Page introuvable.'));

  Future<void> _redirect(HttpRequest req, String to) async {
    req.response
      ..statusCode = HttpStatus.found
      ..headers.set(HttpHeaders.locationHeader, to)
      ..headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
    await req.response.close();
  }

  Future<void> _sendPage(HttpRequest req, int status, String html) =>
      _send(req, status, html, cache: status == 200 && req.uri.path != '/');

  Future<void> _send(HttpRequest req, int status, String body,
      {bool text = false, bool cache = true}) async {
    final res = req.response
      ..statusCode = status
      ..headers.contentType =
          text ? ContentType.text : ContentType.html // utf-8 by default
      ..headers.set('X-Content-Type-Options', 'nosniff')
      ..headers.set('Referrer-Policy', 'same-origin')
      ..headers.set(HttpHeaders.cacheControlHeader,
          cache ? 'public, max-age=3600' : 'no-cache');
    if (req.method != 'HEAD') res.write(body);
    await res.close();
  }

  Future<void> _sendAsset(HttpRequest req, _Asset a) async {
    final res = req.response
      ..statusCode = 200
      ..headers.contentType = a.type
      ..headers.set('X-Content-Type-Options', 'nosniff')
      ..headers.set(HttpHeaders.cacheControlHeader, 'public, max-age=86400');
    if (req.method != 'HEAD') res.add(a.bytes);
    await res.close();
  }
}

// ---- static files -----------------------------------------------------------

class _Asset {
  const _Asset(this.bytes, this.type);
  final List<int> bytes;
  final ContentType type;
}

/// `tool/static_site/web` (CSS and fonts) read once, served from memory: only
/// these exact paths are reachable, nothing is resolved on the disk per request.
Map<String, _Asset> _loadAssets() {
  final src = Directory('tool/static_site/web');
  final assets = <String, _Asset>{};
  for (final entity in src.listSync(recursive: true)) {
    if (entity is! File) continue;
    final rel = entity.path
        .substring(src.path.length + 1)
        .replaceAll(Platform.pathSeparator, '/');
    final type = switch (rel.split('.').last) {
      'css' => ContentType('text', 'css', charset: 'utf-8'),
      'woff2' => ContentType('font', 'woff2'),
      'txt' => ContentType.text,
      _ => null,
    };
    if (type != null) assets[rel] = _Asset(entity.readAsBytesSync(), type);
  }
  return assets;
}

// ---- Paris time -------------------------------------------------------------

/// Now in France: CET (UTC+1), or CEST (UTC+2) from the last Sunday of March
/// to the last Sunday of October, both at 01:00 UTC. The server's own time zone
/// is not relied upon.
DateTime _parisNow() {
  final utc = DateTime.now().toUtc();
  DateTime changeover(int month) {
    final last = DateTime.utc(utc.year, month + 1, 0);
    final sunday = last.subtract(Duration(days: last.weekday % 7));
    return DateTime.utc(sunday.year, sunday.month, sunday.day, 1);
  }

  final summer = !utc.isBefore(changeover(3)) && utc.isBefore(changeover(10));
  return utc.add(Duration(hours: summer ? 2 : 1));
}

DateTime _parisToday() {
  final p = _parisNow();
  return DateTime(p.year, p.month, p.day);
}
