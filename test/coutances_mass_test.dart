import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  for (final (month, day, slug, phrase) in [
    (1, 17, 'our_lady_off_pontmain', 'fondement de notre foi'),
    (
      7,
      12,
      'anniversary_of_the_dedication_of_the_cathedral',
      'un peuple saint',
    ),
    (9, 22, 'laud_of_coutances_bishop', 'l’appui de sa prière'),
    (10, 16, 'dedication_of_mont_saint_michel', 'le bienfait de sa protection'),
  ]) {
    test('proper collect and lectionary fallback: $slug', () async {
      final date = DateTime(2025, month, day);
      final calendar = getCalendar(Calendar(), date, 'coutances', data);
      final context = (await massDetection(
        calendar,
        date,
        loader,
      )).values.firstWhere((item) => item.celebrationCode == 'coutances/$slug');
      final mass = await massExport(context);
      final collect = mass.collect!.single;
      expect(collect, contains(phrase));
      expect(collect, endsWith('pour les siècles des siècles.'));
      expect(mass.readingParts?.map((e) => e.partType), contains('GOSPEL'));
      expect(data.validatedLocationIds, isNot(contains('coutances')));
    });
  }

  test('the 2 September readings remain a choice on the memorial', () async {
    final date = DateTime(2025, 9, 2);
    final calendar = getCalendar(Calendar(), date, 'coutances', data);
    final c = (await massDetection(calendar, date, loader)).values.firstWhere(
      (c) =>
          c.celebrationCode ==
          'coutances/francois_lefranc_and_companions_martyrs',
    );
    final weekday = await massExport(
      c.copyWith(massReadingSource: MassReadingSource.day),
    );
    final proper = await massExport(
      c.copyWith(massReadingSource: MassReadingSource.proper),
    );
    expect(
      (weekday.readingParts!.first.partContents.first as MassReading)
          .biblicalRef,
      isNot('1 P 3, 14-17'),
    );
    expect(proper.readingParts!.map((p) => p.partType), [
      'READING_1',
      'PSALM',
      'GOSPEL',
    ]);
    expect(
      proper.readingParts!.map(
        (p) => switch (p.partContents.single) {
          MassReading(:final biblicalRef) ||
          MassPsalm(:final biblicalRef) ||
          MassGospel(:final biblicalRef) => biblicalRef,
        },
      ),
      ['1 P 3, 14-17', 'Ps 125 (126), 1-2ab, 2cd-3, 4-6', 'Jn 15, 18-21'],
    );
    expect(
      (proper.readingParts![1].partContents.single as MassPsalm).content!.split(
        '\n\n',
      ),
      hasLength(3),
    );
    expect(
      proper.offeringPrayer!.single,
      endsWith('Par le Christ, notre Seigneur.'),
    );
    expect(data.validatedLocationIds, isNot(contains('coutances')));
  });

  test('the diocesan bishops’ preface resolves for saint Lô', () async {
    final date = DateTime(2025, 9, 22);
    final calendar = getCalendar(Calendar(), date, 'coutances', data);
    final c = (await massDetection(calendar, date, loader)).values.firstWhere(
      (c) => c.celebrationCode == 'coutances/laud_of_coutances_bishop',
    );
    final mass = await massExport(c);
    expect(
      mass.entranceAntiphon!.single.content,
      contains('dans l’action de grâces'),
    );
    expect(mass.prefaceList!.first.code, 'coutances_holy_bishops');
    expect(
      mass.prefaceList!.first.data!.title,
      contains('Coutances et Avranches'),
    );
  });

  test(
    'the proper readings of saint Louis-Marie resolve when selected',
    () async {
      final date = DateTime(2026, 4, 28);
      final calendar = getCalendar(Calendar(), date, 'coutances', data);
      final c = (await massDetection(calendar, date, loader)).values.firstWhere(
        (c) =>
            c.celebrationCode == 'coutances/louis_grignion_de_montfort_priest',
      );
      final mass = await massExport(
        c.copyWith(massReadingSource: MassReadingSource.proper),
      );
      expect(
        (mass.readingParts![0].partContents.single as MassReading).biblicalRef,
        '1 Co 1, 18-25',
      );
      expect(
        (mass.readingParts![1].partContents.single as MassPsalm).biblicalRef,
        'Ps 95 (96), 1-2a, 2b-3, 7-8a, 10',
      );
      expect(
        (mass.readingParts![2].partContents.single as MassGospel).biblicalRef,
        'Jn 19, 25-27',
      );
      expect(mass.prefaceList!.first.code, 'easter_5');
    },
  );
}
