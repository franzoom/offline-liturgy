import 'dart:io';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/offices/masses/mass_extract.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  test('all 24 Arras collects resolve with exactly one full conclusion',
      () async {
    final files = Directory('assets/calendar_data/sanctoral/arras').listSync();
    var count = 0;
    for (final entity in files.whereType<File>()) {
      final file = entity.path.substring('assets/'.length);
      final forms = await massExtract(file, loader, properPrecedence: 8);
      final mass = forms.ofType('DAY_MASS');
      if (mass == null) continue;
      count++;
      final collect = mass.collect!.single;
      final aubert = file.contains('aubert');
      expect(
          collect,
          contains(aubert
              ? 'Lui qui vit et règne avec toi'
              : 'Par Jésus Christ, ton Fils, notre Seigneur'));
      expect(RegExp('pour les siècles des siècles').allMatches(collect),
          hasLength(1));
      expect(collect, isNot(contains('Par Jésus.')));
      expect(mass.readingParts, isNull);
      for (final p in [mass.offeringPrayer, mass.prayerAfterCommunion]) {
        if (p != null)
          expect(p.single, endsWith('Par le Christ, notre Seigneur.'));
      }
    }
    expect(count, 24);
  });

  test('the Vaast feast retains a Gospel when its proper adds only prayers',
      () async {
    final date = DateTime(2026, 2, 6);
    final calendar = getCalendar(Calendar(), date, 'arras', data);
    final contexts = await massDetection(calendar, date, loader);
    final vaast = contexts.values
        .firstWhere((c) => c.celebrationCode == 'arras/vaast_of_arras_bishop');
    for (final c in [vaast, vaast.copyWith(precedence: 4)]) {
      final mass = await massExport(c);
      expect(mass.collect!.first, contains('Par la vie ardente'));
      expect(mass.offeringPrayer!.first, contains('esprit apostolique'));
      expect(mass.readingParts!.map((p) => p.partType), contains('GOSPEL'));
    }
  });
}
