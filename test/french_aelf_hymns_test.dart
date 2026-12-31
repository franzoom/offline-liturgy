import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/tools/french_aelf_hymns.dart';
import 'package:offline_liturgy/tools/french_aelf_hymn_preferences.dart';
import 'package:test/test.dart';

List<String> codes(List<HymnEntry>? h) =>
    (h ?? const <HymnEntry>[]).map((e) => e.code).toList();

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  Future<Calendar> calendar(String loc, DateTime date) async =>
      getCalendar(Calendar(), date, loc, data);

  test('coverage is dated, never inferred beyond the source period', () {
    expect(frenchAelfHymnCoverageStart, '2026-12-31');
    expect(frenchAelfHymnCoverageEnd, '2027-06-30');
    for (final k in frenchAelfHymnPreferences.keys) {
      final date = k.split('|').first;
      expect(date.compareTo(frenchAelfHymnCoverageStart) >= 0, isTrue);
      expect(date.compareTo(frenchAelfHymnCoverageEnd) <= 0, isTrue);
    }
  });
  test(
      'refilling the same calendar for another location must not retain the France context',
      () async {
    final date = DateTime(2027, 2, 15);
    final cal = Calendar();
    for (final region in ['france', 'belgium', 'france']) {
      getCalendar(cal, date, region, data);
      final item = (await morningDetection(cal, date, loader))
          .values
          .firstWhere((c) => c.isCelebrable);
      expect(item.usesFrenchAelf, region == 'france');
    }
  });
  test('France and a French diocese use the reference, Belgium does not',
      () async {
    final date = DateTime(2027, 2, 15);
    const expected = 'dites-nous-d-ou-souffle-le-vent';
    for (final loc in ['france', 'versailles', 'belgium']) {
      final c =
          (await morningDetection(await calendar(loc, date), date, loader))
              .values
              .firstWhere((c) => c.isCelebrable);
      final baseline =
          (await morningExport(c.copyWith(usesFrenchAelf: false))).hymn;
      final result = (await morningExport(c)).hymn;
      expect(c.usesFrenchAelf, loc != 'belgium');
      if (loc == 'belgium') {
        expect(codes(result), codes(baseline));
      } else {
        expect(codes(baseline).first, isNot(expected));
        expect(codes(result),
            [expected, ...codes(baseline).where((x) => x != expected)]);
      }
    }
  });

  test('same list and no invented hymn on missing/date/context/votive mismatch',
      () async {
    final date = DateTime(2027, 2, 15);
    final c =
        (await morningDetection(await calendar('france', date), date, loader))
            .values
            .firstWhere((c) => c.isCelebrable);
    final baseline =
        (await morningExport(c.copyWith(usesFrenchAelf: false))).hymn!;
    for (final different in [
      c.copyWith(usesFrenchAelf: false),
      c.copyWith(date: DateTime(2050, 2, 15)),
      c.copyWith(precedence: 3),
      c.copyWith(celebrationCode: 'different'),
      c.copyWith(commonList: ['different']),
      c.copyWith(ferialCode: 'different'),
      c.copyWith(liturgicalTime: 'ot'),
      c.copyWith(votiveOffice: VotiveOffice.departed),
    ]) {
      expect(
          preferFrenchAelfHymn(baseline, different, 'laudes'), same(baseline));
    }
    final absent = baseline
        .where((h) => h.code != 'dites-nous-d-ou-souffle-le-vent')
        .toList();
    expect(preferFrenchAelfHymn(absent, c, 'laudes'), same(absent));
    final unhydrated = baseline.map((h) => HymnEntry(code: h.code)).toList();
    expect(preferFrenchAelfHymn(unhydrated, c, 'laudes'), same(unhydrated));
  });

  test(
      'first vespers: civil evening and resolved date both safe; second vespers not reused',
      () async {
    final date = DateTime(2027, 2, 13);
    final c =
        (await vespersDetection(await calendar('france', date), date, loader))
            .values
            .firstWhere((c) => c.isCelebrable);
    expect(c.isFirstVespers, isTrue);
    final baseline =
        (await vespersExport(c.copyWith(usesFrenchAelf: false))).hymn!;
    const expected = 'peuple-de-dieu-n-aie-pas-de-honte';
    expect(preferFrenchAelfHymn(baseline, c, 'vepres')!.first.code, expected);
    expect(
        preferFrenchAelfHymn(baseline, c.copyWith(date: date), 'vepres')!
            .first
            .code,
        expected);
    expect(
        preferFrenchAelfHymn(baseline,
            c.copyWith(celebrationType: 'vespers2', date: date), 'vepres'),
        same(baseline));
  });

  test('ordinary time: tierce choice, ordinary ferial Lauds unchanged',
      () async {
    final date = DateTime(2027, 1, 12);
    final cal = await calendar('france', date);
    final m = (await middleOfDayDetection(cal, date, loader))
        .values
        .firstWhere((c) => c.isCelebrable);
    final base =
        (await middleOfDayExport(m.copyWith(usesFrenchAelf: false))).hymnTierce;
    final result = (await middleOfDayExport(m)).hymnTierce;
    expect(codes(base).first, 'voici-le-temps-esprit-tres-saint');
    expect(codes(result), [
      'flamme-jaillie-d-aupres-de-dieu',
      'voici-le-temps-esprit-tres-saint'
    ]);
    final l = (await morningDetection(cal, date, loader))
        .values
        .firstWhere((c) => c.isCelebrable);
    expect(codes((await morningExport(l)).hymn),
        codes((await morningExport(l.copyWith(usesFrenchAelf: false))).hymn));
  });
}
