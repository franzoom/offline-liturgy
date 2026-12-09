import '../../classes/morning_class.dart';
import '../../classes/office_elements_class.dart';
import './ferial_morning_resolution.dart';
import './morning_extract.dart';
import './invitatory_psalmody.dart';
import '../../tools/hierarchical_common_loader.dart';
import '../compose_office.dart';

/// Resolves the Morning Prayer (Lauds).
/// Priority logic: Proper > Common > Ferial base.
Future<Morning> morningExport(CelebrationContext celebrationContext) async {
  // 1-4. Ferial base, Common and proper layers
  final morningOffice = await composeHourPrayer<Morning>(
    celebrationContext,
    empty: Morning.new,
    ferial: () => ferialMorningResolution(celebrationContext),
    proper: (path) => morningExtract(path, celebrationContext.dataLoader),
    common: () async {
      final office = await loadMorningHierarchicalCommon(celebrationContext);
      // A memorial without its own antiphon uses the Advent antiphon of
      // the day, not the generic Common (e.g. Francis Xavier and Ambrose).
      // An explicit proper, or a feast taking its Common, still has priority.
      if (celebrationContext.isMemorial &&
          (celebrationContext.ferialCode?.startsWith('advent') ?? false)) {
        office.invitatory = null;
      }
      return office;
    },
  );

  // Exclude the psalms of the merged Lauds and the other Hours before
  // hydrating the remaining invitatory choices (text and tone scores).
  final invitatory = morningOffice.invitatory;
  if (invitatory?.psalms case final List<String> choices) {
    final usedPsalms = {
      ...psalmCodes(morningOffice.psalmody ?? const []),
      ...await psalmsInOtherHours(celebrationContext),
    };
    morningOffice.invitatory = Invitatory(
      antiphon: invitatory!.antiphon,
      psalms: choices
          .where((p) => !usedPsalms.contains(wholePsalmCode(p)))
          .toList(),
    );
  }

  // 6. Texts, evangelic antiphons of the year, paschal alléluia, Benedictus
  await completeHourPrayer(morningOffice, celebrationContext,
      canticleSvgCode: 'NT_2', invitatory: morningOffice.invitatory);

  return morningOffice;
}
