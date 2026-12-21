/// HTML templates of the static site prototype.
library;

import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart';
import 'package:offline_liturgy/classes/hymns_class.dart';
import 'package:offline_liturgy/classes/psalms_class.dart';

import 'markup.dart';

enum OfficeKind {
  laudes('Laudes', 'laudes'),
  vepres('Vêpres', 'vepres');

  const OfficeKind(this.label, this.slug);
  final String label;
  final String slug;
  String get file => '$slug.html';
}

class SiteContext {
  const SiteContext({
    required this.date,
    required this.first,
    required this.last,
    required this.locationName,
    this.assetRoot = '../',
    this.homeHref = '../index.html',
    this.dayHref,
    this.officeHref,
    this.locationHref,
  });
  final DateTime date;
  final DateTime first;
  final DateTime last;
  final String locationName;

  /// Prefix of `style.css` and the fonts.
  final String assetRoot;
  final String homeHref;

  /// Link to another day / another office of the same day. When null, the
  /// static site's relative file layout is used.
  final String Function(DateTime day, OfficeKind office)? dayHref;
  final String Function(OfficeKind office)? officeHref;

  /// Link to the place chooser; no link when null.
  final String? locationHref;
}

class DaySummary {
  const DaySummary({
    required this.date,
    required this.title,
    required this.label,
    required this.color,
    required this.morningPages,
    required this.vespersPages,
  });
  final DateTime date;
  final String title;
  final String label;
  final String? color;
  final List<(String, String)> morningPages;
  final List<(String, String)> vespersPages;
}

const _months = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', //
  'août', 'septembre', 'octobre', 'novembre', 'décembre',
];
const _weekdays = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];

String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String frenchDate(DateTime d, {bool year = true}) =>
    '${_weekdays[d.weekday - 1]} ${d.day == 1 ? '1er' : d.day} ${_months[d.month - 1]}${year ? ' ${d.year}' : ''}';

String slugify(String text) {
  const accents = {
    'à': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', //
    'ë': 'e', 'î': 'i', 'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'û': 'u',
    'ü': 'u', 'œ': 'oe', 'æ': 'ae',
  };
  final lower = text.toLowerCase().split('').map((c) => accents[c] ?? c).join();
  return lower
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
}

String celebrationHeading(CelebrationContext ctx) {
  final title = ctx.celebrationTitle ?? ctx.celebrationCode;
  return switch (ctx.celebrationType) {
    'vespers1' => 'Premières Vêpres : $title',
    _ => title,
  };
}

String section(String title, List<String> parts) {
  final content = parts.where((p) => p.isNotEmpty).join('\n');
  if (content.isEmpty) return '';
  return '<section id="${slugify(title)}"><h2>${escapeHtml(title)}</h2>\n'
      '$content</section>\n';
}

String details(String summaryHtml, String content) =>
    '<details><summary>$summaryHtml</summary>$content</details>';

String antiphon(List<String>? antiphons, String label) {
  if (antiphons == null || antiphons.isEmpty) return '';
  final items = [
    for (final (i, a) in antiphons.indexed)
      '${i > 0 ? '<span class="rubric">ou bien : </span>' : ''}${inlineMarkup(a)}'
  ];
  final index = RegExp(r'\d+$').firstMatch(label)?.group(0);
  return '<p class="antiphon"><span class="ant">$antiphonGlyph'
      '${index != null ? '<sub>$index</sub>' : ''}</span> '
      '${items.join('<br>')}</p>';
}

String psalmTitle(Psalm p) => p.title ?? p.shortReference ?? '';

String psalmBlock(Psalm p, {String? fallbackTitle}) {
  final title = p.title ?? fallbackTitle;
  return '<div class="psalm">'
      '${title != null ? '<h3>${escapeHtml(title)}</h3>' : ''}'
      '${p.subtitle != null ? '<p class="subtitle">${inlineMarkup(p.subtitle)}</p>' : ''}'
      '${p.biblicalReference != null ? '<p class="ref">${escapeHtml(p.biblicalReference!)}</p>' : ''}'
      '${p.commentary != null ? '<p class="commentary">${inlineMarkup(p.commentary)}</p>' : ''}'
      '<div class="text psalm-text">${markupToHtml(p.content, psalm: true)}</div>'
      '</div>';
}

String hymnBlock(Hymns h) => '<div class="hymn">'
    '<h3>${escapeHtml(h.title)}</h3>'
    '<div class="text">${markupToHtml(h.content)}</div>'
    '${h.author != null ? '<p class="author">${escapeHtml(h.author!)}</p>' : ''}'
    '</div>';

String _colorClass(String? color) => switch (color?.toLowerCase()) {
      'white' => 'white',
      'green' => 'green',
      'red' => 'red',
      'purple' || 'violet' => 'purple',
      'pink' || 'rose' => 'pink',
      'black' => 'black',
      _ => 'none',
    };

String _shell({
  required String title,
  required String root,
  required String header,
  required String body,
}) =>
    '''<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escapeHtml(title)}</title>
<link rel="stylesheet" href="${root}style.css">
</head>
<body>
<header class="bar">$header</header>
<main>
$body
</main>
<footer>Textes liturgiques : AELF. Généré par offline_liturgy.</footer>
</body>
</html>
''';

String officePage(
  SiteContext site, {
  required OfficeKind office,
  required CelebrationContext ctx,
  required List<(String, String)> variants,
  required int current,
  required String body,
}) {
  final date = site.date;
  final prev = date.shift(-1);
  final next = date.shift(1);
  String dayLink(DateTime d, String text, String cls) => d
              .isBefore(site.first) ||
          d.isAfter(site.last)
      ? '<span class="$cls disabled">$text</span>'
      : '<a class="$cls" href="${site.dayHref?.call(d, office) ?? '../${isoDate(d)}/${office.file}'}">$text</a>';
  final tabs = [
    for (final o in OfficeKind.values)
      o == office
          ? '<span class="tab current">${o.label}</span>'
          : '<a class="tab" href="${site.officeHref?.call(o) ?? o.file}">${o.label}</a>'
  ].join();
  final place = site.locationHref == null
      ? ''
      : '<a class="tab" href="${site.locationHref}">Lieu</a>';
  final header = '''
<a class="home" href="${site.homeHref}">Liturgie des Heures</a>
<nav class="date">${dayLink(prev, '‹', 'arrow')}<span>${frenchDate(date)}</span>${dayLink(next, '›', 'arrow')}</nav>
<nav class="tabs">$tabs$place</nav>''';

  final time = liturgicalTimeLabels[ctx.liturgicalTime];
  final week = ctx.breviaryWeek;
  final choices = variants.length < 2
      ? ''
      : '<nav class="choices"><span class="rubric">Choisir l’office :</span><ul>${[
          for (final (i, (file, label)) in variants.indexed)
            i == current
                ? '<li class="current">${inlineMarkup(label)}</li>'
                : '<li><a href="$file">${inlineMarkup(label)}</a></li>'
        ].join()}</ul></nav>';
  final intro = '''
<div class="celebration">
<span class="color ${_colorClass(ctx.liturgicalColor)}" title="${escapeHtml(ctx.liturgicalColor ?? '')}"></span>
<div>
<h1>${inlineMarkup(celebrationHeading(ctx))}</h1>
<p class="meta">${escapeHtml([
    if (ctx.celebrationDisplayLabel.isNotEmpty) ctx.celebrationDisplayLabel,
    if (time != null) time,
    if (week != null)
      'semaine ${['I', 'II', 'III', 'IV'][(week - 1) % 4]} du psautier',
    site.locationName,
  ].join(' · '))}</p>
</div>
</div>
$choices''';
  return _shell(
    title:
        '${office.label} – ${plainText(celebrationHeading(ctx))} – ${frenchDate(date)}',
    root: site.assetRoot,
    header: header,
    body: '$intro\n<article class="office">\n$body</article>',
  );
}

String indexPage(List<DaySummary> days, String locationName) {
  String links(List<(String, String)> pages, OfficeKind office, DateTime d) =>
      pages.isEmpty
          ? ''
          : '<a href="${isoDate(d)}/${pages.first.$1}">${office.label}</a>';
  final rows = [
    for (final d in days)
      '<li id="d${isoDate(d.date)}"><span class="color ${_colorClass(d.color)}"></span>'
          '<span class="day">${frenchDate(d.date, year: false)}</span>'
          '<span class="feast">${inlineMarkup(d.title)}'
          '${d.label.isNotEmpty ? ' <small>${escapeHtml(d.label)}</small>' : ''}</span>'
          '<span class="offices">${links(d.morningPages, OfficeKind.laudes, d.date)}'
          '${links(d.vespersPages, OfficeKind.vepres, d.date)}</span></li>'
  ].join('\n');
  return _shell(
    title: 'Liturgie des Heures – $locationName',
    root: '',
    header: '<span class="home">Liturgie des Heures</span>'
        '<nav class="date"><span>${escapeHtml(locationName)}</span></nav>'
        '<nav class="tabs"><a class="tab" id="today" href="#">Aujourd’hui</a></nav>',
    body: '<ul class="days">\n$rows\n</ul>\n'
        '<script>(function(){var d=new Date(),p=function(n){return String(n).padStart(2,"0")};'
        'var id="d"+d.getFullYear()+"-"+p(d.getMonth()+1)+"-"+p(d.getDate());'
        'var li=document.getElementById(id),a=document.getElementById("today");'
        'if(li){li.classList.add("today");a.href=li.querySelector(".offices a").getAttribute("href");}'
        'else{a.remove();}})();</script>',
  );
}

/// A bare page in the site's shell (header + body), for pages that are neither
/// an office nor the static site's index.
String simplePage({
  required String title,
  required String root,
  required String header,
  required String body,
}) =>
    _shell(title: title, root: root, header: header, body: body);
