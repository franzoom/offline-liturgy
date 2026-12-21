/// Static site prototype: renders Lauds and Vespers for a range of days into
/// plain HTML pages, styled after aelf-flutter.
///
///   dart run tool/static_site/build_site.dart \
///       [--location lyon] [--from 2026-12-01] [--days 31] [--out build/site]
library;

import 'dart:io';

import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/assets/libraries/hymns_library.dart';

import 'markup.dart';
import 'office_bodies.dart';
import 'page.dart';

Future<void> main(List<String> args) async {
  final options = _parseArgs(args);
  final location = options['location'] ?? 'lyon';
  final now = DateTime.now();
  final from = options['from'] != null
      ? DateTime.parse(options['from']!)
      : DateTime(now.year, now.month, now.day);
  final days = int.parse(options['days'] ?? '31');
  final out = Directory(options['out'] ?? 'build/site');

  final data = await LiturgyData.load();
  final loader = FileSystemDataLoader();
  final locationName = data.locationData[location]?.frenchName ?? location;
  final ourFather = await hymnsLibrary.get('notre-pere', loader);

  out.createSync(recursive: true);
  _copyStatic(out);

  var calendar = getCalendar(Calendar(), from, location, data);
  final dates = [for (var i = 0; i < days; i++) from.shift(i)];
  final summaries = <DaySummary>[];

  for (final date in dates) {
    if (calendar.getDayContent(date) == null) {
      calendar = getCalendar(Calendar(), date, location, data);
    }
    final site = SiteContext(
      date: date,
      first: dates.first,
      last: dates.last,
      locationName: locationName,
    );
    final dir = Directory('${out.path}/${isoDate(date)}')
      ..createSync(recursive: true);

    final mornings = await morningDetection(calendar, date, loader);
    final vespers = await vespersDetection(calendar, date, loader);

    final morningPages = await _writeOffice(
      dir,
      site,
      office: OfficeKind.laudes,
      celebrations: mornings,
      body: (ctx) async =>
          morningBody(await morningExport(ctx), ctx, ourFather?.content),
    );
    final vespersPages = await _writeOffice(
      dir,
      site,
      office: OfficeKind.vepres,
      celebrations: vespers,
      body: (ctx) async =>
          vespersBody(await vespersExport(ctx), ctx, ourFather?.content),
    );
    final main = mornings.values.firstOrNull;
    summaries.add(DaySummary(
      date: date,
      title: main?.celebrationTitle ?? '',
      label: main?.celebrationDisplayLabel ?? '',
      color: main?.liturgicalColor,
      morningPages: morningPages,
      vespersPages: vespersPages,
    ));
    stdout.writeln('${isoDate(date)}  ${main?.celebrationTitle}');
  }

  File('${out.path}/index.html')
      .writeAsStringSync(indexPage(summaries, locationName));
  stdout.writeln('${summaries.length} jours écrits dans ${out.path}');
}

/// Writes one page per possible celebration of [office]; returns the file
/// names with their titles, the default celebration first.
Future<List<(String, String)>> _writeOffice(
  Directory dir,
  SiteContext site, {
  required OfficeKind office,
  required Map<String, CelebrationContext> celebrations,
  required Future<String> Function(CelebrationContext) body,
}) async {
  final pages = <(String, String)>[];
  final used = <String>{};
  for (final (i, ctx) in celebrations.values.indexed) {
    var name = i == 0
        ? office.file
        : '${office.slug}-${slugify(ctx.celebrationTitle ?? ctx.celebrationCode)}.html';
    while (!used.add(name)) {
      name = name.replaceFirst('.html', '-${i + 1}.html');
    }
    pages.add((name, celebrationHeading(ctx)));
  }
  for (final (i, ctx) in celebrations.values.indexed) {
    String content;
    try {
      content = await body(ctx);
    } catch (e) {
      content = '<p class="error">Erreur de chargement de l’office : '
          '${escapeHtml('$e')}</p>';
    }
    File('${dir.path}/${pages[i].$1}').writeAsStringSync(officePage(
      site,
      office: office,
      ctx: ctx,
      variants: pages,
      current: i,
      body: content,
    ));
  }
  return pages;
}

void _copyStatic(Directory out) {
  final src = Directory('tool/static_site/web');
  for (final entity in src.listSync(recursive: true)) {
    if (entity is! File) continue;
    final rel = entity.path.substring(src.path.length + 1);
    final target = File('${out.path}/$rel');
    target.parent.createSync(recursive: true);
    entity.copySync(target.path);
  }
}

Map<String, String> _parseArgs(List<String> args) {
  final map = <String, String>{};
  for (var i = 0; i < args.length - 1; i++) {
    if (args[i].startsWith('--')) map[args[i].substring(2)] = args[++i];
  }
  return map;
}
