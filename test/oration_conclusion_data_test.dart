import 'dart:io';

import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  test('every {conclusion:code} marker in the data has a known code', () {
    final marker = RegExp(r'\{conclusion:([^}]*)\}');
    var found = 0;
    for (final file in Directory('assets/calendar_data')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.yaml'))) {
      for (final match in marker.allMatches(file.readAsStringSync())) {
        found++;
        expect(orationConclusions, contains(match.group(1)),
            reason: '${file.path}: unknown code ${match.group(1)}');
      }
    }
    expect(found, greaterThan(0));
  });

  test(
      'the oration markers of a ferial day takes the long ending at Lauds and '
      'Vespers, the short one in the Office of Readings', () async {
    final loader = FileSystemDataLoader();
    final data = await LiturgyData.load();
    final date = DateTime(2026, 12, 18);
    final calendar = getCalendar(Calendar(), date, 'france', data);
    CelebrationContext ferial(Map<String, CelebrationContext> options) =>
        options.values.singleWhere((c) => c.celebrationCode == 'advent-18_3_5');

    final morning = await morningExport(
        ferial(await morningDetection(calendar, date, loader)));
    final readings = await readingsExport(
        ferial(await readingsDetection(calendar, date, loader)));
    final vespers = await vespersExport(
        ferial(await vespersDetection(calendar, date, loader)));

    expect(vespers.oration!.single,
        endsWith(orationConclusions['son-mentioned']!['long']!));
    expect(morning.oration!.single,
        endsWith(orationConclusions['son-mentioned']!['long']!));
    expect(readings.oration!.single,
        endsWith(orationConclusions['son-mentioned']!['short']!));
    for (final text in [
      ...morning.oration!,
      ...vespers.oration!,
      ...readings.oration!
    ]) {
      expect(text, isNot(contains('{conclusion')));
    }
  });
}
