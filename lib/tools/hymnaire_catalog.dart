import 'dart:convert';

import 'data_loader.dart';

/// Supplemental Latin hymn corpus, independent of automatic office selection.
/// A partition is only returned for an identified source occurrence.
class HymnaireCatalog {
  final Map<String, dynamic> _corpus;
  final Map<String, dynamic> _translations;

  const HymnaireCatalog._(this._corpus, this._translations);

  static const assetPrefix = 'hymnaire/';

  static Future<HymnaireCatalog> load(DataLoader loader) async {
    Future<Map<String, dynamic>> read(String file) async {
      final result = jsonDecode(await loader.loadJson('$assetPrefix$file'));
      if (result is! Map<String, dynamic> || result['versionSchema'] != 1) {
        throw FormatException('Unsupported hymn catalogue: $file');
      }
      return result;
    }

    return HymnaireCatalog._(
      await read('catalogue.json'),
      await read('traductions-fr.json'),
    );
  }

  Map<String, dynamic>? hymn(String id) => _entry(_corpus, 'hymnes', id);

  Map<String, dynamic>? frenchTranslation(String id) =>
      _entry(_translations, 'hymnes', id);

  Map<String, dynamic>? occurrence(String id) {
    final parts = id.split(':');
    if (parts.length == 1) return _entry(_corpus, 'occurrences', id);
    if (parts.length != 2) return null;
    final parent = _entry(_corpus, 'occurrences', parts.first);
    final text = _entry(_corpus, 'occurrences', parts.last);
    if (parent == null || text?['hymneId'] is! String) return null;
    final relations = (parent['renvois'] as List? ?? const []).whereType<Map>();
    final wanted = relations.any((r) =>
        const {
          'hymnes_heure_médiane',
          'hymnes_heure_médiane_et_complies',
          'textes_de_sexte_et_none'
        }.contains(r['relation']) &&
        (r['occurrencesCibles'] as List? ?? const []).whereType<String>().any(
              (target) =>
                  target == parts.last ||
                  _entry(_corpus, 'occurrences', target)?['hymneId'] ==
                      text?['hymneId'],
            ));
    if (!wanted) return null;
    return Map.unmodifiable({
      ...parent,
      'hymneId': text!['hymneId'],
      'titreSource': text['titreSource'],
      'partitionId': null,
      'partitionAffichableId': null,
      if (parent['type'] == 'ton' &&
          scoreAssetForOccurrence(parts.first) != null)
        'modelOccurrenceId': parts.first,
    });
  }

  /// Returns a melody model only when the printed reference resolves
  /// unambiguously. This is not a score of the hymn's own words.
  String? melodyModelForOccurrence(String id,
      {required Iterable<String> officeOccurrences}) {
    if (scoreAssetForOccurrence(id) != null) return null;
    final info = occurrence(id);
    final explicit = info?['modelOccurrenceId'];
    if (explicit is String && scoreAssetForOccurrence(explicit) != null) {
      return explicit;
    }
    final relations = (info?['renvois'] as List? ?? const []).whereType<Map>();
    final models = <String>{};
    for (final reference in relations) {
      final relation = reference['relation'];
      if (relation != 'mélodie' && relation != 'mélodies_selon_degré') continue;
      for (final target in (reference['occurrencesCibles'] as List? ?? const [])
          .whereType<String>()) {
        if (target != id &&
            scoreAssetForOccurrence(target) != null &&
            (relation != 'mélodies_selon_degré' ||
                officeOccurrences.contains(target))) {
          models.add(target);
        }
      }
    }
    return models.length == 1 ? models.single : null;
  }

  /// A model photographed separately from the main scan, never the own score.
  Map<String, dynamic>? photographedModelForOccurrence(String id) {
    final modelId = occurrence(id)?['modelePhotoId'];
    if (modelId is! String) return null;
    final model = _entry(_corpus, 'modelesPhotos', modelId);
    final path = model?['svg'];
    if (path is! String ||
        !RegExp(r'^scores/[a-z0-9-]+\.svg$').hasMatch(path)) {
      return null;
    }
    return Map.unmodifiable({...model!, 'asset': '$assetPrefix$path'});
  }

  Map<String, dynamic>? scoreForOccurrence(String occurrenceId) {
    final current = occurrence(occurrenceId);
    final scoreId = current?['partitionAffichableId'];
    if (scoreId is! String || current?['hymneId'] is! String) return null;
    final score = _entry(_corpus, 'partitions', scoreId);
    if (score?['hymneChanteId'] != current?['hymneId']) return null;
    return score;
  }

  String? scoreAssetForOccurrence(String occurrenceId) {
    final path = scoreForOccurrence(occurrenceId)?['svg'];
    if (path is! String ||
        !RegExp(r'^scores/[a-z0-9-]+\.svg$').hasMatch(path)) {
      return null;
    }
    return '$assetPrefix$path';
  }

  /// The score to sing, with the selected hymn's own words. For a renvoi,
  /// the source melody is retained but its words are not displayed in place
  /// of this hymn's first strophe. Ambiguous ranks require an office context.
  Map<String, dynamic>? chantScoreForOccurrence(
    String id, {
    Iterable<String> officeOccurrences = const [],
  }) {
    final direct = scoreForOccurrence(id);
    if (direct != null) {
      return Map.unmodifiable(
          {...direct, 'asset': scoreAssetForOccurrence(id)});
    }
    final choices = _entry(_corpus, 'adaptationsPremiereStrophe', id);
    if (choices == null || choices.isEmpty) return null;
    final photoId = occurrence(id)?['modelePhotoId'];
    final model = melodyModelForOccurrence(
      id,
      officeOccurrences: officeOccurrences,
    );
    final target = photoId is String
        ? choices['photo:$photoId']
        : model != null
            ? choices[model]
            : choices.length == 1
                ? choices.values.single
                : null;
    if (target is! String) return null;
    final score = _entry(_corpus, 'partitionsAdaptees', target);
    final path = score?['svg'];
    if (score?['hymneChanteId'] != occurrence(id)?['hymneId'] ||
        path is! String ||
        !RegExp(r'^scores/[a-z0-9-]+[.]svg$').hasMatch(path)) {
      return null;
    }
    return Map.unmodifiable({...score!, 'asset': '$assetPrefix$path'});
  }

  static Map<String, dynamic>? _entry(
    Map<String, dynamic> source,
    String collection,
    String id,
  ) {
    final table = source[collection];
    final entry = table is Map ? table[id] : null;
    return entry is Map<String, dynamic> ? Map.unmodifiable(entry) : null;
  }
}
