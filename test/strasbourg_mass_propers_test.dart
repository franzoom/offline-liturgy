import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  for (final (month, day, slug, collect) in [
    (1, 27, 'amarinus_of_clermont_abbot_and_martyr', 'Fais grandir'),
    (9, 7, 'anniversary_of_the_dedication_of_the_cathedral', 'Chaque année'),
    (12, 13, 'odilia_of_alsace_abbess', 'la source de toute lumière'),
  ]) {
    test('Strasbourg Mass formulary: $slug', () async {
      final date = DateTime(2027, month, day);
      final calendar = getCalendar(Calendar(), date, 'strasbourg', data);
      final masses = await massDetection(calendar, date, loader);
      final entry = masses.values
          .firstWhere((item) => item.celebrationCode == 'strasbourg/$slug');
      final mass = await massExport(entry);
      expect(mass.entranceAntiphon?.first.content, isNotEmpty);
      expect(mass.collect?.first, contains(collect));
      expect(mass.offeringPrayer?.first, isNotEmpty);
      expect(mass.communionAntiphon?.first.content, isNotEmpty);
      expect(mass.prayerAfterCommunion?.first, isNotEmpty);
      expect(mass.readingParts?.map((e) => e.partType),
          containsAllInOrder(['READING_1', 'PSALM', 'GOSPEL']));
    });
  }
}
