import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  test('Sunday Compline resolves both orations without duplicate endings',
      () async {
    final data = await LiturgyData.load();
    final date = DateTime(2026, 12, 20);
    final calendar = getCalendar(Calendar(), date, 'france', data);
    final options =
        await complineDetection(calendar, date, FileSystemDataLoader());
    expect(options, isNotEmpty);

    var found1 = false;
    var found2 = false;
    for (final choice in options.values) {
      final result = await complineExport(choice);
      for (final prayer in result.oration ?? <String>[]) {
        expect(prayer, isNot(contains('{conclusion:')));
        if (prayer.startsWith('Notre Seigneur et notre Dieu,')) {
          expect(prayer, endsWith(orationConclusions['christ']!['short']!));
          found1 = true;
        }
        if (prayer.startsWith('Seigneur Dieu, notre maître souverain,')) {
          final ending = orationConclusions['son-mentioned']!['short']!;
          expect(prayer, endsWith(ending));
          expect(ending.allMatches(prayer).length, 1);
          expect(prayer, isNot(contains('Amen')));
          found2 = true;
        }
      }
    }
    expect(found1 && found2, isTrue);
  });
}
