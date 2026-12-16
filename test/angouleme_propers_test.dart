import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  final loader = FileSystemDataLoader();

  setUpAll(() async => data = await LiturgyData.load());

  Map<int, List<String>> day(
    int month,
    int date, [
    String location = 'angouleme',
  ]) {
    final when = DateTime(2026, month, date);
    return getCalendar(
      Calendar(),
      when,
      location,
      data,
    ).getDayContent(when)!.feastList;
  }

  test(
    'the cathedral dedication and Cybard keep their diocesan ranks',
    () async {
      const dedication = 'anniversary_of_the_dedication_of_the_cathedral';
      const cybard = 'cybard_of_angouleme_priest';
      expect(day(1, 28)[8], contains('angouleme/$dedication'));
      expect(day(7, 1)[11], contains('angouleme/$cybard'));
      final notice = await loader.loadYaml(
        'calendar_data/sanctoral/angouleme/$cybard.yaml',
      );
      expect(notice, contains('Solennité à la cathédrale'));
      expect(data.locationData['angouleme']!.parent, 'france');
      expect(
        data.locationData.keys.where((id) => id.startsWith('angouleme_')),
        isEmpty,
      );
    },
  );

  test('the new memorials resolve only in Angoulême', () {
    const laRochefoucauld =
        'angouleme/francois_joseph_and_pierre_louis_de_la_rochefoucauld_bishops_and_martyrs';
    const astier = 'angouleme/astier_of_perigord_monk';
    expect(day(9, 2)[11], contains(laRochefoucauld));
    expect(day(10, 5)[12], contains(astier));
    expect(
      day(9, 2, 'france').values.expand((values) => values),
      isNot(contains(laRochefoucauld)),
    );
  });
}
