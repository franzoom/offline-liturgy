import 'dart:developer';

import '../../classes/mass_class.dart';
import '../../tools/data_loader.dart';
import '../../tools/yaml_map_loader.dart';

/// Extracts Mass data from a YAML file.
///
/// Returns a [Masses] instance parsed from the `mass` key of the file.
/// Returns an empty [Masses] if the file is missing or unparseable.
/// The effective [precedence] limits which proper readings are available.
Future<Masses> massExtract(
  String relativePath,
  DataLoader dataLoader, {
  int? precedence,
}) async {
  final data = await loadYamlMap(relativePath, dataLoader);
  if (data == null) return Masses();

  try {
    final masses = Masses.fromJson(data);
    for (final mass in masses.masses ?? const <Mass>[]) {
      final parts = mass.readingParts;
      if (parts != null) {
        mass.readingParts = properPartsAtRank(
          parts,
          precedence,
          readingsOnlyAtSolemnity: mass.readingsOnlyAtSolemnity,
        );
      }
    }
    return masses;
  } catch (e) {
    log('Error during massExtract for $relativePath',
        name: 'MassExtract', level: 1000, error: e);
    return Masses();
  }
}
