import '../classes/office_elements_class.dart';
import 'french_aelf_hymn_preferences.dart';

String _day(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// Moves only a known, already hydrated hymn to the first position. The
/// remaining list is preserved exactly. Reference data contains IDs only;
/// absent, differing or ambiguous contexts keep the native preference.
List<HymnEntry>? preferFrenchAelfHymn(
    List<HymnEntry>? hymns, CelebrationContext context, String office) {
  if (!context.usesFrenchAelf ||
      !context.isCelebrable ||
      context.votiveOffice != null ||
      hymns == null ||
      hymns.length < 2) {
    return hymns;
  }
  final eve = office == 'vepres' && context.isFirstVespers;
  final current = context.date;
  // The engine normally uses tomorrow's date for First Vespers; a consumer
  // may already have supplied the civil evening. The exact celebration,
  // ferial code, rank and common must uniquely identify the record.
  final dates = {
    _day(current),
    if (eve) _day(DateTime(current.year, current.month, current.day - 1)),
  };
  final signature = [
    office,
    context.celebrationCode,
    context.precedence ?? '',
    context.selectedCommon ?? '',
    context.ferialCode ?? '',
    eve ? 1 : 0,
    context.liturgicalTime ?? '',
  ].join('|');
  final candidates = {
    for (final day in dates)
      if (day.compareTo(frenchAelfHymnCoverageStart) >= 0 &&
          day.compareTo(frenchAelfHymnCoverageEnd) <= 0)
        if (frenchAelfHymnPreferences['$day|$signature'] case final String id)
          id,
  };
  if (candidates.length != 1) return hymns;
  final id = candidates.single;
  final index = hymns.indexWhere((h) => h.code == id && h.hymnData != null);
  if (index <= 0) return hymns;
  return [hymns[index], ...hymns.take(index), ...hymns.skip(index + 1)];
}
