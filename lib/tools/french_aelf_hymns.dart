import 'dart:convert';

import '../classes/office_elements_class.dart';
import 'data_loader.dart';
import 'date_tools.dart';

const frenchAelfHymnsAsset = 'calendar_data/french_aelf_hymns.json';
final _references = Expando<Future<Map<String, dynamic>>>('French AELF hymns');

String _iso(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

Future<Map<String, dynamic>> _load(DataLoader loader) async {
  try {
    final raw = await loader.loadJson(frenchAelfHymnsAsset);
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : const {};
  } on Exception {
    // Older consumers and omitted optional data retain the native choices.
    return const {};
  }
}

/// Compare the resolved celebration, rank, common and hour, not just the date.
/// The AELF URL uses the civil evening for First Vespers and eve Compline.
List<Object?> frenchAelfHymnContext(CelebrationContext context,
        {required bool onEve, required String? qualifier}) =>
    [
      context.celebrationCode,
      context.precedence,
      context.selectedCommon,
      onEve ? 1 : 0,
      qualifier,
    ];

/// Move only an already available, hydrated option. Never replace a proper or
/// invent a default for a date absent from the source snapshot.
Future<List<HymnEntry>?> preferFrenchAelfHymn(
    List<HymnEntry>? hymns, CelebrationContext context, String office,
    {bool onEve = false, String? qualifier}) async {
  if (!context.usesFrenchAelf ||
      !context.isCelebrable ||
      context.votiveOffice != null ||
      hymns == null ||
      hymns.length < 2) {
    return hymns;
  }
  final map =
      await (_references[context.dataLoader] ??= _load(context.dataLoader));
  final civil = onEve ? context.date.shift(-1) : context.date;
  final day = map[_iso(civil)];
  final record = day is Map ? day[office] : null;
  final key =
      frenchAelfHymnContext(context, onEve: onEve, qualifier: qualifier);
  if (record is! List || record.length != key.length + 1) return hymns;
  for (var i = 0; i < key.length; i++) {
    if (record[i] != key[i]) return hymns;
  }
  final index =
      hymns.indexWhere((h) => h.code == record.last && h.hymnData != null);
  if (index <= 0) return hymns;
  return [hymns[index], ...hymns.take(index), ...hymns.skip(index + 1)];
}
