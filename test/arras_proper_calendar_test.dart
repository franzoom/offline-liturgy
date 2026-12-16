import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  final loader = FileSystemDataLoader();
  setUpAll(() async => data = await LiturgyData.load());

  Map<int, List<String>> day(int month, int date,
      {String location = 'arras', int year = 2026}) {
    final when = DateTime(year, month, date);
    return getCalendar(Calendar(), when, location, data)
        .getDayContent(when)!
        .feastList;
  }

  test('the diocese appears once and has no separate local calendars', () {
    expect(data.validatedLocationIds, contains('arras'));
    expect(data.locationData['arras']!.parent, 'france');
    expect(
        data.locationData.keys.where((id) => id.startsWith('arras_')), isEmpty);
  });

  test('Arras preserves diocesan ranks and does not add a generic dedication',
      () async {
    expect(day(2, 6)[8], contains('arras/vaast_of_arras_bishop'));
    expect(day(6, 6)[8],
        contains('arras/anniversary_of_the_dedication_of_the_cathedral'));
    expect(day(9, 9)[11], contains('arras/audomar_of_terouenne_bishop'));
    expect(day(8, 7)[12], contains('arras/victricius_of_rouen_bishop'));
    expect(
        day(10, 25)
            .values
            .expand((values) => values)
            .where((code) => code.startsWith('arras/')),
        isEmpty);
    final vaast = await loader
        .loadYaml('calendar_data/sanctoral/arras/vaast_of_arras_bishop.yaml');
    expect(vaast, contains('Solennité à Arras'));
  });

  test('only Arras moves the inherited memorial to 8 February', () {
    const code = 'roman/paul_miki_and_companions_martyrs';
    expect(day(2, 6, year: 2027).values.expand((values) => values),
        isNot(contains(code)));
    expect(day(2, 8, year: 2027)[10], contains(code));
    expect(day(2, 6, location: 'france', year: 2027)[10], contains(code));
  });
}
