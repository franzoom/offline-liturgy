// Where Ascension is moved to Sunday (Canada), the Wednesday to Saturday of
// the 6th week of Easter are read from easter_6_D_before_ascension.yaml. Their
// Masses have the readings and prayers of easter_6_D.yaml, except for the
// collects of Friday and Saturday, and the paschal prefaces instead of those of
// the Ascension.

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

/// Readings of each day in the lectionary, as published by AELF for Canada.
const _readings = {
  3: [
    'Ac 17, 15.22\u00a0– 18, 1',
    'Ps 148, 1-2, 11-12, 13.14b',
    'Jn 16, 12-15'
  ],
  4: ['Ac 18, 1-8', 'Ps 97 (98), 1, 2-3ab, 3cd-4', 'Jn 16, 16-20'],
  5: ['Ac 18, 9-18', 'Ps 46 (47), 2-3, 4-5, 6-7', 'Jn 16, 20-23a'],
  6: ['Ac 18, 23-28', 'Ps 46 (47), 2-3, 8-9, 10', 'Jn 16, 23b-28'],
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

    test('$code has the prayers and readings of its Mass', () async {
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
      expect([
        for (final part in mass.readingParts!)
          for (final content in part.partContents)
            switch (content) {
              MassReading() => content.biblicalRef,
              MassPsalm() => content.biblicalRef,
              MassGospel() => content.biblicalRef,
            },
      ], _readings[date.weekday]);
    });
  }
}
