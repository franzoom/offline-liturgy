import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  Map<int, List<String>> day(int month, int date,
      [String location = 'coutances']) {
    final when = DateTime(2026, month, date);
    return getCalendar(Calendar(), when, location, data)
        .getDayContent(when)!
        .feastList;
  }

  test('Coutances has one diocesan location and no shrine subcalendar', () {
    expect(data.locationData['coutances']!.parent, 'france');
    expect(data.validatedLocationIds, isNot(contains('coutances')));
    expect(data.locationData.keys.where((id) => id.startsWith('coutances_')),
        isEmpty);
  });

  test('diocesan feast and memorial ranks do not import local solemnities', () {
    expect(day(9, 22)[8], contains('coutances/laud_of_coutances_bishop'));
    expect(
        day(10, 16)[11], contains('coutances/dedication_of_mont_saint_michel'));
    expect(day(10, 16, 'france').values.expand((values) => values),
        isNot(contains('coutances/dedication_of_mont_saint_michel')));
  });

  test(
      'transferred Roman feasts keep their original proper and are not duplicated',
      () {
    const becket = 'roman/thomas_becket_bishop';
    const brebeuf =
        'roman/john_de_brebeuf_isaac_jogues_priests_and_companions_martyrs';
    expect(day(7, 7)[12], contains(becket));
    expect(
        day(12, 29).values.expand((values) => values), isNot(contains(becket)));
    expect(day(9, 25)[11], contains(brebeuf));
    expect(day(10, 19).values.expand((values) => values),
        isNot(contains(brebeuf)));
  });
}
