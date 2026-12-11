import 'dart:io';

import 'package:offline_liturgy/classes/psalms_class.dart';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('filtering preserves the exact text of every bundled psalm', () {
    final oldFilter = RegExp(r'\n?(\{[^}]+\})?\[.*?\]', dotAll: true);
    for (final file in Directory(
      'assets/psalms',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.yaml')) continue;
      final yaml = loadYaml(file.readAsStringSync());
      if (yaml is! YamlMap || yaml['content'] is! String) continue;
      final psalm = Psalm(content: yaml['content'] as String);
      expect(
        psalm.withoutImprecatoryVerses().content,
        psalm.content.replaceAll(oldFilter, ''),
        reason: file.path,
      );
    }
  });

  test('does not infer verse numbers from gaps inside or outside a block', () {
    const psalm = Psalm(
      content: '{2}🌞 Gardé.\n[{4}Omis.\n{6}Omis.]\n{9}Gardé.',
    );
    final filtered = psalm.withoutImprecatoryVerses();
    expect(filtered.content, '{2}🌞 Gardé.\n{9}Gardé.');
    final omission = filtered.imprecatoryOmissions.single;
    expect(omission.verseNumbers, [4, 6]);
    expect(omission.offset, '{2}🌞 Gardé.'.length);
    expect(
      filtered.withoutImprecatoryVerses().imprecatoryOmissions,
      same(filtered.imprecatoryOmissions),
    );
    expect(
      const Psalm(content: '{2}Gardé.\n{9}Gardé.')
          .withoutImprecatoryVerses()
          .imprecatoryOmissions,
      isEmpty,
    );
  });

  test(
    'variants keep their own numbering; unknown numbers are not invented',
    () {
      const psalm = Psalm(
        content: '[Omis.]\n{2}Gardé.',
        hebrew: Psalm(content: '{3}Gardé.[Omis.]\n{4}Gardé.'),
      );
      final filtered = psalm.withoutImprecatoryVerses();
      expect(filtered.content, '\n{2}Gardé.');
      expect(filtered.imprecatoryOmissions, isEmpty);
      final hebrew = filtered.hebrew!;
      expect(hebrew.content, '{3}Gardé.\n{4}Gardé.');
      expect(hebrew.imprecatoryOmissions.single.verseNumbers, [3]);
      expect(
        hebrew.withLatin(null).imprecatoryOmissions,
        same(hebrew.imprecatoryOmissions),
      );
    },
  );

  test('Tierce transmits both Psalm 58 omissions only when filtered', () async {
    final day = DateTime(2024, 4, 12);
    final data = await LiturgyData.load();
    final calendar = getCalendar(Calendar(), day, 'france', data);
    final contexts = await middleOfDayDetection(
      calendar,
      day,
      FileSystemDataLoader(),
    );
    final context = contexts.values.first;
    Future<Psalm> resolve(bool show) async {
      final office = await middleOfDayExport(
        context.copyWith(showImprecatoryVerses: show),
      );
      return office.psalmodyTierce!
          .singleWhere((p) => p.psalm == 'PSALM_58')
          .psalmData!;
    }

    final full = await resolve(true);
    final filtered = await resolve(false);
    expect(full.imprecatoryOmissions, isEmpty);
    expect(full.content, contains('{12}['));
    expect(filtered.imprecatoryOmissions.map((o) => o.verseNumbers), [
      [6, 7, 8, 9],
      [12, 13, 14, 15, 16],
    ]);
    final [first, second] = filtered.imprecatoryOmissions;
    final beforeFirst = filtered.content.substring(0, first.offset);
    final beforeSecond = filtered.content.substring(
      first.offset,
      second.offset,
    );
    final afterSecond = filtered.content.substring(second.offset);
    expect(beforeFirst, contains('Dieu d’Israël'));
    expect(beforeFirst, isNot(contains('païens')));
    expect(beforeSecond, matches(RegExp(r'^\s*\{10\}.*\{11\}', dotAll: true)));
    expect(afterSecond, matches(r'^\s*\{17\}'));
  });
}
