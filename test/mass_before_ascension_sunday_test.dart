// Where Ascension is moved to Sunday (Canada), the Wednesday to Saturday of
// the 6th week of Easter are read from easter_6_D_before_ascension.yaml. Their
// Masses had readings but no prayers. The Missal gives these days the same
// prayers as easter_6_D.yaml, except for the collects of Friday and Saturday,
// and the paschal prefaces instead of those of the Ascension.

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

void main() {
  late LiturgyData data;
  late DataLoader dataLoader;
  late Calendar calendar;

  setUpAll(() async {
    data = await LiturgyData.load();
    dataLoader = FileSystemDataLoader();
    calendar = getCalendar(Calendar(), DateTime(2026, 1, 1), 'canada', data);
  });

  // Ascension Sunday is May 17 in 2026.
  for (final day in [13, 14, 15, 16]) {
    final date = DateTime(2026, 5, day);
    final code = 'easter_6_${date.weekday}_before_ascension';

    test('$code has the prayers of its Mass', () async {
      final masses = await massDetection(calendar, date, dataLoader);
      final context =
          masses.values.firstWhere((c) => c.celebrationCode == code);
      final mass = await massExport(context);

      expect(mass.entranceAntiphon, isNotEmpty);
      expect(mass.offeringPrayer, isNotEmpty);
      expect(mass.communionAntiphon, isNotEmpty);
      expect(mass.prayerAfterCommunion, isNotEmpty);
      expect(mass.collect, isNotEmpty);
      expect(mass.prefaceList, isNotEmpty);
      for (final preface in mass.prefaceList!) {
        expect(preface.data, isNotNull, reason: preface.code);
      }
    });
  }
}
