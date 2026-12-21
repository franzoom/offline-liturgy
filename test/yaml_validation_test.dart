import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// Validates every .yaml file under assets/ (recursively):
///  1. it parses as valid YAML, with no duplicate mapping key at any level;
///  2. no line contains a tab character (indentation must use spaces);
///  3. every 'hymn' / 'marialHymns', 'psalm', 'commons' and 'prefaceList' code
///     points to an existing file under assets/hymns, assets/psalms,
///     assets/calendar_data/commons or assets/mass_missal/prefaces.

const _assets = 'assets';

/// YAML key -> directory (under assets/) holding the files its codes name.
const _referenceDirs = <String, String>{
  'commons': 'calendar_data/commons',
  'hymn': 'hymns',
  'marialHymns': 'hymns',
  'psalm': 'psalms',
  'prefaceList': 'mass_missal/prefaces',
};

/// Collects (key, code, line) for every reference key found at any depth.
void _collectReferences(YamlNode node, List<(String, String, int)> out) {
  if (node is YamlMap) {
    for (final entry in node.nodes.entries) {
      final key = (entry.key as YamlNode).value;
      final value = entry.value;
      if (_referenceDirs.containsKey(key)) {
        final scalars = value is YamlList ? value.nodes : [value];
        for (final scalar in scalars) {
          if (scalar is YamlScalar &&
              scalar.value is String &&
              (scalar.value as String).isNotEmpty) {
            out.add((
              key as String,
              scalar.value as String,
              scalar.span.start.line + 1
            ));
          }
        }
      }
      _collectReferences(value, out);
    }
  } else if (node is YamlList) {
    for (final item in node.nodes) {
      _collectReferences(item, out);
    }
  }
}

void main() {
  final files = Directory(_assets)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.yaml'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  final parsed = <String, YamlNode>{};
  final syntaxIssues = <String>[];

  setUpAll(() {
    for (final file in files) {
      try {
        parsed[file.path] = loadYamlNode(file.readAsStringSync());
      } on YamlException catch (e) {
        // Duplicate mapping keys are reported by the parser as a YamlException.
        final line = e.span == null ? '?' : '${e.span!.start.line + 1}';
        syntaxIssues.add('${file.path}: line $line, ${e.message}');
      }
    }
  });

  test('the assets contain YAML files', () {
    expect(files.length, greaterThan(1000));
  });

  test('every YAML file parses, with no duplicate key', () {
    expect(syntaxIssues, isEmpty);
  });

  test('no YAML file contains a tab character', () {
    final issues = <String>[];
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final column = lines[i].indexOf('\t');
        if (column >= 0) {
          issues.add('${file.path}: line ${i + 1}, column ${column + 1}');
        }
      }
    }
    expect(issues, isEmpty);
  });

  test('every hymn, psalm, common and preface code has a matching file', () {
    final issues = <String>[];
    final existing = <String, bool>{};
    for (final entry in parsed.entries) {
      final refs = <(String, String, int)>[];
      _collectReferences(entry.value, refs);
      for (final (key, code, line) in refs) {
        final path = '$_assets/${_referenceDirs[key]}/$code.yaml';
        if (!existing.putIfAbsent(path, () => File(path).existsSync())) {
          issues.add('${entry.key}: line $line, $key code \'$code\' has no '
              'matching file');
        }
      }
    }
    expect(issues, isEmpty);
  });
}
