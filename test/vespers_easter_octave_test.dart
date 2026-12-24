// During the Easter Octave each day keeps its own Vespers, without First
// Vespers of the next day — except on Saturday, whose evening is the First
// Vespers of the 2nd Sunday of Easter.

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

void main() {
  late LiturgyData data;
  final dataLoader = FileSystemDataLoader();

  setUpAll(() async => data = await LiturgyData.load());

  Future<List<CelebrationContext>> celebrableVespers(DateTime date) async {
    final calendar = getCalendar(Calendar(), date, 'france', data);
    final vespers = await vespersDetection(calendar, date, dataLoader);
    return vespers.values.where((c) => c.isCelebrable).toList();
  }

  for (final easter in [DateTime(2025, 4, 20), DateTime(2026, 4, 5)]) {
    test('Easter Sunday to Friday ${easter.year}: the day\'s own Vespers',
        () async {
      for (var day = 0; day < 6; day++) {
        final vespers = await celebrableVespers(easter.shift(day));
        expect(vespers.map((c) => c.celebrationCode), ['easter_1_$day']);
        expect(vespers.single.celebrationType, 'vespers2');
      }
    });

    test('Saturday ${easter.year}: First Vespers of the 2nd Sunday', () async {
      final vespers = await celebrableVespers(easter.shift(6));
      expect(vespers.map((c) => c.celebrationCode), ['easter_2_0']);
      expect(vespers.single.celebrationType, 'vespers1');

      final office = await vespersExport(vespers.single);
      expect(office.psalmody, hasLength(3));
      expect(office.evangelicAntiphon?['antiphon']?.single,
          startsWith('Le huitième jour, Jésus vint'));
      expect(office.oration?.single, startsWith('Dieu de miséricorde infinie'));
    });
  }
}
