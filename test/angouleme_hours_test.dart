import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  const cybard = 'angouleme/cybard_of_angouleme_priest';
  const ausone = 'angouleme/ausonius_of_angouleme_bishop_and_martyr';

  int? raise(DateTime day, String code) =>
      day.month == 7 && day.day == 1 && code == cybard ? 4 : null;

  test('Ausone has his own biblical and patristic readings, and the Te Deum',
      () async {
    final date = DateTime(2026, 5, 22);
    final calendar = getCalendar(Calendar(), date, 'angouleme', data);
    final ctx = (await readingsDetection(calendar, date, loader))
        .values
        .firstWhere((c) => c.celebrationCode == ausone);
    final office = await readingsExport(ctx);
    expect(office.patristicReading?.first.subtitle, 'Le Bon Pasteur');
    expect(office.patristicReading?.first.content, contains('\n\n'));
    expect(office.biblicalReading, isNotEmpty);
    expect(office.teDeum, isNotNull);
  });

  test('Cybard has no Te Deum as a memorial; it returns as a solemnity',
      () async {
    final date = DateTime(2026, 7, 1);
    final calendar = getCalendar(Calendar(), date, 'angouleme', data);
    final memorial = (await readingsDetection(calendar, date, loader))
        .values
        .firstWhere((c) => c.celebrationCode == cybard);
    expect((await readingsExport(memorial)).teDeum, isNull);
    final solemnity = memorial.copyWith(precedence: 4);
    expect((await readingsExport(solemnity)).teDeum, isNotNull);
  });

  test('Cybard has his first Vespers only as a local solemnity', () async {
    final eve = DateTime(2026, 6, 30);
    final calendar = getCalendar(Calendar(), eve, 'angouleme', data);
    final normal = await vespersDetection(calendar, eve, loader);
    expect(
        normal.values
            .where((v) => v.celebrationCode == cybard && v.isFirstVespers),
        isEmpty);
    final local = await vespersDetection(calendar, eve, loader,
        precedenceOverride: raise);
    final office = await vespersExport(local.values
        .firstWhere((v) => v.celebrationCode == cybard && v.isFirstVespers));
    expect(office.hymn?.first.hymnData, isNotNull);
    expect(office.oration?.first, contains('solennité de saint Cybard'));
  });

  test('Cybard keeps the feria at midday as a memorial, not as a solemnity',
      () async {
    final date = DateTime(2026, 7, 1);
    final calendar = getCalendar(Calendar(), date, 'angouleme', data);
    final ordinary = await middleOfDayDetection(calendar, date, loader);
    expect(ordinary.values.first.celebrationCode, isNot(cybard));
    final local = await middleOfDayDetection(calendar, date, loader,
        precedenceOverride: raise);
    final office = await middleOfDayExport(local.values
        .firstWhere((context) => context.celebrationCode == cybard));
    expect(office.tierce?.reading?.biblicalReference, 'Ph 3, 7-8');
    expect(office.psalmodyTierce?.map((e) => e.psalm),
        ['PSALM_119', 'PSALM_120', 'PSALM_121']);
  });
}
