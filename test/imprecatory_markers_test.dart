import 'dart:io';

import 'package:offline_liturgy/classes/psalms_class.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

String filtered(String content) =>
    Psalm(content: content).withoutImprecatoryVerses().content;

String asset(String code) =>
    (loadYaml(File('assets/psalms/$code.yaml').readAsStringSync())
        as YamlMap)['content'] as String;

void main() {
  test('Psalm 58 names both omitted passages, each on its own line', () {
    final text = filtered(asset('PSALM_58'));
    // The first passage starts inside verse 6
    expect(text, contains(':\n[6–9]\n\n{10}'));
    expect(text, contains('adversaires.\n\n[12–16]\n\n{17}'));
  });

  test('a passage starting or ending mid-line gets its own line', () {
    expect(filtered('{2}Avant, [fin.\n{3}Suite.] Après.'),
        '{2}Avant, \n[2–3]\n Après.');
    expect(filtered('{2}Avant.\n{3}[Seul.]\n{4}Après.'),
        '{2}Avant.\n[3]\n{4}Après.');
  });

  test('a passage without verse number just disappears', () {
    expect(filtered('[Sans numéro.]\nTexte.'), '\nTexte.');
  });

  test('filtering twice gives the same text, over every psalm', () {
    for (final file in Directory('assets/psalms')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.yaml'))) {
      final yaml = loadYaml(file.readAsStringSync()) as YamlMap;
      final once = filtered(yaml['content']?.toString() ?? '');
      expect(filtered(once), once, reason: file.path);
    }
  });
}
