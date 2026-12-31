import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

const _solemnityPrayer = 'Nous t’en supplions, Seigneur, visite cette maison, '
    'et repousse loin d’elle toutes les embûches de l’ennemi ; que tes saints '
    'anges viennent l’habiter pour nous garder dans la paix ; et que ta '
    'bénédiction demeure à jamais sur nous. Par le Christ, notre Seigneur.';

void main() {
  late LiturgyData data;
  final loader = FileSystemDataLoader();
  setUpAll(() async => data = await LiturgyData.load());

  Future<Map<ComplineDefinition, Compline>> complines(DateTime date,
      {String location = 'france'}) async {
    final calendar = getCalendar(Calendar(), date, location, data);
    final definitions = await complineDetection(calendar, date, loader);
    return {
      for (final def in definitions.values) def: await complineExport(def)
    };
  }

  // True solemnities in all four seasons, on both sides of the celebration.
  for (final (eve, day, name) in [
    (DateTime(2026, 12, 7), DateTime(2026, 12, 8), 'Advent'),
    (DateTime(2027, 3, 18), DateTime(2027, 3, 19), 'Lent'),
    (DateTime(2027, 5, 5), DateTime(2027, 5, 6), 'Paschal Time'),
    (DateTime(2027, 6, 3), DateTime(2027, 6, 4), 'Ordinary Time'),
    (DateTime(2026, 12, 24), DateTime(2026, 12, 25), 'Nativity'),
    (DateTime(2026, 12, 31), DateTime(2027, 1, 1), 'Mary Mother of God'),
  ]) {
    for (final (date, isEve) in [(eve, true), (day, false)]) {
      test('$name ${isEve ? "I" : "II"}: one proper short oration', () async {
        final options = await complines(date);
        final matching = options.entries.where(
            (e) => e.key.celebrationType == 'solemnity${isEve ? "eve" : ""}');
        expect(matching, isNotEmpty);
        for (final entry in matching) {
          expect(entry.value.oration, [_solemnityPrayer]);
          expect(entry.value.psalmody!.map((p) => p.psalm),
              isEve ? ['PSALM_4', 'PSALM_133'] : ['PSALM_90']);
        }
      });
    }
  }

  test('ordinary Saturday and Sunday keep their own orations', () async {
    final saturday = await complines(DateTime(2026, 12, 19));
    final sunday = await complines(DateTime(2026, 12, 20));
    expect(saturday.values.single.oration, hasLength(1));
    expect(saturday.values.single.oration!.single,
        startsWith('Dieu éternel, tu as écouté la prière de ton Christ'));
    expect(sunday.values.single.oration, hasLength(2));
    expect(sunday.values.single.oration!.first,
        startsWith('Notre Seigneur et notre Dieu'));
    expect(sunday.values.single.oration!.last,
        startsWith('Seigneur Dieu, notre maître souverain'));
  });

  test('a non-solemnity within the Christmas octave keeps both usual options',
      () async {
    final options = await complines(DateTime(2026, 12, 29));
    expect(options, hasLength(2));
    for (final entry in options.entries) {
      expect(entry.value.oration, isNot(contains(_solemnityPrayer)));
    }
  });

  test('both forms on the eve of Mary Mother of God have the proper prayer',
      () async {
    final options = await complines(DateTime(2026, 12, 31));
    expect(options, hasLength(2));
    for (final office in options.values) {
      expect(office.oration, [_solemnityPrayer]);
    }
  });

  test('31 December on Sunday: the solemnity still starts that evening',
      () async {
    final options = await complines(DateTime(2023, 12, 31));
    expect(options, hasLength(2));
    for (final office in options.values) {
      expect(office.oration, [_solemnityPrayer]);
    }
  });

  test('local solemnity in Versailles: both evenings receive the proper prayer',
      () async {
    for (final date in [DateTime(2027, 8, 24), DateTime(2027, 8, 25)]) {
      final options = await complines(date, location: 'versailles');
      final local = options.entries.where(
          (e) => e.key.celebrationCode == 'versailles/louis_ix_of_france');
      expect(local, isNotEmpty);
      for (final entry in local) {
        expect(entry.value.oration, [_solemnityPrayer]);
      }
    }
  });

  test('Paschal octave keeps both forms with the solemnity oration', () async {
    final options = await complines(DateTime(2027, 3, 30));
    expect(options, hasLength(2));
    for (final office in options.values) {
      expect(office.oration, [_solemnityPrayer]);
    }
  });
}
