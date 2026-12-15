import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';
import 'package:offline_liturgy/offices/masses/mass_extract.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  Future<Mass> mass(int month, int day, String location, String code,
      [MassReadingSource readingSource = MassReadingSource.day]) async {
    final date = DateTime(2025, month, day);
    final calendar = getCalendar(Calendar(), date, location, data);
    final contexts = await massDetection(calendar, date, loader);
    return massExport(contexts.values
        .firstWhere((c) => c.celebrationCode == code)
        .copyWith(massReadingSource: readingSource));
  }

  test('Thomas keeps the inherited pericopes and loads the diocesan formulary',
      () async {
    final local =
        await mass(1, 28, 'toulouse', 'toulouse/thomas_aquinas_priest');
    final inherited = await mass(1, 28, 'france', 'roman/thomas_aquinas_priest',
        MassReadingSource.proper);
    expect(local.collect?.first, contains('par sa recherche d’une vie sainte'));
    expect(local.offeringPrayer?.first, contains('une place de choix'));
    expect(local.prefaceList?.first.code, 'holy_pastors');
    expect(local.prefaceList?.first.data?.content, isNotEmpty);
    expect(local.readingParts?.map((e) => e.partType),
        inherited.readingParts?.map((e) => e.partType));
    expect(
        (local.readingParts!.first.partContents.first as MassReading)
            .biblicalRef,
        (inherited.readingParts!.first.partContents.first as MassReading)
            .biblicalRef);
  });

  test('Bernadette has diocesan prayers without forcing proper readings',
      () async {
    final local =
        await mass(2, 18, 'toulouse', 'toulouse/bernadette_soubirous_virgin');
    final feria = await mass(2, 18, 'toulouse', 'ot_6_2');
    expect(local.collect?.first, contains('tu as choisi sainte Bernadette'));
    expect(local.entranceAntiphon?.first.content, contains('les cœurs purs'));
    expect(local.prayerAfterCommunion?.first, isNotEmpty);
    expect(
        (local.readingParts!.first.partContents.first as MassReading)
            .biblicalRef,
        (feria.readingParts!.first.partContents.first as MassReading)
            .biblicalRef);
  });
  test('Saturnin: first-reading choice outside a local solemnity', () async {
    final date = DateTime(2025, 11, 29);
    final calendar = getCalendar(Calendar(), date, 'toulouse', data);
    final contexts = await massDetection(calendar, date, loader);
    final saturnin = contexts.values.firstWhere((c) =>
        c.celebrationCode == 'toulouse/saturnin_of_toulouse_bishop_and_martyr');
    final feast = (await massExport(saturnin)).readingParts!;
    expect(feast.map((e) => e.partType), ['READING_1', 'PSALM', 'GOSPEL']);
    expect(feast.first.partContents.map((e) => (e as MassReading).biblicalRef),
        ['Is 52, 7-10', '1Th 2, 8-14']);
    expect((feast[1].partContents.first as MassPsalm).biblicalRef,
        'Ps 125 (126), 1-2ab, 2cd-3, 4-5, 6');
    final solemnity =
        (await massExport(saturnin.copyWith(precedence: 4))).readingParts!;
    expect(solemnity.map((e) => e.partType),
        ['READING_1', 'PSALM', 'READING_2', 'GOSPEL']);
    expect((solemnity[2].partContents.single as MassReading).biblicalRef,
        '1Th 2, 8-14');
  });

  test('Germaine: only the verified first reading and Gospel are used', () async {
    final local = await massExtract(
        'calendar_data/sanctoral/toulouse/germaine_cousin_virgin.yaml', loader,
        properPrecedence: 12);
    final parts = local.ofType('DAY_MASS')!.readingParts!;
    expect((parts.last.partContents.single as MassGospel).biblicalRef,
        'Mt 11, 25-30');
    expect(parts.map((e) => e.partType), ['READING_1', 'PSALM', 'GOSPEL']);
    expect((parts.first.partContents.single as MassReading).biblicalRef,
        '1Co 1, 26-31');
    expect((parts[1].partContents.single as MassPsalm).biblicalRef,
        'Ps 145 (146), 7-9');
  });
}
