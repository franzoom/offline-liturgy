import 'dart:developer';

import '../../classes/morning_class.dart';
import '../../classes/office_elements_class.dart';
import './ferial_morning_resolution.dart';
import './morning_extract.dart';
import '../../tools/french_aelf_hymns.dart';
import '../../tools/hierarchical_common_loader.dart';
import '../compose_office.dart';
import '../readings/readings_export.dart';

/// Resolves the Morning Prayer (Lauds).
/// Priority logic: Proper > Common > Ferial base.
Future<Morning> morningExport(CelebrationContext celebrationContext) async {
  // 1-4. Ferial base, Common and proper layers
  final morningOffice = await composeHourPrayer<Morning>(
    celebrationContext,
    empty: Morning.new,
    ferial: () => ferialMorningResolution(celebrationContext),
    proper: (path) => morningExtract(path, celebrationContext.dataLoader),
    common: () => loadMorningHierarchicalCommon(celebrationContext),
  );

  // 5. Invitatory: exclude psalms already used in the final, merged Lauds
  // psalmody (must run after merging — a Memorial's invitatory may come from
  // the Common while the day keeps the ferial psalmody, or vice versa), and
  // in the Office of Readings of the same celebration.
  final invitatoryPsalms = morningOffice.invitatory?.psalms;
  if (invitatoryPsalms != null) {
    final usedPsalms = {
      ..._psalmCodes(morningOffice.psalmody),
      ..._psalmCodes(await _readingsPsalmody(celebrationContext)),
    };
    morningOffice.invitatory = Invitatory(
      antiphon: morningOffice.invitatory!.antiphon,
      psalms: invitatoryPsalms
          .where((psalm) => !usedPsalms.contains(psalm))
          .toList(),
    );
  }

  // 6. Texts, evangelic antiphons of the year, paschal alléluia, Benedictus
  await completeHourPrayer(morningOffice, celebrationContext,
      canticleSvgCode: 'NT_2', invitatory: morningOffice.invitatory);

  morningOffice.hymn = await preferFrenchAelfHymn(
      morningOffice.hymn, celebrationContext, 'laudes');

  return morningOffice;
}

Set<String> _psalmCodes(List<PsalmEntry>? psalmody) => {
      for (final entry in psalmody ?? const <PsalmEntry>[])
        if (entry.psalm case final String code) code,
    };

/// Psalmody of the Office of Readings in the same liturgical context as
/// Lauds; null if it cannot be resolved, so that Lauds never fail with it.
Future<List<PsalmEntry>?> _readingsPsalmody(
    CelebrationContext celebrationContext) async {
  try {
    final readings = await readingsExport(
        celebrationContext.copyWith(celebrationType: 'readings'));
    return readings.psalmody;
  } catch (e) {
    log('Office of Readings unavailable for the invitatory: $e',
        name: 'MorningExport', level: 900);
    return null;
  }
}
