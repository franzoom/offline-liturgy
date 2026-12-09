import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/tools/hymnaire_office_rules.dart';
import 'package:test/test.dart';

List<String> selection(CelebrationContext ctx, String office,
    {bool eve = false}) {
  return HymnaireOfficeRules.select(
    date: ctx.date,
    office: office,
    liturgicalTime: ctx.liturgicalTime ?? '',
    celebrationCode: ctx.celebrationCode,
    ferialCode: ctx.ferialCode,
    precedence: ctx.precedence,
    psalterWeek: ctx.breviaryWeek,
    celebrationType: ctx.celebrationType,
    isEveCompline: eve,
  );
}

void main() {
  test('matches real French-calendar office contexts over an annual cycle',
      () async {
    final data = await LiturgyData.load();
    final loader = FileSystemDataLoader();
    final start = DateTime(2026, 12, 1);
    final calendar = getCalendar(Calendar(), start, 'france', data);
    getCalendar(calendar, DateTime(2027, 11, 30), 'france', data);
    final catalogue = await HymnaireCatalog.load(loader);
    var examined = 0;
    var offered = 0;
    final ids = <String>{};

    void verify(CelebrationContext ctx, String hour, {bool eve = false}) {
      final result = selection(ctx, hour, eve: eve);
      examined++;
      if (result.isNotEmpty) offered++;
      for (final id in result) {
        ids.add(id);
        final actual = catalogue.occurrence(id);
        expect(actual, isNotNull, reason: '$id / $hour / ${ctx.date}');
        expect(catalogue.hymn(actual!['hymneId'] as String), isNotNull);
        final sourceModel = HymnaireOfficeRules.melodyModelFor(
          occurrenceId: id,
          date: ctx.date,
          liturgicalTime: ctx.liturgicalTime ?? '',
          celebrationCode: ctx.celebrationCode,
          celebrationType: ctx.celebrationType,
          precedence: ctx.precedence,
        );
        final score = catalogue.chantScoreForOccurrence(
          id,
          officeOccurrences: sourceModel == null ? result : [sourceModel],
        );
        expect(score, isNotNull, reason: '$id / $hour / ${ctx.date}');
        expect(score!['hymneChanteId'], actual['hymneId']);
        expect(score['strophesNotees'], contains(1));
      }
    }

    for (var cursor = DateTime.utc(start.year, start.month, start.day);
        cursor.isBefore(DateTime.utc(2027, 12, 1));
        cursor = cursor.add(const Duration(days: 1))) {
      final date = DateTime(cursor.year, cursor.month, cursor.day);
      final (lauds, readings, vespers, complines, middle) = await (
        morningDetection(calendar, date, loader),
        readingsDetection(calendar, date, loader),
        vespersDetection(calendar, date, loader),
        complineDetection(calendar, date, loader),
        middleOfDayDetection(calendar, date, loader),
      ).wait;
      for (final ctx in lauds.values.where((c) => c.isCelebrable)) {
        verify(ctx, 'lauds');
      }
      for (final ctx in readings.values.where((c) => c.isCelebrable)) {
        verify(ctx, 'readings');
      }
      for (final ctx in vespers.values.where((c) => c.isCelebrable)) {
        verify(ctx, ctx.isFirstVespers ? 'vespers1' : 'vespers2');
      }
      for (final item in complines.values.where((c) => c.isCelebrable)) {
        verify(item.context, 'compline', eve: item.isEveCompline);
      }
      for (final ctx in middle.values.where((c) => c.isCelebrable)) {
        for (final hour in ['tierce', 'sexte', 'none']) {
          verify(ctx, hour);
        }
      }
    }
    expect(examined, greaterThan(2400));
    expect(offered, greaterThan(1400));
    expect(
        ids,
        containsAll([
          'hs-p001-01',
          'hs-p028-03',
          'hs-p065-01:hs-p054-01',
          'hs-p142-01',
          'hs-p142-02',
          'hs-p143-02'
        ]));
    print(
        'Hymnaire: $examined dates/celebrations/hours, $offered with an offer, ${ids.length} distinct resolution keys.');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
