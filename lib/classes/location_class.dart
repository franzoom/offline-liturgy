import 'package:yaml/yaml.dart';
import 'calendar_class.dart';
import '../tools/date_tools.dart';

/// Location names are display labels; the YAML files write "diocèse de …" in
/// lower case.
String _capitalizeFirst(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

enum LocationGeography {
  continent,
  country,
  diocese,
  city,
  church,
  community;

  static LocationGeography fromString(String s) => switch (s) {
        'continent' => continent,
        'country' => country,
        'diocese' => diocese,
        'city' => city,
        'church' => church,
        'community' => community,
        _ => throw FormatException('Unknown geography type: $s'),
      };

  int get priority => switch (this) {
        continent || community => 1,
        country => 2,
        diocese => 3,
        city || church => 4,
      };
}

/// A feast of a location (or of the universal Roman calendar): on a fixed
/// [month]/[day], or [shift] days from the movable feast [relativeTo].
class LocationFeast {
  final String key;
  final int? month;
  final int? day;
  final int precedence;
  final String? relativeTo;
  final int? shift;

  const LocationFeast({
    required this.key,
    this.month,
    this.day,
    required this.precedence,
    this.relativeTo,
    this.shift,
  });

  /// Reads a feast entry, checking it right away: a malformed entry is
  /// reported with its key here rather than failing later while the
  /// calendar is filled.
  factory LocationFeast.fromYaml(String key, dynamic data) {
    if (data is! Map) throw FormatException('Feast "$key" must be a YAML map');
    final precedence = data['precedence'];
    if (precedence is! int) {
      throw FormatException('Feast "$key" has no integer precedence');
    }
    final relativeTo = data['relativeTo'] as String?;
    if (relativeTo == null && (data['month'] is! int || data['day'] is! int)) {
      throw FormatException('Feast "$key" needs month and day, or relativeTo');
    }
    return LocationFeast(
      key: key,
      month: data['month'] as int?,
      day: data['day'] as int?,
      precedence: precedence,
      relativeTo: relativeTo,
      shift: data['shift'] as int?,
    );
  }
}

/// Resolves [month]/[day] to every concrete date within the liturgical
/// year bounded by [beginYear]/[endYear] (inclusive).
///
/// Usually returns a single date. But a 53-week liturgical year (window
/// length > 365 days) can span *two* calendar occurrences of the same
/// month/day — e.g. two Nov 30ths — while the following, shorter
/// liturgical year then spans none. A resolver that only ever returns one
/// date per liturgical year always drops one of the two in that case
/// (this is how Saint Andrew, Nov 30, used to vanish outright in 2011,
/// 2016 and 2022: whichever neighbouring liturgical year "claimed" its
/// single slot left the other with nothing). Returning every occurrence
/// that actually falls in the window — and letting the caller add each
/// one — keeps every civil year's occurrence covered exactly once across
/// the whole span of liturgical years, however the window happens to
/// fall.
List<DateTime> resolveFixedFeastDate({
  required int month,
  required int day,
  required DateTime beginYear,
  required DateTime endYear,
}) {
  final dates = <DateTime>[];
  for (int year = beginYear.year; year <= endYear.year; year++) {
    final date = DateTime(year, month, day);
    if (!date.isBefore(beginYear) && !date.isAfter(endYear)) {
      dates.add(date);
    }
  }
  return dates;
}

/// The dates of [feast] within the liturgical year whose movable feasts
/// are [liturgicalMainFeasts] (from the 1st Sunday of Advent to the
/// Saturday after Christ the King): a fixed month/day, or a shift from a
/// movable feast.
List<DateTime> feastDates(
    LocationFeast feast, Map<String, DateTime> liturgicalMainFeasts) {
  final beginYear = liturgicalMainFeasts['ADVENT']!;
  final endYear = liturgicalMainFeasts['CHRIST_KING']!.shift(6);
  final relativeTo = feast.relativeTo;
  if (relativeTo == null) {
    return resolveFixedFeastDate(
      month: feast.month!,
      day: feast.day!,
      beginYear: beginYear,
      endYear: endYear,
    );
  }
  final baseDate = liturgicalMainFeasts[relativeTo];
  if (baseDate == null) return const [];
  final date = baseDate.shift(feast.shift ?? 0);
  return date.isBefore(beginYear) || date.isAfter(endYear) ? const [] : [date];
}

class Location {
  final String id;
  final String language;
  final LocationGeography geography;
  final String? parent;
  final String frenchName;
  final String frenchLocative;
  final String? epiphanyDate;
  final String? ascensionDate;
  final String? corpusDominiDate;
  final List<LocationFeast> feasts;
  final List<LocationFeast> moveFeasts;
  final List<String> deleteFeasts;

  const Location({
    required this.id,
    required this.language,
    required this.geography,
    this.parent,
    required this.frenchName,
    required this.frenchLocative,
    this.epiphanyDate,
    this.ascensionDate,
    this.corpusDominiDate,
    required this.feasts,
    this.moveFeasts = const [],
    this.deleteFeasts = const [],
  });

  factory Location.fromYaml(String id, String yamlContent) {
    final doc = loadYaml(yamlContent) as Map;
    List<LocationFeast> parseSection(String key) {
      final map = doc[key] as Map? ?? {};
      return [
        for (final e in map.entries)
          LocationFeast.fromYaml(e.key as String, e.value),
      ];
    }

    return Location(
      id: id,
      language: doc['language'] as String,
      geography: LocationGeography.fromString(doc['geography'] as String),
      parent: doc['parent'] as String?,
      frenchName: _capitalizeFirst(doc['frenchName'] as String),
      frenchLocative: doc['frenchLocative'] as String? ?? '',
      epiphanyDate: doc['epiphanyDate'] as String?,
      ascensionDate: doc['ascensionDate'] as String?,
      corpusDominiDate: doc['corpusDominiDate'] as String?,
      feasts: parseSection('feasts'),
      moveFeasts: parseSection('move'),
      deleteFeasts: (doc['delete'] as YamlList? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  void applyToCalendar(
    Calendar calendar,
    Map<String, DateTime> liturgicalMainFeasts, {
    Set<String> knownCodes = const {},
  }) {
    // Removing an unwanted inherited feast (Roman, or from a parent
    // location) runs first, so a differently-named local file added or
    // moved into place below is never mistaken for the one just deleted.
    for (final feastName in deleteFeasts) {
      calendar.deleteItem(feastName);
    }

    for (final feast in feasts) {
      final key = '$id/${feast.key}';
      for (final d in feastDates(feast, liturgicalMainFeasts)) {
        final storedKey = calendar.addItemToDay(d, feast.precedence, key,
            knownCodes: knownCodes);
        calendar.setFeastOrigin(d, storedKey, frenchName, frenchLocative);
      }
    }

    for (final feast in moveFeasts) {
      for (final d in feastDates(feast, liturgicalMainFeasts)) {
        final resolvedKey =
            calendar.moveItemToDate(feast.key, d, feast.precedence);
        if (resolvedKey != null) {
          calendar.setFeastOrigin(d, resolvedKey, frenchName, frenchLocative);
        }
      }
    }
  }
}

/// Immutable node in the location hierarchy tree.
class LocationNode {
  final Location location;
  final List<LocationNode> children;

  const LocationNode({required this.location, this.children = const []});
}

/// Builds the location hierarchy from a flat list, using each location's [parent] field.
/// Returns root nodes sorted by priority (continent/community first).
List<LocationNode> buildLocationTree(List<Location> locations) {
  final nodeMap = <String, _MutableNode>{
    for (final loc in locations) loc.id: _MutableNode(loc),
  };

  final roots = <_MutableNode>[];
  for (final node in nodeMap.values) {
    final parentId = node.location.parent;
    if (parentId == null) {
      roots.add(node);
    } else {
      nodeMap[parentId]?.children.add(node);
    }
  }

  int byPriority(_MutableNode a, _MutableNode b) =>
      a.location.geography.priority.compareTo(b.location.geography.priority);

  void sort(List<_MutableNode> nodes) {
    nodes.sort(byPriority);
    for (final n in nodes) {
      sort(n.children);
    }
  }

  sort(roots);
  return roots.map((n) => n.toImmutable()).toList();
}

/// Recursively drops nodes with no usable data: a node survives only if its
/// own id is in [availableIds] or at least one of its descendants survives.
/// Applied uniformly at every geography level, so an orphaned
/// country/continent branch with no data of its own and no valid children
/// (e.g. one with no diocese filled in yet) is dropped along with the
/// unusable dioceses.
///
/// [availableIds] is precomputed by `scripts/make_index.py`
/// (`validated_locations.json`) rather than derived here: a location with
/// its own non-empty `sanctoral/<id>/` folder always qualifies, and one with
/// none (a diocese file that only re-ranks or relocates an inherited feast
/// via `move:`/`feasts:`, e.g. `basel.yaml`) qualifies only if EVERY one of
/// those entries resolves without a file of its own. See CLAUDE.md,
/// "Location picker (locationTree) pruning", for why that decision needs the
/// full location/common-feasts data rather than just the pruned tree shape.
List<LocationNode> pruneUnavailableLocations(
  List<LocationNode> nodes,
  Set<String> availableIds,
) {
  final result = <LocationNode>[];
  for (final node in nodes) {
    final prunedChildren =
        pruneUnavailableLocations(node.children, availableIds);
    if (availableIds.contains(node.location.id) || prunedChildren.isNotEmpty) {
      result
          .add(LocationNode(location: node.location, children: prunedChildren));
    }
  }
  return result;
}

class _MutableNode {
  final Location location;
  final List<_MutableNode> children = [];
  _MutableNode(this.location);

  LocationNode toImmutable() => LocationNode(
        location: location,
        children: children.map((c) => c.toImmutable()).toList(),
      );
}
