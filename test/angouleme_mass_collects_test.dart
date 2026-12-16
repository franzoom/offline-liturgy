import 'package:offline_liturgy/offices/masses/mass_extract.dart';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  Future<Map<String, CelebrationContext>> on(DateTime date) => massDetection(
      getCalendar(Calendar(), date, 'angouleme', data), date, loader);

  List<Object?> firstReading(Mass mass) => mass.readingParts!
      .firstWhere((p) => p.partType == 'READING_1')
      .partContents
      .map((r) => (r as MassReading).biblicalRef)
      .toList();

  test('Cybard has his collect with the ferial readings in a memorial',
      () async {
    final ctx = (await on(DateTime(2026, 7, 1))).values;
    final saint = ctx.firstWhere(
      (c) => c.celebrationCode == 'angouleme/cybard_of_angouleme_priest',
    );
    final day = await massExport(ctx.firstWhere((c) => !c.hasProper));
    final result = await massExport(saint);
    expect(result.collect, hasLength(2));
    expect(result.collect!.first, contains('la mémoire de saint Cybard'));
    expect(result.collect!.last, contains('la solennité de saint Cybard'));
    expect(firstReading(result), firstReading(day));
    expect(saint.properReadingPartTypes, isEmpty);
  });

  test('Cybard has all four proper parts only as a local solemnity', () async {
    final ctx = (await on(DateTime(2026, 7, 1))).values;
    final saint = ctx.firstWhere(
      (c) => c.celebrationCode == 'angouleme/cybard_of_angouleme_priest',
    );
    expect(saint.massReadingSources, isNot(contains(MassReadingSource.proper)));
    final raised = await massExport(saint.copyWith(precedence: 4));
    expect(raised.readingParts!.map((p) => p.partType),
        ['READING_1', 'PSALM', 'READING_2', 'GOSPEL']);
    expect(firstReading(raised), ['Sg 6, 12-19']);
    final letter = raised.readingParts![2].partContents.single as MassReading;
    expect(letter.biblicalRef, 'Rm 8, 18-27');
    expect(letter.content, contains('révélée pour nous.\n\nEn effet'));
    final gospel = raised.readingParts!.last.partContents.single as MassGospel;
    expect(gospel.biblicalRef, 'Mt 19, 27-29');
    expect(gospel.acclamationAntiphon, contains('volonté !\nSa lignée'));
    final restored = await massExport(saint);
    expect(restored.readingParts!.map((p) => p.partType),
        ['READING_1', 'PSALM', 'GOSPEL']);
    expect(firstReading(restored), isNot(contains('Sg 6, 12-19')));
  });

  test('The shared filter hides Cybard’s readings at an unknown rank',
      () async {
    const path =
        'calendar_data/sanctoral/angouleme/cybard_of_angouleme_priest.yaml';
    for (final rank in [null, 10]) {
      final mass =
          (await massExtract(path, loader, precedence: rank)).masses!.single;
      expect(mass.readingParts, isEmpty);
      expect(mass.collect, isNotEmpty);
    }
    final solemnity =
        (await massExtract(path, loader, precedence: 4)).masses!.single;
    expect(solemnity.readingParts!.map((p) => p.partType),
        ['READING_1', 'PSALM', 'READING_2', 'GOSPEL']);
  });

  test('Ausone has his own readings, collect and preface', () async {
    final may = (await on(DateTime(2026, 5, 22))).values;
    final ausone = may.firstWhere(
      (c) =>
          c.celebrationCode ==
          'angouleme/ausonius_of_angouleme_bishop_and_martyr',
    );
    final result = await massExport(ausone);
    expect(result.collect!.first, contains('par les mérites de saint Ausone'));
    expect(firstReading(result), ['1 Th 2, 1-8']);
    expect(ausone.commonUsedForReadings, isFalse);
    expect(ausone.properReadingPartTypes, ['READING_1', 'PSALM', 'GOSPEL']);
    final gospel = result.readingParts!.last.partContents.single as MassGospel;
    expect(gospel.biblicalRef, 'Jn 10, 11-16');
    expect(gospel.acclamationAntiphon, contains('Le Bon Pasteur donne'));
    final psalm = result.readingParts![1].partContents.single as MassPsalm;
    expect(psalm.content!.split('\n\n'), hasLength(3));
    expect(psalm.chorus!.first.content, contains('grâce ;\nqu’ils'));
    expect(result.prefaceList!.first.data!.title, 'Préface de saint Ausone');
    expect(result.offeringPrayer!.single, contains('ta miséricorde'));
    expect(result.prayerAfterCommunion!.single, contains('les témoins'));
  });

  test('The dedication keeps its Common', () async {
    final jan = (await on(DateTime(2026, 1, 28))).values;
    final dedication = jan.firstWhere(
      (c) =>
          c.celebrationCode ==
          'angouleme/anniversary_of_the_dedication_of_the_cathedral',
    );
    expect(dedication.commonUsedForPrayers, isTrue);
    expect((await massExport(dedication)).collect!.first,
        contains('demeure éternelle'));
  });

  test('the collect addressed to Jesus closes with the Son formula', () async {
    final day = (await on(DateTime(2026, 4, 30))).values;
    final pierre = day.firstWhere(
      (c) => c.celebrationCode == 'angouleme/pierre_aumaitre_priest_and_martyr',
    );
    final collect = (await massExport(pierre)).collect!.single;
    expect(collect, startsWith('Seigneur Jésus'));
    expect(collect, contains('Toi qui vis et règnes avec le Père'));
  });
}
