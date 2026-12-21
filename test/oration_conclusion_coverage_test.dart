import 'dart:io';

import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// Orations deliberately left without a `{conclusion:code}` marker: their text
/// already carries its own, non-standard ending. Each entry is a file path
/// (relative to assets/calendar_data) and the end of the oration text.
const _excluded = <(String, String)>[
  // Compline: the oration ends with its own doxology ("avec ton Fils…").
  (
    'complines/default.yaml',
    'avec ton Fils, Jésus-Christ notre Seigneur. Amen.'
  ),
  ('complines/lent.yaml', 'avec ton Fils, Jésus-Christ notre Seigneur. Amen.'),
  // Ferial days whose own ending is kept as written.
  ('ferial_days/ot_3_2.yaml', 'Jésus, ton Fils, Dieu à jamais.'),
  (
    'ferial_days/ot_4_5.yaml',
    'qui vit avec toi et le Saint-Esprit, pour les siècles des siècles.'
  ),
];

final _marker = RegExp(r'\{conclusion:([a-z-]+)\}');

/// Collects every oration string under an `oration` key, skipping `mass:`.
void _collect(Object? node, List<String> out) {
  if (node is YamlMap) {
    for (final entry in node.entries) {
      if (entry.key == 'mass') continue;
      if (entry.key == 'oration') {
        final value = entry.value;
        final items = value is YamlList ? value : [value];
        for (final item in items) {
          if (item is String && item.trim().isNotEmpty) out.add(item);
        }
      } else {
        _collect(entry.value, out);
      }
    }
  } else if (node is YamlList) {
    for (final item in node) {
      _collect(item, out);
    }
  }
}

void main() {
  test('every breviary oration has a known conclusion code, or is excluded',
      () {
    const root = 'assets/calendar_data/';
    final unmarked = <String>[];
    final usedExclusions = <(String, String)>{};
    var checked = 0;
    for (final file in Directory(root)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.yaml'))) {
      final relative =
          file.path.substring(file.path.indexOf(root) + root.length);
      final orations = <String>[];
      _collect(loadYaml(file.readAsStringSync()), orations);
      for (final text in orations) {
        checked++;
        final match = _marker.firstMatch(text);
        if (match != null) {
          expect(orationConclusions, contains(match.group(1)),
              reason: '$relative: unknown code ${match.group(1)}');
          continue;
        }
        final flat = text.split(RegExp(r'\s+')).join(' ').trim();
        final exclusion = _excluded
            .where((e) => e.$1 == relative && flat.endsWith(e.$2))
            .firstOrNull;
        if (exclusion != null) {
          usedExclusions.add(exclusion);
        } else {
          unmarked.add('$relative: …${flat.substring(flat.length - 60)}');
        }
      }
    }
    expect(checked, greaterThan(1000));
    expect(unmarked, isEmpty,
        reason: 'orations without {conclusion:code} and not excluded');
    expect(usedExclusions, hasLength(_excluded.length),
        reason: 'an exclusion no longer matches any oration: remove it');
  });
}
