import 'dart:convert';

import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/tools/french_aelf_hymns.dart';
import 'package:test/test.dart';

Iterable<String?> codes(List<HymnEntry>? hymns) =>
    (hymns ?? const <HymnEntry>[]).map((entry) => entry.code);

Future<Map<String, CelebrationContext>> contexts(
    Calendar cal, DateTime date, DataLoader loader) async {
  final (lauds, readings, middle, vespers) = await (
    morningDetection(cal, date, loader),
    readingsDetection(cal, date, loader),
    middleOfDayDetection(cal, date, loader),
    vespersDetection(cal, date, loader),
  ).wait;
  return {
    'laudes': lauds.values.firstWhere((c) => c.isCelebrable),
    'lectures': readings.values.firstWhere((c) => c.isCelebrable),
    'medium': middle.values.firstWhere((c) => c.isCelebrable),
    'vepres': vespers.values.firstWhere((c) => c.isCelebrable),
  };
}

void main() {
  test(
      'the French default agrees with each dated reference on the real offices',
      () async {
    final loader = FileSystemDataLoader();
    final data = await LiturgyData.load();
    final reference =
        jsonDecode(await loader.loadJson(frenchAelfHymnsAsset)) as Map;
    final calendars = <int, Calendar>{};
    var examined = 0;
    for (final row in reference.entries) {
      final date = DateTime.parse(row.key as String);
      final calendar = calendars.putIfAbsent(date.year,
          () => getCalendar(Calendar(), DateTime(date.year), 'france', data));
      if (calendar.getDayContent(date) == null) {
        getCalendar(calendar, date, 'france', data);
      }
      final c = await contexts(calendar, date, loader);
      final m = await middleOfDayExport(c['medium']!);
      final def = (await complineDetection(calendar, date, loader))
          .values
          .where((c) => c.isCelebrable)
          .firstOrNull;
      final actual = {
        'laudes': (await morningExport(c['laudes']!)).hymn,
        'lectures': (await readingsExport(c['lectures']!)).hymn,
        'vepres': (await vespersExport(c['vepres']!)).hymn,
        'tierce': m.hymnTierce,
        'sexte': m.hymnSexte,
        'none': m.hymnNone,
        if (def != null) 'complies': (await complineExport(def)).hymns,
      };
      for (final slot in (row.value as Map).entries) {
        final office = slot.key as String;
        expect(codes(actual[office]).firstOrNull, (slot.value as List).last,
            reason: '${row.key} / $office');
        examined++;
      }
    }
    expect(examined, greaterThan(600));
    print('$examined offices concordent avec le relevé AELF.');
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('only order changes, and areas or other celebrations are left intact',
      () async {
    final loader = FileSystemDataLoader();
    final data = await LiturgyData.load();
    final date = DateTime(2026, 12, 9);
    final calendar = getCalendar(Calendar(), date, 'versailles', data);
    final l = (await contexts(calendar, date, loader))['laudes']!;
    final native =
        (await morningExport(l.copyWith(usesFrenchAelf: false))).hymn;
    final selected = (await morningExport(l)).hymn;
    const target = 'vienne-la-rosee-sur-la-terre';
    expect(codes(native).first, isNot(target));
    expect(
        codes(selected), [target, ...codes(native).where((c) => c != target)]);
    final different = l.copyWith(celebrationCode: 'test/other_office');
    expect(
        await preferFrenchAelfHymn(native, different, 'laudes'), same(native));
    final unknown = l.copyWith(date: DateTime(2050, 12, 9));
    expect(await preferFrenchAelfHymn(native, unknown, 'laudes'), same(native));

    final belgium = getCalendar(Calendar(), date, 'belgium', data);
    final other = (await contexts(belgium, date, loader))['laudes']!;
    expect(other.usesFrenchAelf, isFalse);
    expect(await preferFrenchAelfHymn(native, other, 'laudes'), same(native));
  });

  test('Christmas Eve references the civil date and First Vespers separately',
      () async {
    final loader = FileSystemDataLoader();
    final data = await LiturgyData.load();
    final eve = DateTime(2026, 12, 24);
    final cal = getCalendar(Calendar(), eve, 'france', data);
    final v = (await contexts(cal, eve, loader))['vepres']!;
    expect(v.isFirstVespers, isTrue);
    expect(v.date.day, 25);
    expect(codes((await vespersExport(v)).hymn).first,
        'aujourd-hui-dans-notre-monde');
    final withoutEve = v.copyWith(celebrationType: 'vespers2');
    final candidates =
        (await vespersExport(v.copyWith(usesFrenchAelf: false))).hymn;
    expect(
        await preferFrenchAelfHymn(candidates, withoutEve, 'vepres',
            onEve: true, qualifier: 'different office'),
        same(candidates));
  });
}
