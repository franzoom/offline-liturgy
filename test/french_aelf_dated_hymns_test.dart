import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/tools/french_aelf_hymns.dart';
import 'package:offline_liturgy/tools/french_aelf_hymn_additions.dart';
import 'package:test/test.dart';

List<String> ids(List<HymnEntry>? hymns) =>
    [for (final hymn in hymns ?? const <HymnEntry>[]) hymn.code];

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  for (final record in frenchAelfHymnAdditions.entries) {
    final fields = record.key.split('|');
    final day = DateTime.parse(fields[0]);
    final hour = fields[1];
    final expected = record.value;
    test('${fields[0]} $hour selects $expected only in its observed context',
        () async {
      final calendar = getCalendar(Calendar(), day, 'france', data);
      if (hour == 'complies:saturday') {
        final options = await complineDetection(calendar, day, loader);
        final saturday =
            options.values.firstWhere((c) => c.dayOfCompline == 'saturday');
        final sunday =
            options.values.firstWhere((c) => c.dayOfCompline == 'sunday');
        expect(saturday.context.usesFrenchAelf, isTrue);
        final baseline = await complineExport(ComplineDefinition(
          context: saturday.context.copyWith(usesFrenchAelf: false),
          dayOfCompline: saturday.dayOfCompline,
        ));
        final result = await complineExport(saturday);
        expect(ids(baseline.hymns), isNot(contains(expected)));
        expect(ids(result.hymns), [expected, ...ids(baseline.hymns)]);
        expect(result.hymns!.first.hymnData, isNotNull);
        expect(
            ids((await complineExport(sunday)).hymns),
            ids((await complineExport(ComplineDefinition(
              context: sunday.context.copyWith(usesFrenchAelf: false),
              dayOfCompline: sunday.dayOfCompline,
            )))
                .hymns));
        expect(ids(result.marialHymnRef), ids(baseline.marialHymnRef));
        expect(result.psalmody?.map((p) => p.psalm),
            baseline.psalmody?.map((p) => p.psalm));
        final foreign = getCalendar(Calendar(), day, 'belgium', data);
        final foreignSaturday = (await complineDetection(foreign, day, loader))
            .values
            .firstWhere((c) => c.dayOfCompline == 'saturday');
        expect(foreignSaturday.context.usesFrenchAelf, isFalse);
        expect(ids((await complineExport(foreignSaturday)).hymns),
            isNot(contains(expected)));
        return;
      }
      final contexts = switch (hour) {
        'laudes' => await morningDetection(calendar, day, loader),
        'lectures' => await readingsDetection(calendar, day, loader),
        'vepres' => await vespersDetection(calendar, day, loader),
        _ => throw ArgumentError(hour),
      };
      final c = contexts.values.firstWhere((c) => c.isCelebrable);
      Future<List<HymnEntry>?> export(CelebrationContext c) async =>
          switch (hour) {
            'laudes' => (await morningExport(c)).hymn,
            'lectures' => (await readingsExport(c)).hymn,
            _ => (await vespersExport(c)).hymn,
          };
      final base = await export(c.copyWith(usesFrenchAelf: false));
      final actual = await export(c);
      expect(ids(base), isNot(contains(expected)));
      expect(ids(actual), [expected, ...ids(base)]);
      expect(actual!.first.hymnData, isNotNull);
      final civilBase =
          await export(c.copyWith(date: day, usesFrenchAelf: false));
      expect(ids(await export(c.copyWith(date: day))),
          [expected, ...ids(civilBase)]);
      for (final invalid in [
        c.copyWith(usesFrenchAelf: false),
        c.copyWith(date: DateTime(2028, day.month, day.day)),
        c.copyWith(celebrationCode: 'unrelated'),
        c.copyWith(precedence: 99),
        c.copyWith(commonList: ['other']),
        c.copyWith(votiveOffice: VotiveOffice.departed),
      ]) {
        expect(await completeFrenchAelfHymn(base, invalid, hour), same(base));
      }
      // Idempotence: returning from an ordinary rebuild never duplicates it.
      expect(await completeFrenchAelfHymn(actual, c, hour), same(actual));
    });
  }
}
