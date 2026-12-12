import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  Future<CelebrationContext> context(int m, int d, String slug) async {
    final date = DateTime(2025, m, d);
    final calendar = getCalendar(Calendar(), date, 'mende', data);
    return (await massDetection(calendar, date, loader))
        .values
        .firstWhere((item) => item.celebrationCode == 'mende/$slug');
  }

  final cases = [
    (
      1,
      14,
      'firmin_and_the_holy_bishops_of_mende',
      'He 13, 7-8.17.20-21',
      'Jn 10, 11-16'
    ),
    (2, 18, 'bernadette_soubirous_virgin', '1 Co 1, 26-31', 'Jn 12, 24-26'),
    (6, 16, 'ilpidius_of_brioude_martyr', 'Sg 3, 1-9', 'Lc 9, 23-26'),
    (
      8,
      21,
      'privatus_of_mende_bishop_and_martyr',
      'Jr 20, 7-9',
      'Mc 16, 15-18'
    ),
    (9, 4, 'fredardus_of_mende_bishop', 'Dt 6, 3-9', 'Mt 5, 13-16'),
    (9, 11, 'veranus_of_vence_bishop', '1 Co 9, 16-19.22-23', 'Mc 1, 14-20'),
    (10, 6, 'enimie_virgin', 'Os 2, 16b.17b.21-22', 'Mt 25, 1-13'),
    (10, 21, 'louvent_of_saint_privat_martyr', '2 Co 4, 7-15', 'Lc 9, 23-26'),
    (10, 25, 'hilary_of_mende_bishop', 'Ez 3, 16-21', 'Jn 10, 11-16'),
    (
      10,
      29,
      'translation_of_the_relics_of_saint_privatus_bishop_and_martyr',
      'Sg 3, 1-9',
      'Lc 9, 23-26'
    ),
    (11, 7, 'urban_v_pope', '1 Th 2, 2b-8', 'Jn 21, 15-17'),
  ];

  for (final (month, day, slug, first, gospel) in cases) {
    test('proper Mass for $slug', () async {
      final c = await context(month, day, slug);
      final m = await massExport(
          c.copyWith(massReadingSource: MassReadingSource.proper));
      expect(m.entranceAntiphon?.first.content, isNotEmpty);
      expect(m.collect?.first, contains('Par Jésus Christ'));
      expect(m.offeringPrayer?.first, isNotEmpty);
      expect(m.communionAntiphon?.first.content, isNotEmpty);
      expect(m.prayerAfterCommunion?.first, isNotEmpty);
      expect(m.prefaceList?.first.data?.content, isNotEmpty);
      expect(m.readingParts?.map((e) => e.partType),
          ['READING_1', 'PSALM', 'GOSPEL']);
      expect(
          (m.readingParts?.first.partContents.first as MassReading).biblicalRef,
          first);
      final psalm = m.readingParts![1].partContents.first as MassPsalm;
      expect(psalm.chorus?.first.content, isNotEmpty);
      final reading = m.readingParts?.last.partContents.first as MassGospel;
      expect(reading.biblicalRef, gospel);
      expect(reading.acclamationAntiphon, isNotEmpty);
      if ([
        'fredardus_of_mende_bishop',
        'enimie_virgin',
        'hilary_of_mende_bishop'
      ].contains(slug)) {
        expect(m.readingParts?.first.partContents, hasLength(2));
      }
    });
  }

  for (final (month, day, slug, second) in [
    (8, 21, 'privatus_of_mende_bishop_and_martyr', '2 Co 12, 11c-15'),
    (9, 4, 'fredardus_of_mende_bishop', 'Col 3, 12-17'),
    (10, 6, 'enimie_virgin', '2 Co 5, 14-17'),
    (10, 25, 'hilary_of_mende_bishop', 'He 13, 7-8.17.20-21'),
  ]) {
    test('only a local solemnity has the second reading — $slug', () async {
      final c = await context(month, day, slug);
      final ordinary = await massExport(
          c.copyWith(massReadingSource: MassReadingSource.proper));
      expect(ordinary.readingParts!.map((p) => p.partType),
          isNot(contains('READING_2')));
      final solemnity = await massExport(c.copyWith(precedence: 4));
      final parts = solemnity.readingParts!;
      expect(parts.map((p) => p.partType),
          ['READING_1', 'PSALM', 'READING_2', 'GOSPEL']);
      expect(parts.first.partContents, hasLength(1));
      expect((parts[2].partContents.single as MassReading).biblicalRef, second);
    });
  }

  test('The completed Mende proper is in the picker', () {
    expect(data.validatedLocationIds, contains('mende'));
  });

  test('dedication reuses the already existing common Mass', () async {
    final c =
        await context(10, 10, 'anniversary_of_the_dedication_of_the_cathedral');
    final m = await massExport(c);
    expect(m.prefaceList?.first.code, 'dedicace_2');
    expect(m.collect?.first, isNotEmpty);
    expect(m.readingParts?.last.partType, 'GOSPEL');
  });
}
