import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());
  for (final example in [
    (
      DateTime(2027, 1, 1),
      'roman/mary_mother_of_god',
      false,
      'pleine-de-grace-rejouis-toi'
    ),
    (
      DateTime(2027, 3, 18),
      'roman/saint_joseph',
      true,
      'heureux-l-homme-au-coeur-pur'
    ),
    (
      DateTime(2027, 3, 21),
      'lent_6_0',
      false,
      'voici-que-s-ouvrent-pour-le-roi'
    ),
    // These are true propers, not confined to the six-month table.
    (
      DateTime(2029, 1, 1),
      'roman/mary_mother_of_god',
      false,
      'pleine-de-grace-rejouis-toi'
    ),
    (
      DateTime(2026, 3, 18),
      'roman/saint_joseph',
      true,
      'heureux-l-homme-au-coeur-pur'
    ),
    (
      DateTime(2026, 3, 29),
      'lent_6_0',
      false,
      'voici-que-s-ouvrent-pour-le-roi'
    ),
  ]) {
    test('Proper Vespers ${example.$1} ${example.$2}', () async {
      final calendar = getCalendar(Calendar(), example.$1, 'france', data);
      final context = (await vespersDetection(calendar, example.$1, loader))
          .values
          .firstWhere((c) => c.isCelebrable);
      expect(context.celebrationCode, example.$2);
      expect(context.isFirstVespers, example.$3);
      // The proper itself supplies the hymn even without dated preferences.
      final office =
          await vespersExport(context.copyWith(usesFrenchAelf: false));
      expect(office.hymn!.first.code, example.$4);
      expect(office.hymn!.first.hymnData, isNotNull);
      expect(office.hymn!.where((h) => h.code == example.$4).length, 1);
    });
  }
}
