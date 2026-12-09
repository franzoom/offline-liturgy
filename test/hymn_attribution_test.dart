import 'package:offline_liturgy/assets/libraries/hymns_library.dart';
import 'package:offline_liturgy/tools/data_loader.dart';
import 'package:test/test.dart';

class _FixtureLoader extends DataLoader {
  @override
  Future<String> load(String relativePath) async {
    return switch (relativePath) {
      'hymns/credited-test.yaml' =>
        '''
title: Exemple
author: Auteur du texte
latin_source: Source latine
french_translation_credit: Traducteur vérifié
content: Texte sans modification
''',
      'hymns/uncredited-test.yaml' =>
        '''
title: Exemple
latin_source: '  '
french_translation_credit: [wrong, shape]
content: Texte sans modification
''',
      _ => '',
    };
  }
}

void main() {
  test('credits distinguish authorship, source, and translation', () async {
    final hymn = (await hymnsLibrary.get('credited-test', _FixtureLoader()))!;
    expect(hymn.author, 'Auteur du texte');
    expect(hymn.latinSource, 'Source latine');
    expect(hymn.frenchTranslationCredit, 'Traducteur vérifié');
    expect(hymn.content, 'Texte sans modification');
    final copied = hymn.withLatin(hymn).withGreek(hymn);
    expect(copied.latinSource, hymn.latinSource);
    expect(copied.frenchTranslationCredit, hymn.frenchTranslationCredit);
  });

  test('missing or malformed optional credits do not hide the hymn', () async {
    final hymn = (await hymnsLibrary.get('uncredited-test', _FixtureLoader()))!;
    expect(hymn.latinSource, isNull);
    expect(hymn.frenchTranslationCredit, isNull);
    expect(hymn.content, 'Texte sans modification');
  });

  test(
    'the two pilot hymns retain their texts and source attributions',
    () async {
      final loader = FileSystemDataLoader();
      final conditor = (await hymnsLibrary.get(
        'conditor-alme-siderum',
        loader,
      ))!;
      final teLucis = (await hymnsLibrary.get(
        'te-lucis-ante-terminum',
        loader,
      ))!;
      expect(conditor.latinSource, contains('IXᵉ'));
      expect(teLucis.latinSource, contains('Vᵉ–VIᵉ'));
      expect(conditor.content, contains('credéntium'));
      expect(teLucis.content, contains('ante términum'));
      expect(conditor.frenchTranslationCredit, isNull);
      expect(teLucis.frenchTranslationCredit, isNull);
    },
  );
}
