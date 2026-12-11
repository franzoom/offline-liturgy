import 'dart:convert';
import 'dart:io';

import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  final loader = FileSystemDataLoader();
  setUpAll(() async => data = await LiturgyData.load());

  Calendar calendar(DateTime date, [String location = 'angers']) =>
      getCalendar(Calendar(), date, location, data);

  Map<int, List<String>> day(int month, int date,
      [String location = 'angers']) {
    final when = DateTime(2026, month, date);
    return calendar(when, location).getDayContent(when)!.feastList;
  }

  test('corrected dates do not duplicate the inherited Roman memorials', () {
    expect(day(1, 15)[12], contains('angers/maurus_abbot'));
    expect(day(1, 5).values.expand((values) => values),
        isNot(contains('angers/maurus_abbot')));
    expect(
        day(8, 2)
            .values
            .expand((values) => values)
            .where((code) => code.endsWith('/peter_julian_eymard_priest')),
        ['angers/peter_julian_eymard_priest']);
    expect(
        day(8, 3)
            .values
            .expand((values) => values)
            .where((code) => code.endsWith('/peter_julian_eymard_priest')),
        isEmpty);
  });

  test('local solemnities do not replace diocesan feasts', () async {
    const code = 'angers/maurice_of_agaune_and_companions_martyrs';
    expect(day(9, 22)[8], contains(code));
    expect(day(10, 22)[8],
        contains('angers/anniversary_of_the_dedication_of_the_cathedral'));
    final eve = DateTime(2026, 9, 21);
    final choices = await vespersDetection(calendar(eve), eve, loader);
    expect(
        choices.values.any((e) =>
            e.celebrationCode == code && e.isFirstVespers && e.isCelebrable),
        isFalse);
  });

  test('Angers appears once in the picker with no local dedication added', () {
    final locations = jsonDecode(
        File('assets/calendar_data/validated_locations.json')
            .readAsStringSync()) as List<dynamic>;
    expect(locations.where((value) => value == 'angers'), hasLength(1));
    expect(
        day(10, 25).values.expand((values) => values).where((code) =>
            code.startsWith('angers/') && code.contains('dedication')),
        isEmpty);
  });

  test('Saint Maurice has the two Mass readings printed in the proper',
      () async {
    const code = 'angers/maurice_of_agaune_and_companions_martyrs';
    final date = DateTime(2026, 9, 22);
    final choices = await massDetection(calendar(date), date, loader);
    final mass = await massExport(
        choices.values.firstWhere((e) => e.celebrationCode == code));
    expect(mass.readingParts!.map((p) => p.partType),
        ['READING_1', 'PSALM', 'READING_2', 'GOSPEL']);
    expect(
        (mass.readingParts![2].partContents.first as MassReading).biblicalRef,
        'Ap 7, 13-17');
  });

  test('Saint Aubin has a distinct Gospel acclamation', () async {
    const code = 'angers/albinus_of_angers_bishop';
    final date = DateTime(2027, 3, 1);
    final choices = await massDetection(calendar(date), date, loader);
    final mass = await massExport(choices.values
        .firstWhere((e) => e.celebrationCode == code)
        .copyWith(massReadingSource: MassReadingSource.proper));
    final psalm = mass.readingParts![1].partContents.first as MassPsalm;
    final gospel = mass.readingParts![2].partContents.first as MassGospel;
    expect(psalm.content, isNot(contains('ACCLAMATION')));
    expect(gospel.acclamationAntiphonReference, 'Jn 10, 14');
    expect(gospel.acclamationAntiphon, contains('Je suis le bon pasteur'));
  });

  test('the diocese uses its own patristic lesson and keeps responsory verses',
      () async {
    const code = 'angers/maurus_abbot';
    final date = DateTime(2027, 1, 15);
    final choices = await readingsDetection(calendar(date), date, loader);
    final office = await readingsExport(
        choices.values.firstWhere((e) => e.celebrationCode == code));
    final reading = office.patristicReading!.first;
    expect(reading.title, contains('GUIGUES'));
    expect(reading.content, contains('méditation'));
    expect(reading.responsory, contains('Dieu,\nplus pénétrante'));
  });

  test('the three transfers stay confined to the Angers calendar', () {
    expect(day(9, 12)[10], contains('roman/john_chrysostom_bishop'));
    expect(day(10, 21)[12], contains('roman/john_paul_ii_pope'));
    expect(day(11, 13)[10], contains('roman/josaphat_kuntsevych_bishop'));
    expect(day(9, 13, 'france')[10], contains('roman/john_chrysostom_bishop'));
  });
}
