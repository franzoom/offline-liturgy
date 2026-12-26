import 'dart:convert';

import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/tools/french_aelf_hymns.dart';

Future<void> main(List<String> dates) async {
  final loader = FileSystemDataLoader();
  final data = await LiturgyData.load();
  final calendars = <int, Calendar>{};
  for (final iso in dates) {
    final date = DateTime.parse(iso);
    final calendar = calendars.putIfAbsent(date.year,
        () => getCalendar(Calendar(), DateTime(date.year), 'france', data));
    if (calendar.getDayContent(date) == null) {
      getCalendar(calendar, date, 'france', data);
    }
    final row = <String, Object>{'date': iso};
    List<Object?> choice(CelebrationContext c, List<HymnEntry>? hymns,
            {bool eve = false, String? qualifier}) =>
        [
          ...frenchAelfHymnContext(c, onEve: eve, qualifier: qualifier),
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
    final l = lauds.values.where((c) => c.isCelebrable).firstOrNull;
    final r = readings.values.where((c) => c.isCelebrable).firstOrNull;
    final v = vespers.values.where((c) => c.isCelebrable).firstOrNull;
    final m = middle.values.where((c) => c.isCelebrable).firstOrNull;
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
