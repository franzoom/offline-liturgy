import 'dart:convert';
import 'dart:io';

import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  test('the complete corpus is consistent and available offline', () async {
    final loader = FileSystemDataLoader();
    final catalogue = await HymnaireCatalog.load(loader);
    final corpus =
        jsonDecode(await loader.loadJson('hymnaire/catalogue.json')) as Map;
    final hymns = corpus['hymnes'] as Map;
    final occurrences = corpus['occurrences'] as Map;
    expect(hymns, hasLength(136));
    expect(occurrences, hasLength(170));
    expect(
        (corpus['partitions'] as Map).length +
            (corpus['modelesPhotos'] as Map).length,
        85);
    for (final hymn in hymns.keys.cast<String>()) {
      expect(catalogue.hymn(hymn), isNotNull);
      expect(catalogue.frenchTranslation(hymn), isNotNull);
    }
    for (final id in occurrences.keys.cast<String>()) {
      final item = catalogue.occurrence(id)!;
      final hymnId = item['hymneId'];
      if (hymnId is String) {
        expect(catalogue.hymn(hymnId), isNotNull);
      } else {
        expect(item['type'], 'renvoi_collectif');
        expect(item['renvois'], isNotEmpty);
      }
      final score = catalogue.scoreAssetForOccurrence(id);
      if (item['partitionAffichableId'] == null) {
        expect(score, isNull);
      } else {
        expect(score, isNotNull);
        expect(await File('assets/$score').exists(), isTrue);
      }
    }
    expect(catalogue.scoreAssetForOccurrence('hs-p001-01'),
        'hymnaire/scores/conditor-alme-siderum.svg');
    expect(catalogue.scoreAssetForOccurrence('te-lucis-ante-terminum'), isNull);
    expect(catalogue.hymn('unknown'), isNull);
  });

  test('references show a verified model without reusing its words as a score',
      () async {
    final catalog = await HymnaireCatalog.load(FileSystemDataLoader());
    const pentecost = 'hs-p065-01:hs-p053-02';
    expect(catalog.occurrence(pentecost)?['hymneId'],
        catalog.occurrence('hs-p053-02')?['hymneId']);
    expect(catalog.scoreAssetForOccurrence(pentecost), isNull);
    expect(catalog.melodyModelForOccurrence(pentecost, officeOccurrences: []),
        'hs-p064-01');
    expect(catalog.occurrence('hs-p065-01:hs-p004-01'), isNull);
    expect(
        catalog.melodyModelForOccurrence('hs-p144-01', officeOccurrences: []),
        isNull);
    expect(
        catalog.melodyModelForOccurrence('hs-p144-01',
            officeOccurrences: ['hs-p143-01']),
        'hs-p143-01');
    expect(
        catalog.melodyModelForOccurrence('hs-p144-01',
            officeOccurrences: ['hs-p143-01', 'hs-p142-01']),
        isNull);
    expect(catalog.scoreAssetForOccurrence('hs-p019-01'), isNull);
    expect(catalog.photographedModelForOccurrence('hs-p019-01')?['folio'], 224);
    expect(catalog.photographedModelForOccurrence('hs-p019-02')?['folio'], 225);
  });
  test('shared melodies have a playable first strophe for the selected text',
      () async {
    final loader = FileSystemDataLoader();
    final catalogue = await HymnaireCatalog.load(loader);
    final corpus =
        jsonDecode(await loader.loadJson('hymnaire/catalogue.json')) as Map;
    final partitions = corpus['partitionsAdaptees'] as Map;
    final adaptations = corpus['adaptationsPremiereStrophe'] as Map;
    final coverage = <String>{
      for (final p in (corpus['partitions'] as Map).values)
        p['hymneChanteId'] as String,
    };
    expect(partitions, hasLength(103));
    final seenPartitions = <String>{};
    for (final entry in adaptations.entries) {
      final id = entry.key as String;
      final models = entry.value as Map;
      final hymn = catalogue.occurrence(id)!['hymneId'] as String;
      coverage.add(hymn);
      for (final m in models.entries) {
        final score =
            catalogue.chantScoreForOccurrence(id, officeOccurrences: [m.key]);
        expect(score?['hymneChanteId'], hymn, reason: '$id / ${m.key}');
        expect(score?['strophesNotees'], [1]);
        expect(score?['sha256'], partitions[m.value]['sha256']);
        if (seenPartitions.add(m.value as String)) {
          expect(await File('assets/${score!['asset']}').exists(), isTrue);
        }
      }
    }
    expect(coverage, hasLength(136));
    expect(seenPartitions, hasLength(partitions.length));
    expect(catalogue.chantScoreForOccurrence('hs-p144-01'), isNull);
    expect(
        catalogue.chantScoreForOccurrence('hs-p144-01',
            officeOccurrences: ['hs-p143-01', 'hs-p142-01']),
        isNull);
  });
}
