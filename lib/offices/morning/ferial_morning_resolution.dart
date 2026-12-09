import '../../classes/morning_class.dart';
import '../../classes/office_elements_class.dart';
import '../../tools/hymns_management.dart';
import '../../tools/date_tools.dart';
import '../ferial_layers.dart';
import '../compose_office.dart';
import './morning_extract.dart';

/// Resolves morning prayer content for ferial days.
Future<Morning> ferialMorningResolution(CelebrationContext context) async {
  final dataLoader = context.dataLoader;
  final layers =
      ferialLayers(context.ferialCode ?? context.celebrationCode, context.date);

  final morning = await composeLayers<Morning>(
      layers.paths,
      (path) => morningExtract(path, dataLoader),
      (base, overlay) => base.overlayWith(overlay));

  // Dec 17–24: the day's "O" antiphon; on a weekday its whole file
  final specialDay = layers.adventSpecialDay;
  if (specialDay != null) {
    final special = await morningExtract(
        FerialLayers.adventSpecialPath(specialDay), dataLoader);
    if (layers.day == 0) {
      morning.evangelicAntiphon = special.evangelicAntiphon;
    } else {
      morning.overlayWith(special);
    }
  }

  // The Advent files share these three texts, but AELF assigns one to
  // each day. Resolve the ferial choice before the Common and the proper
  // of the celebration override it. The weekday of Dec 24 already has
  // an antiphon of its own.
  final invitatory = morning.invitatory;
  final antiphons = invitatory?.antiphon;
  if (layers.season == 'advent' &&
      invitatory != null &&
      antiphons != null &&
      antiphons.length == _AdventInvitatory.values.length) {
    final choice = _adventInvitatory(
        layers, sundayCycle(context.effectiveLiturgicalYear), context.date);
    morning.invitatory = Invitatory(
      antiphon: [antiphons[choice.index]],
      psalms: invitatory.psalms,
    );
  }

  if (layers.hymnSeason != null) {
    morning.hymn = await withSeasonHymns(morning.hymn, layers,
        date: context.date, hour: SeasonHymnHour.lauds, dataLoader: dataLoader);
  }
  return morning;
}

// Same order as the Advent ferial files. Keep the existing French texts.
enum _AdventInvitatory { king, goToMeet, rejoice }

_AdventInvitatory _adventInvitatory(
    FerialLayers layers, String cycle, DateTime date) {
  const king = _AdventInvitatory.king;
  const goToMeet = _AdventInvitatory.goToMeet;
  const rejoice = _AdventInvitatory.rejoice;

  // The fourth Sunday retains its own antiphon even on Dec 24.
  if (layers.week == 4 && layers.day == 0) {
    return cycle == 'A' ? goToMeet : rejoice;
  }
  // AELF's two archived Dec 17 Sundays in year B differ: 2017 keeps
  // Gaudete, 2023 uses the antiphon of Dec 17. Follow the latter by
  // default, retaining the known exception without changing the rank.
  if (date.year == 2017 && date.month == 12 && date.day == 17) return rejoice;
  if (layers.adventSpecialDay case final day? when day < 24) {
    return const {17, 19, 21}.contains(day) ? goToMeet : rejoice;
  }
  return switch ((layers.week, layers.day)) {
    (1, 0) => cycle == 'C' ? goToMeet : king,
    (1, 1 || 2 || 4) => king,
    (1, 6) => goToMeet,
    (2, 0) => cycle == 'B' ? king : goToMeet,
    (2, 2 || 4) => king,
    (2, 6) => goToMeet,
    (3, 0) => cycle == 'A' ? goToMeet : rejoice,
    (3, 2) => goToMeet,
    _ => rejoice,
  };
}
