import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  for (final (month, day, slug, phrase) in [
    (1, 17, 'our_lady_off_pontmain', 'fondement de notre foi'),
    (
      7,
      12,
      'anniversary_of_the_dedication_of_the_cathedral',
      'un peuple saint',
    ),
    (9, 22, 'laud_of_coutances_bishop', 'l’appui de sa prière'),
    (10, 16, 'dedication_of_mont_saint_michel', 'le bienfait de sa protection'),
  ]) {
    test('proper collect and lectionary fallback: $slug', () async {
      final date = DateTime(2025, month, day);
      final calendar = getCalendar(Calendar(), date, 'coutances', data);
      final context = (await massDetection(
        calendar,
        date,
        loader,
      )).values.firstWhere((item) => item.celebrationCode == 'coutances/$slug');
      final mass = await massExport(context);
      final collect = mass.collect!.single;
      expect(collect, contains(phrase));
      expect(collect, endsWith('pour les siècles des siècles.'));
      expect(mass.readingParts?.map((e) => e.partType), contains('GOSPEL'));
      expect(data.validatedLocationIds, isNot(contains('coutances')));
    });
  }
}
