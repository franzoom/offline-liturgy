// Where Ascension is moved to Sunday (Canada), the Wednesday to Saturday of
// the 6th week of Easter are read from easter_6_D_before_ascension.yaml. Their
// Masses had readings but no prayers. The Missal gives these days the same
// prayers as easter_6_D.yaml, except for the collects of Friday and Saturday.

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

/// Days whose own collect still has to be entered from the Missal: remove a
/// code from this set once its collect is in the file.
const _missingCollects = {
  'easter_6_5_before_ascension',
  'easter_6_6_before_ascension',
};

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
      expect(
          mass.collect, _missingCollects.contains(code) ? isNull : isNotEmpty);
    });
  }
}
