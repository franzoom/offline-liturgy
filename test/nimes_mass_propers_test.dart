import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  final cases = [
    (DateTime(2025, 1, 4), 'ferreol_of_uzes_bishop', 'Ferréol'),
    (DateTime(2025, 1, 14), 'pierre_de_castelnau_martyr', 'Pierre'),
    (DateTime(2029, 4, 14), 'benezet_of_avignon', 'Benoît'),
    (DateTime(2025, 5, 20), 'baudile_of_nimes_martyr', 'Baudile'),
    (DateTime(2025, 9, 25), 'castor_of_apt_bishop', 'Castor'),
  ];
  for (final (date, id, fragment) in cases) {
    test('proper Mass for $id', () async {
      final calendar = getCalendar(Calendar(), date, 'nimes', data);
      final local = (await massDetection(calendar, date, loader))
          .values
          .firstWhere((c) => c.celebrationCode == 'nimes/$id');
      final mass = await massExport(local);
      expect(mass.collect?.first, contains(fragment));
      expect(mass.entranceAntiphon?.first.content, isNotEmpty);
      expect(mass.offeringPrayer?.first, isNotEmpty);
      expect(mass.communionAntiphon?.first.content, isNotEmpty);
      expect(mass.prayerAfterCommunion?.first, isNotEmpty);
    });
  }
}
