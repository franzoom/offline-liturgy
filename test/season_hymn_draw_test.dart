import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/offices/ferial_layers.dart';
import 'package:offline_liturgy/tools/hymns_management.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();

  Future<List<String>> hymns(String code, DateTime date,
      {SeasonHymnHour hour = SeasonHymnHour.lauds, List<String>? own}) async {
    final list = await withSeasonHymns(
        own?.map((c) => HymnEntry(code: c)).toList(), ferialLayers(code, date),
        date: date, hour: hour, dataLoader: loader);
    return [for (final h in list) h.code];
  }

  Future<List<String>> season(String key) async =>
      [for (final h in await getHymnsForSeason(key, loader)) h.code];

  test('outside Ordinary Time, the first hymn changes with the day and hour',
      () async {
    final monday = await hymns('advent_1_1', DateTime(2026, 11, 30));
    final tuesday = await hymns('advent_1_2', DateTime(2026, 12, 1));
    final vespers = await hymns('advent_1_1', DateTime(2026, 11, 30),
        hour: SeasonHymnHour.vespers);

    expect(monday.first, isNot(tuesday.first));
    expect(monday.first, isNot(vespers.first));
    expect(await hymns('advent_1_1', DateTime(2026, 11, 30)), monday);
    expect(monday, unorderedEquals(await season('advent')));
  });

  test('a Latin hymn is offered but never drawn', () async {
    for (var i = 0; i < 40; i++) {
      final list = await hymns('lent_2_1', DateTime(2027, 2, 1 + i));
      expect(list.first, isNot('audi-benigne-conditor'));
      expect(list, contains('audi-benigne-conditor'));
    }
  });

  test('the hymns to the Spirit are drawn after the Ascension only', () async {
    const spirit = ['esprit-de-dieu-tu-es-le-feu', 'esprit-comme-une-seve'];
    for (var i = 0; i < 40; i++) {
      final date = DateTime(2027, 4, 1 + i);
      expect(spirit, isNot(contains((await hymns('easter_2_1', date)).first)));
      expect(spirit, contains((await hymns('easter_7_1', date)).first));
      expect(spirit, contains((await hymns('easter_6_5', date)).first));
      expect(
          spirit,
          isNot(contains(
              (await hymns('easter_6_5_before_ascension', date)).first)));
    }
  });

  test('a hymn of the day keeps the first place, and so does Ordinary Time',
      () async {
    final date = DateTime(2027, 3, 1);
    expect((await hymns('lent_3_1', date, own: ['own'])).first, 'own');
    expect(await hymns('ot_3_1', date), await season('ot'));
  });
}
