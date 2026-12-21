/// Office bodies (Lauds, Vespers) rendered to HTML from the package's exports.
/// Shared by the static site generator and the web server.
library;

import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart';

import 'markup.dart';
import 'page.dart';

String morningBody(Morning m, CelebrationContext ctx, String? ourFather) {
  final b = StringBuffer();
  final inv = m.invitatory;
  b.write(section('Invitatoire', [
    markupToHtml(liturgyLabels['invitatoryIntroduction']),
    if (inv != null) ...[
      antiphon(inv.antiphon, 'Ant.'),
      for (final (i, psalm) in (inv.psalmsData ?? []).indexed)
        i == 0
            ? psalmBlock(psalm)
            : details('Ou bien : ${escapeHtml(psalmTitle(psalm))}',
                psalmBlock(psalm)),
      antiphon(inv.antiphon, 'Ant.'),
    ],
  ]));
  b.write(_common(m, ctx, ourFather,
      canticleTitle: 'Cantique de Zacharie', canticleName: 'Benedictus'));
  return b.toString();
}

String vespersBody(Vespers v, CelebrationContext ctx, String? ourFather) {
  final lent = ctx.liturgicalTime == 'lent' || ctx.liturgicalTime == 'holyweek';
  final b = StringBuffer();
  b.write(section('Introduction', [
    markupToHtml(
        liturgyLabels[lent ? 'officeIntroductionLent' : 'officeIntroduction']),
  ]));
  b.write(_common(v, ctx, ourFather,
      canticleTitle: 'Cantique de la Vierge Marie',
      canticleName: 'Magnificat'));
  return b.toString();
}

String _common(HourPrayer o, CelebrationContext ctx, String? ourFather,
    {required String canticleTitle, required String canticleName}) {
  final b = StringBuffer();
  final hymns = o.hymn?.where((h) => h.hymnData != null).toList() ?? [];
  b.write(section('Hymne', [
    for (final (i, h) in hymns.indexed)
      i == 0
          ? hymnBlock(h.hymnData!)
          : details('Ou bien : ${escapeHtml(h.hymnData!.title)}',
              hymnBlock(h.hymnData!)),
    if (hymns.isEmpty) '<p class="missing">Pas d’hymne disponible</p>',
  ]));

  final psalms = o.psalmody ?? [];
  b.write(section('Psalmodie', [
    for (final (i, p) in psalms.indexed) ...[
      antiphon(p.antiphon, 'Ant. ${i + 1}'),
      if (p.psalmData != null)
        psalmBlock(p.psalmData!)
      else
        '<p class="missing">Psaume ${escapeHtml(p.psalm ?? '')} indisponible</p>',
      antiphon(p.antiphon, 'Ant. ${i + 1}'),
    ],
  ]));

  b.write(section('Parole de Dieu', [
    if (o.reading?.biblicalReference != null)
      '<p class="ref">${escapeHtml(o.reading!.biblicalReference!)}</p>',
    markupToHtml(o.reading?.content),
    if (o.responsory != null) ...[
      '<h3>Répons</h3>',
      markupToHtml(o.responsory),
    ],
  ]));

  final evAntiphons = [
    for (final list in (o.evangelicAntiphon ?? {}).values) ...list
  ];
  b.write(section(canticleTitle, [
    antiphon(evAntiphons, 'Ant.'),
    if (o.evangelicCanticle != null)
      psalmBlock(o.evangelicCanticle!, fallbackTitle: canticleName),
    antiphon(evAntiphons, 'Ant.'),
  ]));

  b.write(section('Intercession', [
    markupToHtml(o.intercession?.content),
    if (ourFather != null) details('Notre Père', markupToHtml(ourFather)),
  ]));

  b.write(section('Oraison', [
    for (final (i, text) in (o.oration ?? []).indexed) ...[
      if (i > 0) '<p class="rubric">ou bien :</p>',
      markupToHtml(text),
    ],
  ]));
  b.write(section('Bénédiction', [
    markupToHtml(liturgyLabels['officeBenediction']),
  ]));
  return b.toString();
}
