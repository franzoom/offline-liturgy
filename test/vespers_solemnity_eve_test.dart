// On the eve of a solemnity of the General Calendar, or of a day ranking
// above it (prec. <= 3), the Second Vespers of a feast or memorial give way
// to its First Vespers (UNLY 61): vespersDetection leaves them out instead
// of listing them as not celebrable. A memorial made a local solemnity is
// still listed, as is the ferial day.

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

void main() {
  late LiturgyData data;
  final dataLoader = FileSystemDataLoader();

  setUpAll(() async => data = await LiturgyData.load());

  Future<Map<String, CelebrationContext>> vespersOf(DateTime date,
          {PrecedenceOverride? precedenceOverride}) async =>
      vespersDetection(
          getCalendar(Calendar(), date, 'lyon', data), date, dataLoader,
          precedenceOverride: precedenceOverride);

  // Wednesday, May 13, 2026: eve of Ascension Thursday, Our Lady of Fatima
  final ascensionEve = DateTime(2026, 5, 13);
  const fatima = 'roman/our_lady_of_fatima';

  test("a memorial on the eve of the Ascension isn't listed", () async {
    final vespers = await vespersOf(ascensionEve);
    final first = vespers.values.first;
    expect(first.celebrationCode, 'roman/ascension');
    expect(first.isFirstVespers, isTrue);
    expect(first.isCelebrable, isTrue);
    expect(
        vespers.values.map((c) => c.celebrationCode), isNot(contains(fatima)));
    // The ferial day stays, not celebrable
    expect(
        vespers.values
            .where((c) => c.celebrationCode == 'easter_6_3')
            .single
            .isCelebrable,
        isFalse);
  });

  test('a memorial made a local solemnity is still listed', () async {
    final vespers = await vespersOf(ascensionEve,
        precedenceOverride: (date, code) =>
            date.isSameDayAs(ascensionEve) && code == fatima ? 4 : null);
    expect(vespers.values.map((c) => c.celebrationCode), contains(fatima));
  });

  test("a feast on the eve of a privileged Sunday isn't listed", () async {
    // Saturday, Nov 30, 2024: Saint Andrew, eve of the 1st Sunday of Advent
    final vespers = await vespersOf(DateTime(2024, 11, 30));
    expect(vespers.values.first.isFirstVespers, isTrue);
    expect(vespers.values.map((c) => c.celebrationCode),
        isNot(contains('roman/andrew_apostle')));
  });

  test('an Ordinary Time Sunday replaced by a solemnity has no First Vespers',
      () async {
    for (final (saturday, solemnity, sunday) in [
      (
        DateTime(2027, 8, 14),
        'roman/assumption_of_the_blessed_virgin_mary',
        'ot_20_0'
      ),
      (DateTime(2026, 10, 31), 'roman/all_saints', 'ot_31_0'),
      (DateTime(2026, 5, 30), 'roman/holy_trinity', 'ot_9_0'),
    ]) {
      final firstVespers = [
        for (final c in (await vespersOf(saturday)).values)
          if (c.isFirstVespers) c.celebrationCode,
      ];
      expect(firstVespers, [solemnity], reason: '$saturday');
      expect(firstVespers, isNot(contains(sunday)));
    }
  });
}
