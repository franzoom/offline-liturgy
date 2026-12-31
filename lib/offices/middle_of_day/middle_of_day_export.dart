import '../../tools/french_aelf_hymns.dart';
import '../../tools/oration_conclusion.dart';
import '../../assets/libraries/middle_of_day_antiphons.dart';
import '../../assets/libraries/gradual_psalms.dart';
import '../../classes/middle_of_day_class.dart';
import '../../classes/office_elements_class.dart';
import './ferial_middle_of_day_resolution.dart';
import './middle_of_day_extract.dart';
import '../../tools/hierarchical_common_loader.dart';
import '../compose_office.dart';
import '../../tools/resolve_office_content.dart';
import '../../tools/paschal_antiphon.dart';
import '../../tools/hymns_management.dart';
import '../../tools/date_tools.dart';
import '../../tools/constants.dart';

/// Resolves the Middle of Day Prayer (Tierce, Sexte, None).
/// Priority logic: Proper > Common > Ferial base.
Future<MiddleOfDay> middleOfDayExport(
    CelebrationContext celebrationContext) async {
  // 1-4. Ferial base, Common and proper layers
  final (office: middleOfDayOffice, proper: properMiddleOfDay) =
      await composeOffice<MiddleOfDay>(
    celebrationContext,
    empty: MiddleOfDay.new,
    ferial: () => ferialMiddleOfDayResolution(celebrationContext),
    proper: (path) => middleOfDayExtract(path, celebrationContext.dataLoader),
    common: () async {
      final common =
          await loadMiddleOfDayHierarchicalCommon(celebrationContext);
      // A Feast says the day's psalms and antiphons at Middle of Day, unless
      // its own file has some: the Common only brings its short readings,
      // responsories and orations.
      final precedence = celebrationContext.precedence ?? 13;
      if (precedence >= 5 && precedence <= 9) common.dropPsalmody();
      return common;
    },
    overlay: (base, layer) => base.overlayWith(layer),
    overlayCommon: (base, common) => base.overlayWithCommon(common),
  );

  // 4b. Hymns of each hour by liturgical time, unless a layer declares its
  // own (e.g. Good Friday, Holy Saturday)
  final liturgicalTime = celebrationContext.liturgicalTime ?? '';
  final dataLoader = celebrationContext.dataLoader;
  final (tierceHymns, sexteHymns, noneHymns) = await (
    getTierceHymns(liturgicalTime, dataLoader),
    getSexteHymns(liturgicalTime, dataLoader),
    getNoneHymns(liturgicalTime, dataLoader),
  ).wait;
  middleOfDayOffice.hymnTierce ??= tierceHymns;
  middleOfDayOffice.hymnSexte ??= sexteHymns;
  middleOfDayOffice.hymnNone ??= noneHymns;

  // 4b'. Christmas Octave (Dec 26-31): the psalms of the day, from the
  // psalter week (4th before the Holy Family, 1st after), under the hours'
  // own antiphons; the Holy Family brings its own.
  if (liturgicalTime == 'christmasoctave' &&
      middleOfDayOffice.psalmody == null) {
    middleOfDayOffice.psalmody =
        await _christmasOctavePsalmody(celebrationContext);
  }

  // 4c. PER-HOUR PSALMODY
  // Baptism of the Lord: precedence 5 (a Feast, not a Solemnity) and no
  // ferial day underneath (see date_tools.dart's ferialDayCheck), so the
  // solemnity branch below never runs. On its usual Sunday, its psalms
  // (Sunday III) come from baptism_of_the_lord_sunday.yaml like any proper
  // psalmody. It moves to the following Monday when Epiphany itself falls
  // on Sunday Jan 7 or 8 (baptism() in common_calendar_definitions.dart),
  // and each of those two Mondays takes its own psalms, which depend on the
  // date and so can't live in baptism_of_the_lord_week.yaml.
  final baptismMondayPsalmody =
      celebrationContext.celebrationCode == 'roman/baptism_of_the_lord_week'
          ? _baptismMondayPsalmody(celebrationContext.date)
          : null;
  if (baptismMondayPsalmody != null) {
    middleOfDayOffice.psalmody = baptismMondayPsalmody;
  } else if ((celebrationContext.precedence ?? 13) <= 4) {
    _buildPerHourPsalmody(
      middleOfDayOffice,
      // The celebration's OWN psalmody, not middleOfDayOffice.psalmody —
      // that field has already been merged with the ferial base by the
      // overlay above (STEP 4), so a Solemnity/Feast with no psalmody of
      // its own (properMiddleOfDay.psalmody == null) would otherwise
      // silently inherit the ferial day's own psalms here instead of
      // falling through to the gradual psalms below.
      properPsalmody: properMiddleOfDay.psalmody,
      isFerialTheCelebration: !celebrationContext.hasProper,
      isPaschalOctave: liturgicalTime == 'paschaloctave',
      isSunday: celebrationContext.date.isSunday,
    );
  }

  // 4c. PER-HOUR ANTIPHONS for non-solemnity cases
  // Each hour without psalmody of its own takes the shared one, with the
  // hour's antiphon, or the psalms' own antiphons when the hour has none.
  final basePsalms = middleOfDayOffice.psalmody;
  if (basePsalms != null) {
    middleOfDayOffice.psalmodyTierce ??=
        _withAntiphon(basePsalms, middleOfDayOffice.tierce?.antiphon);
    middleOfDayOffice.psalmodySexte ??=
        _withAntiphon(basePsalms, middleOfDayOffice.sexte?.antiphon);
    middleOfDayOffice.psalmodyNone ??=
        _withAntiphon(basePsalms, middleOfDayOffice.none?.antiphon);
  }

  // 4d. PER-HOUR PROPER PSALMODY: an hour's own psalmody (e.g. Epiphany's
  // tierce/sexte/none) wins over the shared, Sunday or gradual psalmody
  // resolved above. Hours without one keep that resolution.
  final tierce = middleOfDayOffice.tierce;
  if (tierce?.psalmody != null) {
    middleOfDayOffice.psalmodyTierce =
        _withAntiphon(tierce!.psalmody!, tierce.antiphon);
  }
  final sexte = middleOfDayOffice.sexte;
  if (sexte?.psalmody != null) {
    middleOfDayOffice.psalmodySexte =
        _withAntiphon(sexte!.psalmody!, sexte.antiphon);
  }
  final none = middleOfDayOffice.none;
  if (none?.psalmody != null) {
    middleOfDayOffice.psalmodyNone =
        _withAntiphon(none!.psalmody!, none.antiphon);
  }

  // 5. PROPAGATE ANTIPHON: repeat first antiphon to all psalms if others lack one
  if (middleOfDayOffice.psalmody != null &&
      middleOfDayOffice.psalmody!.length > 1) {
    final firstAntiphon = middleOfDayOffice.psalmody!.first.antiphon;
    final othersHaveAntiphon = middleOfDayOffice.psalmody!
        .skip(1)
        .any((entry) => entry.antiphon != null && entry.antiphon!.isNotEmpty);

    if (firstAntiphon != null &&
        firstAntiphon.isNotEmpty &&
        !othersHaveAntiphon) {
      middleOfDayOffice.psalmody = middleOfDayOffice.psalmody!.map((entry) {
        if (entry.antiphon == null || entry.antiphon!.isEmpty) {
          return PsalmEntry(
            psalm: entry.psalm,
            antiphon: List.from(firstAntiphon),
            psalmData: entry.psalmData,
          );
        }
        return entry;
      }).toList();
    }
  }

  // 6. SEASON ANTIPHON FALLBACK — a fixed antiphon used for the whole season
  // (see middleOfDayAntiphons) only steps in for a psalm that has none of
  // its own yet; a Feast/Solemnity's own proper antiphon must never be
  // supplemented with it, in any season.
  final seasonAntiphon = _getSeasonAntiphon(celebrationContext);

  if (seasonAntiphon != null) {
    List<PsalmEntry>? appendSeason(List<PsalmEntry>? psalms) => psalms
        ?.map((e) => PsalmEntry(
              psalm: e.psalm,
              antiphon: (e.antiphon == null || e.antiphon!.isEmpty)
                  ? [seasonAntiphon]
                  : e.antiphon,
              psalmData: e.psalmData,
            ))
        .toList();

    middleOfDayOffice.psalmody = appendSeason(middleOfDayOffice.psalmody);
    middleOfDayOffice.psalmodyTierce =
        appendSeason(middleOfDayOffice.psalmodyTierce);
    middleOfDayOffice.psalmodySexte =
        appendSeason(middleOfDayOffice.psalmodySexte);
    middleOfDayOffice.psalmodyNone =
        appendSeason(middleOfDayOffice.psalmodyNone);
  }

  // 7. HYDRATION
  await resolveOfficeContent(
    psalmody: [
      ...?middleOfDayOffice.psalmody,
      ...?middleOfDayOffice.psalmodyTierce,
      ...?middleOfDayOffice.psalmodySexte,
      ...?middleOfDayOffice.psalmodyNone,
    ],
    hymns: [
      ...?middleOfDayOffice.hymnTierce,
      ...?middleOfDayOffice.hymnSexte,
      ...?middleOfDayOffice.hymnNone,
    ],
    dataLoader: celebrationContext.dataLoader,
    showImprecatoryVerses: celebrationContext.showImprecatoryVerses,
  );

  middleOfDayOffice.hymnTierce = preferFrenchAelfHymn(
      middleOfDayOffice.hymnTierce, celebrationContext, 'tierce');
  middleOfDayOffice.hymnSexte = preferFrenchAelfHymn(
      middleOfDayOffice.hymnSexte, celebrationContext, 'sexte');
  middleOfDayOffice.hymnNone = preferFrenchAelfHymn(
      middleOfDayOffice.hymnNone, celebrationContext, 'none');

  // 8. PASCHAL ALLÉLUIA
  applyPaschalToPsalmody(middleOfDayOffice.psalmody, liturgicalTime);
  applyPaschalToPsalmody(middleOfDayOffice.psalmodyTierce, liturgicalTime);
  applyPaschalToPsalmody(middleOfDayOffice.psalmodySexte, liturgicalTime);
  applyPaschalToPsalmody(middleOfDayOffice.psalmodyNone, liturgicalTime);

  for (final hour in [
    middleOfDayOffice.tierce,
    middleOfDayOffice.sexte,
    middleOfDayOffice.none,
  ]) {
    if (hour?.responsory != null) {
      hour!.responsory = paschalAntiphon(hour.responsory!, liturgicalTime);
    }
  }

  // 9. ORATION CONCLUSIONS: the little hours take the short ones
  middleOfDayOffice.oration =
      resolveOrationConclusions(middleOfDayOffice.oration, OrationLength.short);
  for (final hour in [
    middleOfDayOffice.tierce,
    middleOfDayOffice.sexte,
    middleOfDayOffice.none,
  ]) {
    if (hour?.oration != null) {
      hour!.oration =
          resolveOrationConclusion(hour.oration!, OrationLength.short);
    }
  }

  return middleOfDayOffice;
}

// --- HELPERS ---

/// Psalms of the psalter day (christmas_W_D.yaml) for a day of the
/// Christmas Octave (see 4b').
Future<List<PsalmEntry>?> _christmasOctavePsalmody(
    CelebrationContext context) async {
  final week = context.breviaryWeek ?? 1;
  final day = context.date.weekday % 7;
  final psalter = await middleOfDayExtract(
      '$ferialFilePath/christmas_${week}_$day.yaml', context.dataLoader);
  return psalter.psalmody;
}

/// Psalmody for the Baptism of the Lord on a Monday (see 4c above): Monday
/// II on Jan 8, Monday III on Jan 9. Same 3 psalms shared across all three
/// hours, each getting its own antiphon from the proper file's
/// tierce/sexte/none.antiphon. Returns null for any other date, leaving the
/// proper file's own psalmody in place.
List<PsalmEntry>? _baptismMondayPsalmody(DateTime date) {
  final codes = switch ((date.month, date.day)) {
    (1, 8) => const ['PSALM_118_6', 'PSALM_39_1', 'PSALM_39_2'],
    (1, 9) => const ['PSALM_118_12', 'PSALM_70_1', 'PSALM_70_2'],
    _ => null,
  };
  return codes?.map((c) => PsalmEntry(psalm: c)).toList();
}

/// Builds per-hour psalmody lists on [office] for solemnities (step 3b).
void _buildPerHourPsalmody(
  MiddleOfDay office, {
  required List<PsalmEntry>? properPsalmody,
  required bool isFerialTheCelebration,
  required bool isPaschalOctave,
  required bool isSunday,
}) {
  final tierceAntiphon = office.tierce?.antiphon;
  final sexteAntiphon = office.sexte?.antiphon;
  final noneAntiphon = office.none?.antiphon;

  if (isFerialTheCelebration || (isPaschalOctave && !isSunday)) {
    final basePsalms = office.psalmody ?? [];
    if (basePsalms.isEmpty) return;
    office.psalmodyTierce = _withAntiphon(basePsalms, tierceAntiphon);
    office.psalmodySexte = _withAntiphon(basePsalms, sexteAntiphon);
    office.psalmodyNone = _withAntiphon(basePsalms, noneAntiphon);
  } else if (isSunday) {
    final existingAntiphons =
        office.psalmody?.map((e) => e.antiphon).toList() ?? [];
    office.psalmody = List.generate(
      sunday1PsalmsForMiddleOfDay.length,
      (i) => PsalmEntry(
        psalm: sunday1PsalmsForMiddleOfDay[i],
        antiphon: i < existingAntiphons.length ? existingAntiphons[i] : null,
      ),
    );
  } else {
    final basePsalms = properPsalmody;
    if (basePsalms != null && basePsalms.isNotEmpty) {
      office.psalmodyTierce = _withAntiphon(basePsalms, tierceAntiphon);
      office.psalmodySexte = _withAntiphon(basePsalms, sexteAntiphon);
      office.psalmodyNone = _withAntiphon(basePsalms, noneAntiphon);
    } else {
      office.psalmodyTierce =
          _fromGradual(gradualPsalms['tierce']!, tierceAntiphon);
      office.psalmodySexte =
          _fromGradual(gradualPsalms['sexte']!, sexteAntiphon);
      office.psalmodyNone = _fromGradual(gradualPsalms['none']!, noneAntiphon);
    }
  }
}

/// Applies [antiphon] to all entries. Falls back to the entry's own antiphon if null.
List<PsalmEntry> _withAntiphon(List<PsalmEntry> psalms, String? antiphon) =>
    psalms
        .map((e) => PsalmEntry(
              psalm: e.psalm,
              antiphon: antiphon != null ? [antiphon] : e.antiphon,
            ))
        .toList();

/// Builds PsalmEntry list from gradual psalm data, overriding antiphon if provided.
List<PsalmEntry> _fromGradual(List<List<String>> gradual, String? antiphon) =>
    gradual
        .map((e) => PsalmEntry(
              psalm: e[0],
              antiphon: antiphon != null ? [antiphon] : [e[1]],
            ))
        .toList();

/// Returns the season antiphon for the middle of day office, or null for ordinary time.
String? _getSeasonAntiphon(CelebrationContext context) {
  final liturgicalTime = context.liturgicalTime ?? '';
  final ferialCode = context.ferialCode ?? '';

  return switch (liturgicalTime) {
    'advent' => middleOfDayAntiphons['advent'],
    'christmas' when ferialCode.startsWith('christmas_2_') =>
      middleOfDayAntiphons['after_epiphany'],
    'christmas' => middleOfDayAntiphons['christmas'],
    'lent' => middleOfDayAntiphons['lent'],
    'holyweek' => middleOfDayAntiphons['passion'],
    'paschaloctave' || 'paschaltime' => middleOfDayAntiphons['easter'],
    _ => null,
  };
}
