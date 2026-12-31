import '../assets/libraries/hymns_library.dart';
import 'french_aelf_hymn_additions.dart';
import '../classes/office_elements_class.dart';
import 'french_aelf_hymn_preferences.dart';

String _day(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String? _lookup(
    CelebrationContext context, String office, Map<String, String> table) {
  if (!context.usesFrenchAelf ||
      !context.isCelebrable ||
      context.votiveOffice != null) {
    return null;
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
        if (table['$day|$signature'] case final String id) id,
  };
  return candidates.length == 1 ? candidates.single : null;
}

/// Moves only a known, already hydrated hymn to the first position.
List<HymnEntry>? preferFrenchAelfHymn(
    List<HymnEntry>? hymns, CelebrationContext context, String office) {
  if (hymns == null || hymns.length < 2) return hymns;
  final id = _lookup(context, office, frenchAelfHymnPreferences);
  if (id == null) return hymns;
  final index = hymns.indexWhere((h) => h.code == id && h.hymnData != null);
  if (index <= 0) return hymns;
  return [hymns[index], ...hymns.take(index), ...hymns.skip(index + 1)];
}

/// For explicitly observed days only, hydrate an existing local hymn which
/// the native menu lacks. No modifications to the season/common lists.
/// The preferred hymn is shown first for that particular office and the
/// original alternatives remain available, including returning to the default.
Future<List<HymnEntry>?> completeFrenchAelfHymn(
    List<HymnEntry>? hymns, CelebrationContext context, String office) async {
  final id = _lookup(context, office, frenchAelfHymnAdditions);
  if (id == null) return preferFrenchAelfHymn(hymns, context, office);
  final existing = hymns?.where((h) => h.code == id).firstOrNull;
  if (existing?.hymnData != null && identical(existing, hymns?.firstOrNull)) {
    return hymns;
  }
  final data =
      existing?.hymnData ?? await hymnsLibrary.get(id, context.dataLoader);
  if (data == null) return hymns;
  return [
    HymnEntry(code: id, hymnData: data),
    ...?hymns?.where((h) => h.code != id),
  ];
}
