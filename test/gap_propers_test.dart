import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  Future<CelebrationContext> at(int month, int day, String slug) async {
    final date = DateTime(2026, month, day);
    final calendar = getCalendar(Calendar(), date, 'gap', data);
    return (await massDetection(
      calendar,
      date,
      loader,
    ))
        .values
        .firstWhere((c) => c.celebrationCode == 'gap/$slug');
  }

  test(
    'Gap remains hidden until the successive parts of its proper are complete',
    () {
      expect(data.validatedLocationIds, isNot(contains('gap')));
      expect(data.locationData['gap']!.parent, 'france');
      expect(
        data.locationData.keys.where((id) => id.startsWith('gap_')),
        isEmpty,
      );
    },
  );

  test('February 3 remains optional in the diocese', () async {
    final c = await at(2, 3, 'teridius_and_saint_remedius_bishops');
    expect(c.precedence, 12);
    final day = await massExport(c);
    final proper = await massExport(
      c.copyWith(massReadingSource: MassReadingSource.proper),
    );
    expect(
      (day.readingParts!.first.partContents.first as MassReading).biblicalRef,
      isNot('Ez 34, 11-16'),
    );
    expect(
      (proper.readingParts!.first.partContents.first as MassReading)
          .biblicalRef,
      'Ez 34, 11-16',
    );
    expect(proper.collect!.first, contains('Lui qui vit et règne'));
  });

  for (final (month, day, slug, first, second, gospel) in [
    (
      4,
      20,
      'marcellinus_of_embrun_bishop',
      'Ac 13, 46-49',
      '1 Th 1, 2-6.9b-10',
      'Mc 16, 15-20',
    ),
    (
      5,
      1,
      'our_lady_of_laus',
      'Ap 11, 19a ; 12, 1-6a.10ab',
      'Ep 2, 1-10',
      'Lc 1, 39-56',
    ),
    (
      9,
      19,
      'arnolphus_of_gap_bishop',
      'Is 61, 1-3a',
      '1 Th 2, 2b-8',
      'Jn 10, 11-16',
    ),
    (
      9,
      21,
      'anniversary_of_the_dedication_of_the_cathedral',
      'Is 28, 16-17',
      '1 Co 3, 9c-11.16-17',
      'Lc 6, 46-49',
    ),
  ]) {
    test(
      'Diocesan first-reading choice and local second reading for $slug',
      () async {
        final c = await at(month, day, slug);
        expect(c.precedence, 8);
        final feast = await massExport(c);
        expect(feast.collect?.first, isNotEmpty);
        expect(feast.readingParts!.map((p) => p.partType), [
          'READING_1',
          'PSALM',
          'GOSPEL',
        ]);
        expect(
          feast.readingParts!.first.partContents.cast<MassReading>().map(
                (p) => p.biblicalRef,
              ),
          [first, second],
        );
        final feastGospel =
            feast.readingParts!.last.partContents.first as MassGospel;
        expect(feastGospel.biblicalRef, gospel);
        expect(feastGospel.acclamationAntiphon, isNotEmpty);
        expect(feastGospel.content, isNot(contains('Acclamons la Parole')));
        final solemnity = await massExport(c.copyWith(precedence: 4));
        final parts = solemnity.readingParts!;
        expect(parts.map((p) => p.partType), [
          'READING_1',
          'PSALM',
          'READING_2',
          'GOSPEL',
        ]);
        expect(parts.first.partContents, hasLength(1));
        expect(
          (parts[2].partContents.single as MassReading).biblicalRef,
          second,
        );
        if (slug == 'our_lady_of_laus') {
          expect(feast.prefaceList!.first.code, 'gap_our_lady_of_laus');
          expect(
            feast.prefaceList!.first.data!.title,
            contains('mère de la réconciliation'),
          );
          final canticle = parts[1].partContents.single as MassPsalm;
          expect(canticle.chorus!.first.chorusRef, 'Lc 1, 42');
          expect(canticle.content!.split('\n\n'), hasLength(3));
        }
      },
    );
  }

  test('Pélade uses his collect and retains fallback readings', () async {
    final c = await at(1, 7, 'peladius_of_embrun_bishop');
    final mass = await massExport(c);
    expect(
      mass.collect!.first,
      contains('saint Pélade admirable sur la terre'),
    );
    expect(mass.readingParts?.last.partType, 'GOSPEL');
    expect(mass.collect!.first.split('\n'), hasLength(2));
  });
}
