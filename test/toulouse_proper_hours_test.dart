import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  const saturnin = 'toulouse/saturnin_of_toulouse_bishop_and_martyr';

  test('Saturnin first Vespers are reserved for the local solemnity', () async {
    final date = DateTime(2025, 11, 29);
    final eve = date.subtract(const Duration(days: 1));
    final cal = getCalendar(Calendar(), eve, 'toulouse', data);
    final regular = await vespersDetection(cal, eve, loader);
    expect(
        regular.values
            .where((c) => c.celebrationCode == saturnin && c.isFirstVespers),
        isEmpty);
    final solemnity = await vespersDetection(cal, eve, loader,
        precedenceOverride: (day, code) =>
            day == date && code == saturnin ? 4 : null);
    final office = await vespersExport(solemnity.values
        .firstWhere((c) => c.isFirstVespers && c.celebrationCode == saturnin));
    expect(office.hymn?.first.hymnData?.content,
        contains('Quand Saturnin vint à Toulouse'));
    expect(office.psalmody?.map((e) => e.psalm),
        ['PSALM_117_1_18', 'PSALM_117_19_29', 'NT_8']);
    expect(office.psalmody?.every((e) => e.psalmData != null), isTrue);
    expect(office.responsory, contains('\nV/\u00a0Annoncez'));
  });

  test('The reading for Aventin keeps three paragraphs and the refrain',
      () async {
    final date = DateTime(2025, 6, 13);
    final cal = getCalendar(Calendar(), date, 'toulouse', data);
    final entries = await readingsDetection(cal, date, loader);
    final office = await readingsExport(entries.values.firstWhere(
        (c) => c.celebrationCode == 'toulouse/aventin_of_larboust_martyr'));
    final reading = office.patristicReading!.first;
    expect(reading.content!.split('\n\n'), hasLength(3));
    expect(
        reading.responsory, contains('V/\u00a0Tu en as fait une bénédiction'));
  });
  test('Thomas has the two long readings in the printed order', () async {
    final date = DateTime(2025, 1, 28);
    final cal = getCalendar(Calendar(), date, 'toulouse', data);
    final contexts = await readingsDetection(cal, date, loader);
    final office = await readingsExport(contexts.values.firstWhere(
        (c) => c.celebrationCode == 'toulouse/thomas_aquinas_priest'));
    final alternatives = office.patristicReading!;
    expect(alternatives, hasLength(2));
    expect(alternatives.first.title, contains('THOMAS'));
    expect(alternatives.last.title, contains('URBAIN V'));
    expect(office.biblicalReading!.first.ref, 'Si 39, 1-14');
    expect(office.hymn?.first.hymnData?.content, contains('Thomas'));
  });

  test('Germaine has three distinct readings at the little hours', () async {
    final date = DateTime(2026, 6, 15);
    final cal = getCalendar(Calendar(), date, 'toulouse', data);
    final contexts = await middleOfDayDetection(cal, date, loader);
    final office = await middleOfDayExport(contexts.values.firstWhere(
        (c) => c.celebrationCode == 'toulouse/germaine_cousin_virgin'));
    expect(office.tierce?.reading?.biblicalReference, 'Is 57, 15');
    expect(office.sexte?.reading?.biblicalReference, 'Ct 8, 7');
    expect(office.none?.reading?.biblicalReference, '1 Th 5, 15-18');
    expect(office.oration, isNotEmpty);
  });
}
