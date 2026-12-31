import '../../tools/oration_conclusion.dart';
import '../../classes/compline_class.dart';
import '../../tools/data_loader.dart';
import '../../tools/resolve_office_content.dart';
import '../../tools/paschal_antiphon.dart';
import '../../assets/libraries/psalms_library.dart';
import '../../assets/libraries/hymns_library.dart';
import 'compline_extract.dart';

/// Hydrates a SINGLE chosen ComplineDefinition into a full Compline object with text.
/// This is called AFTER the user has picked a specific Compline option.
Future<Compline> complineExport(ComplineDefinition choice) async {
  final dataLoader = choice.dataLoader;

  // 1. Get the text structure from YAML files
  final compline = await _complineText(choice, dataLoader);

  // 2. Hydrate dynamic content (psalms, hymns, Marian hymns)
  await resolveOfficeContent(
    psalmody: compline.psalmody,
    hymns: [...?compline.hymns, ...?compline.marialHymnRef],
    dataLoader: dataLoader,
    showImprecatoryVerses: choice.showImprecatoryVerses,
  );

  // 3. Assign the evangelic canticle (Nunc Dimittis), with its Latin and
  // Greek text, and the Confiteor — both fixed texts, not part of any
  // ferial/proper/common layer above
  final (nuncDimittis, latinNuncDimittis, greekNuncDimittis, confiteor) =
      await (
    psalmsLibrary.get('NT_3', dataLoader),
    latinCanticlesLibrary.get('NT_3', dataLoader),
    greekCanticlesLibrary.get('NT_3', dataLoader),
    hymnsLibrary.get('confiteor', dataLoader),
  ).wait;
  compline.evangelicCanticle =
      nuncDimittis?.withLatin(latinNuncDimittis).withGreek(greekNuncDimittis);
  compline.confiteor = confiteor;

  // 4. Apply paschal alléluia to psalm antiphons and evangelic antiphon
  applyPaschalToPsalmody(compline.psalmody, choice.liturgicalTime);
  compline.evangelicAntiphon = applyPaschalToAntiphonMap(
      compline.evangelicAntiphon, choice.liturgicalTime);

  compline.oration =
      resolveOrationConclusions(compline.oration, OrationLength.short);

  return compline;
}

// --- TEXT RESOLUTION LOGIC ---

const String _base = 'calendar_data/complines';

/// Loads and merges the correct YAML files for the given ComplineDefinition.
Future<Compline> _complineText(
    ComplineDefinition def, DataLoader dataLoader) async {
  final String day = def.dayOfCompline;
  final String time = def.liturgicalTime.toLowerCase();
  final String ct = def.celebrationType.toLowerCase();

  // Layer 3: solemnity/time override
  final (String? overridePath, String overrideDay) = switch (ct) {
    'holy_thursday' || 'holy_friday' || 'holy_saturday' => (
        '$_base/lent.yaml',
        ct
      ),
    'solemnity' || 'solemnityeve' => switch (time) {
        'paschaloctave' || 'paschaltime' => (
            '$_base/solemnity_paschal.yaml',
            day
          ),
        'lent' => ('$_base/solemnity_lent.yaml', day),
        'advent' || 'christmas' || 'christmasoctave' => (
            '$_base/solemnity_advent_christmas.yaml',
            day
          ),
        _ => ('$_base/solemnity_ot.yaml', day),
      },
    _ => switch (time) {
        'paschaloctave' || 'paschaltime' => ('$_base/paschal.yaml', day),
        'holyweek' || 'lent' => ('$_base/lent.yaml', day),
        'advent' => ('$_base/advent.yaml', day),
        'christmas' || 'christmasoctave' => ('$_base/christmas.yaml', day),
        _ => (null, day),
      },
  };

  // Layer 2: for advent/christmas solemnities, the time-specific file comes
  // first so its antiphons and psalms serve as the intermediate base
  final String? intermediatePath = (ct == 'solemnity' || ct == 'solemnityeve')
      ? switch (time) {
          'advent' => '$_base/advent.yaml',
          'christmas' || 'christmasoctave' => '$_base/christmas.yaml',
          _ => null,
        }
      : null;

  // Layers over the default base, each one's fields winning over the
  // previous ones. The Nativity's own Complines — the eve (Dec 24 evening)
  // as well as the day — already belong to Christmas Time: christmas.yaml
  // alone applies, with no solemnity layer on top
  // (solemnity_advent_christmas.yaml would replace its antiphons). The eve
  // can't rely on liturgicalTime, which is still today's 'advent'; the
  // day's own value is 'nativity'. So do the octave's Saturday and Sunday
  // Complines.
  final layers =
      def.celebrationCode == 'roman/nativity' || time == 'christmasoctave'
          ? [('$_base/christmas.yaml', day)]
          : [
              if (intermediatePath != null) (intermediatePath, day),
              if (overridePath != null) (overridePath, overrideDay),
            ];

  final complines = await Future.wait([
    complineExtract('$_base/default.yaml', day, dataLoader),
    for (final (path, dayKey) in layers)
      complineExtract(path, dayKey, dataLoader),
  ]);
  final merged = complines
      .reduce((base, layer) => base.mergeWith(layer))
      .copyWith(celebrationType: def.celebrationType);

  // The Christmas-only layer preserves the proper antiphons but otherwise
  // hides the solemnity oration. Restore just that prayer for the Nativity
  // (both Vespers) and for the eve of Mary Mother of God (31 December), where
  // the octave's two Compline forms are offered. Other Christmas octave days
  // are not solemnities and keep their usual prayers.
  final isChristmasSolemnity = def.celebrationCode == 'roman/nativity' ||
      (time == 'christmasoctave' &&
          def.context.date.month == 12 &&
          def.context.date.day == 31);
  if (isChristmasSolemnity) {
    final proper = await complineExtract(
        '$_base/solemnity_advent_christmas.yaml', day, dataLoader);
    merged.oration = proper.oration ?? merged.oration;
  }
  return merged;
}
