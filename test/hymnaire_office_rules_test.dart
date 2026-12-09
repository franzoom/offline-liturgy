import 'dart:convert';
import 'dart:io';

import 'package:offline_liturgy/tools/hymnaire_office_rules.dart';
import 'package:offline_liturgy/tools/hymnaire_catalog.dart';
import 'package:offline_liturgy/tools/data_loader.dart';
import 'package:test/test.dart';

void main() {
  List<String> select(
    String day,
    String hour,
    String season,
    String code, {
    String? ferial,
    int? rank = 13,
    int? week = 1,
    String? type,
    bool? night,
  }) =>
      HymnaireOfficeRules.select(
        date: DateTime.parse(day),
        office: hour,
        liturgicalTime: season,
        celebrationCode: code,
        ferialCode: ferial,
        precedence: rank,
        psalterWeek: week,
        celebrationType: type,
        readingsAtNight: night,
      );

  test('December 17 changes the Advent hymns and middle-hour text', () {
    expect(select('2026-12-16', 'vespers', 'advent', 'advent_3_3'),
        ['hs-p001-01']);
    expect(select('2026-12-17', 'morning', 'advent', 'advent-17_3_4'),
        ['hs-p008-01']);
    expect(
        select('2026-12-16', 'sexte', 'advent', 'advent_3_3'), ['hs-p004-01']);
    expect(select('2026-12-17', 'sexte', 'advent', 'advent-17_3_4'),
        ['hs-p008-02:hs-p120-01']);
  });

  test('Christmas before and from Epiphany, and baptismal Vespers differ', () {
    expect(select('2027-01-02', 'vespers', 'christmas', 'christmas-2_1_6'),
        ['hs-p009-01']);
    expect(select('2027-01-03', 'vespers', 'christmas', 'roman/epiphany'),
        ['hs-p020-01']);
    expect(select('2027-01-04', 'vespers', 'christmas', 'christmas_2_1'),
        ['hs-p020-01']);
    expect(
        select(
            '2027-01-01', 'morning', 'christmas', 'roman/mary_mother_of_god'),
        ['hs-p019-02']);
    expect(
        select('2027-01-10', 'vespers1', 'christmas',
            'roman/baptism_of_the_lord_sunday'),
        ['hs-p023-02']);
    expect(
        select('2027-01-10', 'vespers2', 'christmas',
            'roman/baptism_of_the_lord_sunday'),
        ['hs-p025-01']);
    expect(
        select('2027-01-10', 'vespers', 'christmas',
            'roman/baptism_of_the_lord_sunday'),
        isEmpty);
  });

  test('Lent Compline follows the exact weekly alternation of folio 44', () {
    expect(select('2027-02-10', 'compline', 'lent', 'lent_0_3'), isEmpty);
    expect(
        select('2027-02-11', 'compline', 'lent', 'lent_0_4'), ['hs-p028-03']);
    expect(
        select('2027-02-14', 'compline', 'lent', 'lent_1_0'), ['hs-p028-02']);
    expect(
        select('2027-02-21', 'compline', 'lent', 'lent_2_0'), ['hs-p028-03']);
    expect(
        select('2027-03-08', 'compline', 'lent', 'lent_4_1'), ['hs-p028-03']);
    expect(
        select('2027-03-15', 'compline', 'lent', 'lent_5_1'), ['hs-p028-02']);
    expect(select('2027-03-15', 'vespers', 'lent', 'lent_5_1'),
        ['hs-p028-01', 'hs-p035-01']);
  });

  test('Palm Sunday and the Triduum preserve source exceptions', () {
    expect(select('2027-03-21', 'vespers1', 'holyweek', 'lent_6_0'),
        ['hs-p035-01']);
    expect(select('2027-03-21', 'none', 'holyweek', 'lent_6_0'),
        ['hs-p034-02', 'hs-p038-01']);
    expect(
        select('2027-03-25', 'tierce', 'holyweek', 'lent_6_4'), ['hs-p033-01']);
    expect(select('2027-03-26', 'readings', 'holyweek', 'lent_6_5'),
        ['hs-p036-01']);
    expect(
        select('2027-03-26', 'tierce', 'holyweek', 'lent_6_5'), ['hs-p040-01']);
    expect(
        select('2027-03-27', 'tierce', 'holyweek', 'lent_6_6'), ['hs-p040-01']);
    expect(select('2027-03-27', 'readings', 'holyweek', 'lent_6_6'),
        ['hs-p042-01']);
    expect(select('2027-03-27', 'vespers2', 'holyweek', 'lent_6_6'),
        ['hs-p044-01']);
  });

  test('Paschal options, shifted Ascension, and Pentecost proper tone', () {
    expect(select('2027-03-29', 'vespers', 'paschaloctave', 'easter_1_1'),
        ['hs-p045-01']);
    expect(
        select('2027-05-07', 'vespers', 'paschaltime',
            'easter_6_5_before_ascension'),
        ['hs-p045-01', 'hs-p046-01']);
    expect(select('2027-05-06', 'vespers1', 'paschaltime', 'roman/ascension'),
        ['hs-p055-01']);
    expect(select('2027-05-07', 'vespers', 'paschaltime', 'easter_6_5'),
        ['hs-p056-01']);
    expect(select('2027-05-10', 'none', 'paschaltime', 'easter_7_1'),
        ['hs-p054-01']);
    expect(select('2027-05-16', 'none', 'paschaltime', 'roman/pentecost'),
        ['hs-p065-01:hs-p054-01']);
  });

  test('first and second Ordinary Sundays, readings at night or by day', () {
    expect(select('2027-02-07', 'vespers1', 'ot', 'ot_5_0', week: 1, rank: 6),
        ['hs-p087-01', 'hs-p088-01']);
    expect(select('2027-02-07', 'vespers2', 'ot', 'ot_5_0', week: 1, rank: 6),
        ['hs-p094-01']);
    expect(
        select('2027-01-17', 'readings', 'ot', 'ot_2_0', week: 2, night: true),
        ['hs-p115-01']);
    expect(
        select('2027-01-17', 'readings', 'ot', 'ot_2_0', week: 2, night: false),
        ['hs-p116-02', 'hs-p116-01']);
    expect(select('2027-01-18', 'morning', 'ot', 'ot_2_1', week: 2),
        ['hs-p123-01']);
  });

  test('rank selects the tone, not psalter parity', () {
    final cases = {
      3: ('p091-02', 'p142-02'),
      5: ('p092-01', 'p142-03'),
      10: ('p092-02', 'p143-01'),
      13: ('p092-03', 'p143-02'),
    };
    for (final entry in cases.entries) {
      final (tierce, compline) = entry.value;
      expect(
          select('2027-01-18', 'tierce', 'ot', 'ot_2_1',
              rank: entry.key, week: 2),
          ['hs-$tierce', 'hs-p119-01']);
      expect(
          select('2027-01-18', 'compline', 'ot', 'ot_2_1',
              rank: entry.key, week: 2),
          ['hs-$compline', 'hs-p144-01']);
    }
    expect(select('2027-01-17', 'compline', 'ot', 'ot_2_0', rank: 6),
        ['hs-p142-01', 'hs-p144-01']);
    expect(
        HymnaireOfficeRules.melodyModelFor(
            occurrenceId: 'hs-p144-01',
            date: DateTime(2027, 1, 17),
            liturgicalTime: 'ot',
            precedence: 6),
        'hs-p142-01');
    expect(
        HymnaireOfficeRules.melodyModelFor(
            occurrenceId: 'hs-p065-01:hs-p054-01',
            date: DateTime(2027, 5, 16),
            liturgicalTime: 'paschaltime'),
        'hs-p064-01');
  });

  test('unknown propers and a generic middle office do not get a wrong hymn',
      () {
    expect(
        select('2027-01-25', 'morning', 'ot', 'roman/conversion_of_pauls',
            ferial: 'ot_3_1', rank: 7),
        isEmpty);
    expect(select('2027-01-25', 'middleday', 'ot', 'ot_3_1'), isEmpty);
    expect(
        select('2027-11-02', 'compline', 'ot',
            'roman/commemoration_of_all_the_faithful_departed',
            rank: 3),
        isEmpty);
    expect(
        select('2027-05-30', 'morning', 'ot', 'roman/corpus_domini',
            ferial: 'ot_9_0', rank: 3),
        ['hs-p073-01']);
  });

  test('all borrowed texts resolve in the catalog without a false score',
      () async {
    final catalog = await HymnaireCatalog.load(FileSystemDataLoader());
    final cases = [
      ('2026-12-16', 'advent', 'advent_3_3', 'hs-p004-01'),
      ('2026-12-17', 'advent', 'advent-17_3_4', 'hs-p004-01'),
      ('2026-12-25', 'nativity', 'roman/nativity', 'hs-p006-01'),
      ('2027-01-03', 'christmas', 'roman/epiphany', 'hs-p023-01'),
      ('2027-05-16', 'paschaltime', 'roman/pentecost', 'hs-p064-01'),
    ];
    for (final (day, season, code, model) in cases) {
      final borrowed = [
        for (final hour in ['tierce', 'sexte', 'none'])
          ...select(day, hour, season, code).where((id) => id.contains(':')),
      ];
      expect(borrowed.length, greaterThanOrEqualTo(2), reason: code);
      for (final id in borrowed) {
        expect(catalog.occurrence(id)?['hymneId'], isA<String>(), reason: id);
        expect(catalog.scoreAssetForOccurrence(id), isNull, reason: id);
        final actual = HymnaireOfficeRules.melodyModelFor(
          occurrenceId: id,
          date: DateTime.parse(day),
          liturgicalTime: season,
          celebrationCode: code,
        );
        expect(actual, model, reason: id);
        expect(catalog.scoreAssetForOccurrence(model), isNotNull, reason: id);
      }
    }
  });

  test('mapped occurrence IDs and contextual models exist in the corpus', () {
    final data =
        jsonDecode(File('assets/hymnaire/catalogue.json').readAsStringSync())
            as Map<String, dynamic>;
    final occurrences = data['occurrences'] as Map<String, dynamic>;
    final source =
        File('lib/tools/hymnaire_office_rules.dart').readAsStringSync();
    final ids = RegExp(r'p\d{3}-\d{2}')
        .allMatches(source)
        .map((match) => 'hs-${match.group(0)!}')
        .toSet();
    expect(ids.length, greaterThan(140));
    for (final id in ids) {
      expect(occurrences, contains(id));
    }
  });
}
