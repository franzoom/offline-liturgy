import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart'
    show orationConclusions;
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/offices/vespers/vespers_extract.dart';
import 'package:offline_liturgy/tools/oration_conclusion.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  test(
      'Advent Friday: long ending at Lauds, Vespers and the Office of '
      'Readings, short elsewhere', () async {
    final date = DateTime(2026, 12, 11);
    final calendar = getCalendar(Calendar(), date, 'france', data);
    CelebrationContext ferial(Map<String, CelebrationContext> options) =>
        options.values.singleWhere((c) => c.celebrationCode == 'advent_2_5');
    final morning = await morningExport(
        ferial(await morningDetection(calendar, date, loader)));
    final readings = await readingsExport(
        ferial(await readingsDetection(calendar, date, loader)));
    final vespers = await vespersExport(
        ferial(await vespersDetection(calendar, date, loader)));
    final middle = await middleOfDayExport(
        ferial(await middleOfDayDetection(calendar, date, loader)));

    final ending = orationConclusions['son-mentioned']!;
    final prayer =
        morning.oration!.single.replaceFirst(' ${ending['long']}', '');
    expect(prayer, startsWith('Tiens ton peuple éveillé'));
    expect(prayer, endsWith('pour nous porter à sa rencontre.'));
    expect(morning.oration, ['$prayer ${ending['long']}']);
    expect(vespers.oration, ['$prayer ${ending['long']}']);
    expect(readings.oration, ['$prayer ${ending['long']}']);
    for (final hour in [middle.tierce, middle.sexte, middle.none]) {
      expect(hour?.oration != null ? [hour!.oration] : middle.oration,
          ['$prayer ${ending['short']}']);
    }
  });

  test('first Tuesday Lauds does not address the Son in the ending', () async {
    final date = DateTime(2026, 1, 13);
    final calendar = getCalendar(Calendar(), date, 'france', data);
    final offices = await morningDetection(calendar, date, loader);
    final lauds = await morningExport(
        offices.values.singleWhere((c) => c.celebrationCode == 'ot_1_2'));
    expect(lauds.oration!.single, contains('ton Fils Jésus'));
    expect(lauds.oration!.single,
        contains('marcherons vers ton Royaume. Par Jésus Christ'));
    expect(lauds.oration!.single, isNot(contains('Toi qui')));
  });

  test(
      'Christmas first Vespers: the rubric is a note, the prayer ends on the Son',
      () async {
    final vespers = await vespersExtract(
      'calendar_data/sanctoral/roman/nativity.yaml',
      loader,
      section: 'firstVespers',
    );
    expect(vespers.oration!.single, contains('viendra nous juger.'));
    expect(vespers.oration!.single, isNot(contains('[rubric]')));
    expect(vespers.note, contains('On omet Complies'));

    final exported =
        resolveOrationConclusions(vespers.oration, OrationLength.long)!.single;
    expect(
        exported,
        endsWith(
            'viendra nous juger. Lui qui vit et règne avec toi dans l’unité du Saint-Esprit, Dieu, pour les siècles des siècles.'));
  });
}
