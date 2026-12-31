import 'dart:convert';

import 'package:offline_liturgy/offline_liturgy.dart';

Future<void> main(List<String> dates) async {
  final explicitMode = dates.isNotEmpty && dates.first.startsWith('--mode=');
  final mode = explicitMode ? dates.first.split('=').last : 'engine';
  if (explicitMode) dates = dates.skip(1).toList();
  if (!['engine', 'simplified', 'advanced'].contains(mode)) {
    throw ArgumentError('Unknown observation mode: $mode');
  }
  final loader = FileSystemDataLoader();
  final data = await LiturgyData.load();
  final calendars = <int, Calendar>{};
  for (final iso in dates) {
    final date = DateTime.parse(iso);
    final simplified = mode == 'simplified';
    final calendar = calendars.putIfAbsent(date.year,
        () => getCalendar(Calendar(), DateTime(date.year), 'france', data));
    if (calendar.getDayContent(date) == null) {
      getCalendar(calendar, date, 'france', data);
    }
    final row = <String, Object>{'date': iso};
    List<Object?> choice(CelebrationContext c, List<HymnEntry>? hymns,
            {bool eve = false, String? qualifier}) =>
        [
          c.celebrationCode,
          c.precedence,
          c.selectedCommon,
          eve ? 1 : 0,
          qualifier,
          c.ferialCode,
          c.liturgicalTime,
          c.breviaryWeek,
          c.date.toIso8601String().substring(0, 10),
          [
            for (final h in hymns ?? const <HymnEntry>[])
              if (h.hymnData != null) h.code
          ],
        ];
    final (lauds, readings, middle, vespers, complies) = await (
      morningDetection(calendar, date, loader),
      readingsDetection(calendar, date, loader),
      middleOfDayDetection(calendar, date, loader),
      vespersDetection(calendar, date, loader),
      complineDetection(calendar, date, loader),
    ).wait;
    CelebrationContext? pick(Map<String, CelebrationContext> map) {
      final c = map.values
          .where((c) => c.isCelebrable && (!simplified || c.precedence != 12))
          .firstOrNull;
      if (c == null) return null;
      return c.copyWith(
          commonList: simplified && c.hasProper && (c.precedence ?? 13) > 9
              ? const <String>[]
              : c.commonList,
          date: mode == 'engine' ? c.date : date,
          usesFrenchAelf: false);
    }

    final l = pick(lauds);
    final r = pick(readings);
    final v = pick(vespers);
    final m = pick(middle);
    final c = complies.values.where((c) => c.isCelebrable).firstOrNull;
    if (l != null) row['laudes'] = choice(l, (await morningExport(l)).hymn);
    if (r != null) row['lectures'] = choice(r, (await readingsExport(r)).hymn);
    if (v != null) {
      row['vepres'] =
          choice(v, (await vespersExport(v)).hymn, eve: v.isFirstVespers);
    }
    if (c != null) {
      row['complies'] = choice(c.context, (await complineExport(c)).hymns,
          eve: c.isEveCompline, qualifier: c.dayOfCompline);
    }
    if (m != null) {
      final office = await middleOfDayExport(m);
      row['tierce'] = choice(m, office.hymnTierce);
      row['sexte'] = choice(m, office.hymnSexte);
      row['none'] = choice(m, office.hymnNone);
    }
    print(jsonEncode(row));
  }
}
