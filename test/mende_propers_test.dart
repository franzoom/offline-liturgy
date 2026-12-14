import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  final loader = FileSystemDataLoader();

  setUpAll(() async => data = await LiturgyData.load());

  Map<int, List<String>> day(int month, int date, [String location = 'mende']) {
    final when = DateTime(2026, month, date);
    return getCalendar(
      Calendar(),
      when,
      location,
      data,
    ).getDayContent(when)!.feastList;
  }

  test('Mende belongs to France without separate town or church entries', () {
    expect(data.locationData['mende']!.parent, 'france');
    expect(
      data.locationData.keys.where((id) => id.startsWith('mende_')),
      isEmpty,
    );
  });

  test(
    'diocesan rank stays distinct from a local feast or solemnity',
    () async {
      expect(
        day(1, 14)[11],
        contains('mende/firmin_and_the_holy_bishops_of_mende'),
      );
      expect(day(6, 16)[12], contains('mende/ilpidius_of_brioude_martyr'));
      expect(
        day(8, 21)[8],
        contains('mende/privatus_of_mende_bishop_and_martyr'),
      );
      expect(
        day(10, 10)[8],
        contains('mende/anniversary_of_the_dedication_of_the_cathedral'),
      );
      final cathedral = await loader.loadYaml(
        'calendar_data/sanctoral/mende/anniversary_of_the_dedication_of_the_cathedral.yaml',
      );
      expect(cathedral, contains('solennité à la cathédrale'));
      expect(cathedral, contains('dedicace_inside'));
      expect(cathedral, contains('dedicace_outside'));
    },
  );

  test('Saint Louvent has one Mende celebration, on October 21', () {
    const louvent = 'mende/louvent_of_saint_privat_martyr';
    expect(day(10, 21)[11], contains(louvent));
    expect(
      day(10, 22).values.expand((values) => values),
      isNot(contains(louvent)),
    );
    expect(
      day(10, 21, 'france').values.expand((values) => values),
      isNot(contains(louvent)),
    );
  });

  test('Mende does not duplicate the inherited celebration of Bernadette', () {
    expect(
      day(2, 18).values
          .expand((values) => values)
          .where((code) => code.endsWith('/bernadette_soubirous_virgin')),
      ['mende/bernadette_soubirous_virgin'],
    );
    expect(
      day(2, 18, 'france')[12],
      contains('france/bernadette_soubirous_virgin'),
    );
  });
}
