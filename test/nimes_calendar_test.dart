import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  test('Nîmes is loaded but excluded from the location picker', () {
    expect(data.locationData, contains('nimes'));
    expect(data.validatedLocationIds, isNot(contains('nimes')));
  });

  final cases = [
    (DateTime(2025, 1, 4), 'ferreol_of_uzes_bishop', 11),
    (DateTime(2025, 1, 14), 'pierre_de_castelnau_martyr', 12),
    (DateTime(2029, 4, 14), 'benezet_of_avignon', 12),
    (DateTime(2025, 5, 20), 'baudile_of_nimes_martyr', 11),
    (DateTime(2025, 9, 25), 'castor_of_apt_bishop', 11),
  ];

  for (final (date, slug, rank) in cases) {
    test('Diocesan rank of $slug', () {
      final calendar = getCalendar(Calendar(), date, 'nimes', data);
      expect(
        calendar.getDayContent(date)!.feastList[rank],
        contains('nimes/$slug'),
      );
      final france = getCalendar(Calendar(), date, 'france', data);
      expect(
        france.getDayContent(date)!.feastList.values.expand((e) => e),
        isNot(contains('nimes/$slug')),
      );
    });
  }
}
