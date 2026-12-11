import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  final loader = FileSystemDataLoader();
  setUpAll(() async => data = await LiturgyData.load());

  Calendar calendar(DateTime date, [String location = 'amiens']) =>
      getCalendar(Calendar(), date, location, data);

  Map<int, List<String>> day(
    int month,
    int date, [
    String location = 'amiens',
  ]) {
    final when = DateTime(2026, month, date);
    return calendar(when, location).getDayContent(when)!.feastList;
  }

  test('only Amiens is selectable and is a child of France', () {
    expect(data.validatedLocationIds, contains('amiens'));
    expect(data.locationData['amiens']!.parent, 'france');
    expect(
      data.locationData.keys.where((id) => id.startsWith('amiens_')),
      isEmpty,
    );
  });

  test('diocesan precedence and French inheritance stay distinct', () {
    expect(day(9, 25)[4], contains('amiens/firmin_of_amiens_bishop_martyr'));
    expect(
      day(7, 14)[8],
      contains('amiens/anniversary_of_the_dedication_of_the_cathedral'),
    );
    expect(
      day(9, 25, 'france')[4] ?? [],
      isNot(contains('amiens/firmin_of_amiens_bishop_martyr')),
    );
    expect(
      day(10, 25)[12],
      contains('amiens/dedication_of_consecrated_churches'),
    );
  });

  test('the two printed transfers apply only inside Amiens', () {
    expect(day(2, 3)[11], contains('roman/ansgar_of_hamburg_bishop'));
    expect(day(2, 6)[12], contains('amiens/vaast_of_arras_bishop'));
    expect(
      day(2, 6)[10] ?? [],
      isNot(contains('roman/paul_miki_and_companions_martyrs')),
    );
    expect(day(2, 7)[10], contains('roman/paul_miki_and_companions_martyrs'));
    expect(
      day(2, 6, 'france')[10],
      contains('roman/paul_miki_and_companions_martyrs'),
    );
    expect(
      day(5, 23).values.expand((values) => values),
      contains('roman/gregory_vii_pope'),
    );
  });

  test('local ranks do not apply to the diocese', () async {
    expect(day(1, 16)[12], contains('amiens/fursy_of_peronne_abbot'));
    expect(day(1, 30)[12], contains('amiens/bathilde_of_chelles'));
    expect(day(10, 15)[12], contains('amiens/wulfran_of_sens_bishop'));
    expect(day(10, 26)[12], contains('amiens/lugle_and_luglien_martyrs'));
    expect(
      day(3, 6).values.expand((values) => values),
      isNot(contains('amiens/colette_of_corbie_virgin')),
    );
    final file = await loader.loadYaml(
      'calendar_data/sanctoral/amiens/colette_of_corbie_virgin.yaml',
    );
    expect(file, contains('Fête à Corbie, le 6 mars.'));
  });

  test('Saint Firmin has his Mass and his first Vespers', () async {
    const code = 'amiens/firmin_of_amiens_bishop_martyr';
    final date = DateTime(2026, 9, 25);
    final cal = calendar(date);
    final masses = await massDetection(cal, date, loader);
    final context = masses.values.firstWhere((e) => e.celebrationCode == code);
    final mass = await massExport(context);
    final types = mass.readingParts!.map((p) => p.partType);
    expect(types, ['READING_1', 'PSALM', 'READING_2', 'GOSPEL']);
    expect(
      (mass.readingParts!.first.partContents.first as MassReading).biblicalRef,
      'Sg 3, 1-6.9',
    );
    final gospel = mass.readingParts!.last.partContents.first as MassGospel;
    expect(gospel.acclamationAntiphonReference, 'Mc 16, 15');
    expect(gospel.content, contains('ils imposeront les mains'));
    final eve = DateTime(2026, 9, 24);
    final vespers = await vespersDetection(cal, eve, loader);
    expect(
      vespers.values.any(
        (e) => e.celebrationCode == code && e.isFirstVespers && e.isCelebrable,
      ),
      isTrue,
    );
    final readings = await readingsDetection(cal, date, loader);
    final office = await readingsExport(
      readings.values.firstWhere((e) => e.celebrationCode == code),
    );
    expect(office.biblicalReading!.first.ref, 'Rm 8, 18-25.31b-39');
    expect(office.patristicReading!.first.title, contains('HILAIRE'));
  });
}
