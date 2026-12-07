import 'package:yaml/yaml.dart';
import '../classes/office_elements_class.dart';
import '../offices/ferial_layers.dart';
import '../tools/data_loader.dart';

// --- HYMN LIST CACHE ---

/// Season → hymn codes, for the hours that pick their hymns by season.
typedef _HymnLists = ({
  Map<String, List<String>> seasons,
  Map<String, List<String>> tierce,
  Map<String, List<String>> sexte,
  Map<String, List<String>> none,
  Set<String> noDraw,
  Set<String> afterAscension,
});

/// hymns/000_list.yaml, loaded once and shared by concurrent callers. A
/// failed load is not kept, so that the next call retries.
Future<_HymnLists>? _hymnLists;

Map<String, List<String>> _toStringListMap(dynamic yamlMap) {
  final result = <String, List<String>>{};
  for (final entry in (yamlMap as Map).entries) {
    result[entry.key as String] =
        (entry.value as YamlList).map((e) => e as String).toList();
  }
  return result;
}

Set<String> _toStringSet(dynamic yamlList) =>
    (yamlList as YamlList).map((e) => e as String).toSet();

Future<_HymnLists> _loadHymnLists(DataLoader dataLoader) =>
    _hymnLists ??= () async {
      try {
        final content = await dataLoader.loadYaml('hymns/000_list.yaml');
        if (content.isEmpty) {
          throw Exception(
              'Asset not found: hymns/000_list.yaml — run flutter pub get');
        }
        final parsed = loadYaml(content);
        if (parsed is! Map) {
          throw Exception('Invalid YAML structure in hymns/000_list.yaml');
        }
        return (
          seasons: _toStringListMap(parsed['hymn_list']),
          tierce: _toStringListMap(parsed['tierce_hymn_list']),
          sexte: _toStringListMap(parsed['sexte_hymn_list']),
          none: _toStringListMap(parsed['none_hymn_list']),
          noDraw: _toStringSet(parsed['no_draw_hymn_list']),
          afterAscension: _toStringSet(parsed['after_ascension_hymn_list']),
        );
      } catch (_) {
        _hymnLists = null;
        rethrow;
      }
    }();

// --- HYMN SELECTION LOGIC ---

List<HymnEntry> _getHymnsForOffice(
  String liturgicalTime,
  Map<String, List<String>> sourceList,
) {
  final key = _middleOfDayHymnSeason(liturgicalTime);
  final List<String> codes = List<String>.from(
    sourceList[key] ?? sourceList['ordinary'] ?? [],
  );
  return codes.map((e) => HymnEntry(code: e)).toList();
}

// 'easter' on the right is the hymn library's own season key (000_list.yaml),
// a different vocabulary from the liturgicalTime values matched on the left
// — 'easter' never occurs as a liturgicalTime value (see
// french_liturgy_labels.dart), so it's not one of the input cases.
String _middleOfDayHymnSeason(String liturgicalTime) =>
    switch (liturgicalTime) {
      'lent' || 'holyweek' => 'lent',
      'paschaloctave' || 'paschaltime' => 'easter',
      _ => 'ordinary',
    };

// --- PUBLIC API ---

/// Returns the list of hymns for the Tierce office (Mid-morning).
Future<List<HymnEntry>> getTierceHymns(
    String liturgicalTime, DataLoader dataLoader) async {
  final lists = await _loadHymnLists(dataLoader);
  return _getHymnsForOffice(liturgicalTime, lists.tierce);
}

/// Returns the list of hymns for the Sexte office (Midday).
Future<List<HymnEntry>> getSexteHymns(
    String liturgicalTime, DataLoader dataLoader) async {
  final lists = await _loadHymnLists(dataLoader);
  return _getHymnsForOffice(liturgicalTime, lists.sexte);
}

/// Returns the list of hymns for the None office (Mid-afternoon).
Future<List<HymnEntry>> getNoneHymns(
    String liturgicalTime, DataLoader dataLoader) async {
  final lists = await _loadHymnLists(dataLoader);
  return _getHymnsForOffice(liturgicalTime, lists.none);
}

/// Generic season-based hymn retriever.
Future<List<HymnEntry>> getHymnsForSeason(
    String seasonKey, DataLoader dataLoader) async {
  final lists = await _loadHymnLists(dataLoader);
  final List<String> codes = List<String>.from(lists.seasons[seasonKey] ?? []);
  return codes.map((e) => HymnEntry(code: e)).toList();
}

/// The hours whose hymns come from the season's list.
enum SeasonHymnHour { readings, lauds, vespers }

/// [own], the day's own hymns, followed by the season's ones. Outside
/// Ordinary Time, a day without a hymn of its own gets one of the season's
/// first, so preselected: always the same for a given [date] and [hour], and
/// another one the next day.
Future<List<HymnEntry>> withSeasonHymns(
  List<HymnEntry>? own,
  FerialLayers layers, {
  required DateTime date,
  required SeasonHymnHour hour,
  required DataLoader dataLoader,
}) async {
  final seasonKey = layers.hymnSeason;
  if (seasonKey == null) return [...?own];
  final season = await getHymnsForSeason(seasonKey, dataLoader);
  if (seasonKey == 'ot' || (own?.isNotEmpty ?? false)) {
    return [...?own, ...season];
  }

  final lists = await _loadHymnLists(dataLoader);
  final candidates = season
      .where((h) =>
          !lists.noDraw.contains(h.code) &&
          (seasonKey != 'easter' ||
              lists.afterAscension.contains(h.code) == layers.afterAscension))
      .toList();
  if (candidates.isEmpty) return season;

  final dayNumber =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
  // The hours are spread over the list, to differ on a given day
  final third = candidates.length ~/ 3;
  final offset = hour.index * (third == 0 ? 1 : third);
  final drawn = candidates[(dayNumber + offset) % candidates.length];
  return [drawn, ...season.where((h) => h != drawn)];
}
