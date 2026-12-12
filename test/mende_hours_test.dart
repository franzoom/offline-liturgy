import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  const privat = 'mende/privatus_of_mende_bishop_and_martyr';

  test('Saint Privat has his own first Vespers only as a local solemnity',
      () async {
    final date = DateTime(2026, 8, 21);
    final eve = date.subtract(const Duration(days: 1));
    final cal = getCalendar(Calendar(), eve, 'mende', data);
    final ordinary = await vespersDetection(cal, eve, loader);
    expect(
        ordinary.values
            .where((c) => c.celebrationCode == privat && c.isFirstVespers),
        isEmpty);
    final raised = await vespersDetection(cal, eve, loader,
        precedenceOverride: (day, code) =>
            day == date && code == privat ? 4 : null);
    final office = await vespersExport(raised.values
        .firstWhere((c) => c.isFirstVespers && c.celebrationCode == privat));
    expect(office.hymn?.first.code, 'mende-privat-vepres-i');
    expect(office.hymn?.first.hymnData?.content,
        contains('Accueille nos chants.'));
    expect(office.psalmody?.map((p) => p.psalm),
        ['PSALM_117_1_18', 'PSALM_117_19_29', 'NT_8']);
    expect(office.psalmody?.every((p) => p.psalmData != null), isTrue);
  });

  test('Saint Privat has three different readings at Midday Prayer', () async {
    final date = DateTime(2026, 8, 21);
    final cal = getCalendar(Calendar(), date, 'mende', data);
    final contexts = await middleOfDayDetection(cal, date, loader);
    final office = await middleOfDayExport(
        contexts.values.firstWhere((c) => c.celebrationCode == privat));
    expect(office.tierce?.reading?.biblicalReference, '2 Co 10, 4-5');
    expect(office.sexte?.reading?.biblicalReference, 'Si 34, 16.19a');
    expect(office.none?.reading?.biblicalReference, 'Ph 2, 16b-18');
    expect(office.oration, isNotEmpty);
  });

  test('Saint Louvent resolves a proper reading, responsory and prayer',
      () async {
    final date = DateTime(2026, 10, 21);
    final cal = getCalendar(Calendar(), date, 'mende', data);
    final contexts = await readingsDetection(cal, date, loader);
    final office = await readingsExport(contexts.values.firstWhere(
        (c) => c.celebrationCode == 'mende/louvent_of_saint_privat_martyr'));
    final reading = office.patristicReading!.first;
    expect(reading.title, contains('ORIGÈNE'));
    expect(reading.content, contains('de justes jugements.'));
    expect(reading.responsory,
        contains('Ce sera l’occasion de rendre témoignage.'));
    expect(office.oration?.first, contains('du saint martyr Louvent'));
  });
}
