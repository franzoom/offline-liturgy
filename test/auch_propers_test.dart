import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  final loader = FileSystemDataLoader();
  setUpAll(() async => data = await LiturgyData.load());

  Map<int, List<String>> day(String location, int month, int date) {
    final when = DateTime(2026, month, date);
    return getCalendar(Calendar(), when, location, data)
        .getDayContent(when)!
        .feastList;
  }

  test('only the diocese is selectable for Auch', () {
    expect(data.validatedLocationIds, contains('auch'));
    expect(data.locationData['auch']!.parent, 'france');
    expect(
        data.locationData.keys.where((id) => id.startsWith('auch_')), isEmpty);
  });

  test('Auch replaces the inherited Bernadette by its own office only',
      () async {
    const key = 'bernadette_soubirous_virgin';
    final ref = DateTime(2025, 2, 18);
    final calendar = getCalendar(Calendar(), ref, 'auch', data);
    final day = calendar.getDayContent(ref)!.feastList;
    expect(day[11], contains('auch/$key'));
    expect(day.values.expand((x) => x), isNot(contains('france/$key')));
    final office =
        await loader.loadYaml('calendar_data/sanctoral/auch/$key.yaml');
    expect(office, contains('Du Thabor au Calvaire'));
  });

  test('the cathedral dedication is a diocesan feast with both commons',
      () async {
    const key = 'anniversary_of_the_dedication_of_the_cathedral';
    expect(day('auch', 2, 12)[8], contains('auch/$key'));
    final office =
        await loader.loadYaml('calendar_data/sanctoral/auch/$key.yaml');
    expect(office, contains('dedicace_outside'));
    expect(office, contains('dedicace_inside'));
  });

  test('local obligations are recorded without changing the diocesan rank',
      () async {
    final locals = [
      ('Bassoues', 1, 16, 'fris_of_bassoues_martyr'),
      ('Lectoure', 5, 4, 'geny_of_lectoure_hermit'),
      ('Lectoure', 6, 2, 'clair_of_lectoure_martyr'),
      ('Lombez', 6, 2, 'majan_of_lombez'),
      ('Eauze', 9, 5, 'taurin_of_eauze_martyr'),
    ];
    for (final (place, month, date, saint) in locals) {
      expect(day('auch', month, date)[12], contains('auch/$saint'));
      final office =
          await loader.loadYaml('calendar_data/sanctoral/auch/$saint.yaml');
      expect(office, contains('Mémoire facultative. Obligatoire à $place.'));
    }
  });

  test('Nativity keeps the Roman rank and can have the Auch first vespers', () {
    expect(
      day('auch', 9, 8)[7],
      contains('auch/nativity_of_the_blessed_virgin_mary'),
    );
  });

  test('the dedication and Saint Antoine have first vespers only when raised',
      () async {
    for (final (day, saint, rank) in [
      (
        DateTime(2026, 2, 12),
        'anniversary_of_the_dedication_of_the_cathedral',
        8
      ),
      (DateTime(2026, 9, 3), 'antoine_of_lialores_martyr', 12),
    ]) {
      final code = 'auch/$saint';
      final eve = day.subtract(const Duration(days: 1));
      final cal = getCalendar(Calendar(), eve, 'auch', data);
      expect(cal.getDayContent(day)!.feastList[rank], contains(code));
      final candidates = await vespersEveCandidates(cal, eve, loader);
      expect(candidates.values.any((c) => c.celebrationCode == code), isTrue);
      for (final raised in [false, true]) {
        final vespers = await vespersDetection(cal, eve, loader,
            precedenceOverride: (date, candidate) =>
                raised && date == day && candidate == code ? 4 : null);
        expect(
          vespers.values.any((c) =>
              c.isFirstVespers &&
              c.isCelebrable &&
              c.celebrationCode == code &&
              c.precedence == 4),
          raised,
        );
      }
    }
    final office = await loader.loadYaml(
        'calendar_data/sanctoral/auch/antoine_of_lialores_martyr.yaml');
    expect(office, contains('Solennité à Lialores.'));
    expect(office, contains('la victoire du martyre'));
  });
}
