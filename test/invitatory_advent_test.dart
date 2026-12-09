import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  final calendars = <int, Calendar>{};
  final loader = FileSystemDataLoader();

  setUpAll(() async {
    data = await LiturgyData.load();
  });

  Future<List<String>> invitatoryOn(String isoDate) async {
    final date = DateTime.parse(isoDate);
    final calendar = calendars.putIfAbsent(
        date.year,
        () =>
            getCalendar(Calendar(), DateTime(date.year, 1, 1), 'france', data));
    final choices = await morningDetection(calendar, date, loader);
    final selected = choices.values.firstWhere((c) => c.isCelebrable);
    return (await morningExport(selected)).invitatory!.antiphon!;
  }

  // Official examples: https://www.aelf.org/<date>/france/laudes,
  // Antienne invitatoire. Check both the text family and a single choice.
  const roi = 'Le Roi';
  const allons = 'Allons au-devant';
  const rejouissez = 'Réjouissez-vous';
  const reference = {
    '2024-12-01': allons,
    '2025-11-30': roi,
    '2026-11-29': roi,
    '2026-12-01': roi,
    '2026-12-02': rejouissez,
    '2026-12-03': roi, // Saint Francis Xavier has no proper invitatory.
    '2026-12-04': rejouissez,
    '2026-12-05': allons,
    '2026-12-06': roi,
    '2026-12-07': rejouissez,
    '2026-12-09': rejouissez,
    '2026-12-10': roi,
    '2025-12-14': allons,
    '2026-12-13': rejouissez,
    '2026-12-15': allons,
    '2026-12-16': rejouissez,
    '2017-12-17': rejouissez,
    '2023-12-17': allons,
    '2022-12-18': allons,
    '2025-12-17': allons,
    '2025-12-18': rejouissez,
    '2026-12-19': allons,
    '2026-12-20': rejouissez,
    '2025-12-21': allons,
    '2026-12-21': allons,
    '2025-12-22': rejouissez,
    '2025-12-23': rejouissez,
    '2025-12-24': 'Aujourd’hui',
    '2023-12-24': rejouissez,
    '2026-11-30': 'Seigneur Jésus, roi des apôtres',
    '2026-12-08': 'Célébrons l’Immaculée Conception',
  };

  for (final entry in reference.entries) {
    test('${entry.key} uses one antiphon', () async {
      expect(await invitatoryOn(entry.key), [startsWith(entry.value)],
          reason: 'https://www.aelf.org/${entry.key}/france/laudes');
    });
  }

  test('Lent retains its two alternatives', () async {
    expect(
      await invitatoryOn('2026-02-23'),
      unorderedEquals([
        startsWith('Aujourd’hui, ne fermons pas'),
        startsWith('Les yeux fixés'),
      ]),
    );
  });
}
