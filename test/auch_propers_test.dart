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

  test('Auch and its six local calendars are selectable', () {
    final locals = [
      'auch_bassoues',
      'auch_cathedrale',
      'auch_eauze',
      'auch_lectoure',
      'auch_lialores',
      'auch_lombez',
    ];
    expect(data.validatedLocationIds, containsAll(['auch', ...locals]));
    for (final local in locals) {
      expect(data.locationData[local]!.parent, 'auch');
    }
    expect(data.locationData['auch']!.parent, 'france');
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

  test('the cathedral dedication is a diocesan feast and cathedral solemnity',
      () {
    const key = 'anniversary_of_the_dedication_of_the_cathedral';
    expect(day('auch', 2, 12)[8], contains('auch/$key'));
    expect(day('auch_cathedrale', 2, 12)[4], contains('auch_cathedrale/$key'));
    expect(
        day('auch_cathedrale', 2, 12)[8] ?? [], isNot(contains('auch/$key')));
  });

  test(
      'local memorials are obligatory only in their place and offered elsewhere',
      () {
    final locals = [
      ('bassoues', 1, 16, 11, 'fris_of_bassoues_martyr'),
      ('lectoure', 5, 4, 11, 'geny_of_lectoure_hermit'),
      ('lectoure', 6, 2, 11, 'clair_of_lectoure_martyr'),
      ('lombez', 6, 2, 11, 'majan_of_lombez'),
      ('lialores', 9, 3, 4, 'antoine_of_lialores_martyr'),
      ('eauze', 9, 5, 11, 'taurin_of_eauze_martyr'),
    ];
    for (final (place, month, date, precedence, saint) in locals) {
      final code = precedence == 11 ? 'auch/$saint' : 'auch_$place/$saint';
      expect(day('auch_$place', month, date)[precedence], contains(code));
      final elsewhere = day('auch', month, date);
      if (precedence == 11) {
        expect(elsewhere[12], contains(code));
        expect(
            day('auch_$place', month, date)[12] ?? [], isNot(contains(code)));
      } else {
        expect(elsewhere.values.expand((x) => x), isNot(contains(code)));
      }
    }
  });

  test('Nativity keeps the Roman rank and can have the Auch first vespers', () {
    expect(
      day('auch', 9, 8)[7],
      contains('auch/nativity_of_the_blessed_virgin_mary'),
    );
  });

  test('the cathedral has first vespers, the diocesan feast does not',
      () async {
    final eve = DateTime(2026, 2, 11);
    for (final (location, expected) in [
      ('auch_cathedrale', true),
      ('auch', false)
    ]) {
      final cal = getCalendar(Calendar(), eve, location, data);
      final vespers = await vespersDetection(cal, eve, loader);
      expect(
        vespers.values.any((x) =>
            x.isFirstVespers &&
            x.isCelebrable &&
            x.celebrationCode.startsWith('auch_cathedrale/')),
        expected,
      );
    }
  });
}
