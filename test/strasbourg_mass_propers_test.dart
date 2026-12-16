import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  for (final (month, day, slug, collect) in [
    (1, 27, 'amarinus_of_clermont_abbot_and_martyr', 'Fais grandir'),
    (7, 21, 'arbogast_of_strasbourg_bishop', 'maître du temps'),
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
      if (slug == 'arbogast_of_strasbourg_bishop') {
        expect(mass.prefaceList?.first.data?.content, contains('ténèbres'));
        expect(mass.solemnBlessingList?.first.hymnData?.content,
            contains('Dieu vous protège et vous garde'));
      }
      expect(mass.readingParts?.map((e) => e.partType),
          containsAllInOrder(['READING_1', 'PSALM', 'GOSPEL']));
    });
  }
  test('Saint Gall keeps the three printed readings and own acclamation',
      () async {
    final date = DateTime(2026, 10, 16);
    final calendar = getCalendar(Calendar(), date, 'strasbourg', data);
    final masses = await massDetection(calendar, date, loader);
    final entry = masses.values
        .firstWhere((item) => item.celebrationCode == 'strasbourg/gall_abbot');
    final mass = await massExport(
        entry.copyWith(massReadingSource: MassReadingSource.proper));
    final parts = mass.readingParts!;
    expect((parts[0].partContents.first as MassReading).biblicalRef,
        'Gn 12, 1-4a');
    final psalm = parts[1].partContents.first as MassPsalm;
    expect(psalm.biblicalRef, 'Ps 113B (115), 3-4, 5-6, 7ab.8, 9-10');
    expect(psalm.chorus!.first.content, contains('bénédiction'));
    final gospel = parts[2].partContents.first as MassGospel;
    expect(gospel.biblicalRef, 'Mt 19, 27-29');
    expect(gospel.acclamationAntiphonReference, 'cf. Ps 83, 5a.6');
  });
}
