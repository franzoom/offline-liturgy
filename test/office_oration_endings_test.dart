import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/offices/vespers/vespers_extract.dart';
import 'package:offline_liturgy/tools/oration_conclusion.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  test('Advent Friday keeps its short ending only at the minor hours',
      () async {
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

    final major = morning.oration!.single;
    expect(major, startsWith('Tiens ton peuple éveillé'));
    expect(major, endsWith('sa rencontre.'));
    expect(readings.oration, [major]);
    expect(vespers.oration, [major]);
    for (final hour in [middle.tierce, middle.sexte, middle.none]) {
      expect(hour?.oration ?? middle.oration,
          ['$major Lui qui vit et règne pour les siècles des siècles.']);
    }
  });

  test('first Tuesday Lauds no longer addresses the Son in the ending',
      () async {
    final date = DateTime(2026, 1, 13);
    final calendar = getCalendar(Calendar(), date, 'france', data);
    final offices = await morningDetection(calendar, date, loader);
    final lauds = await morningExport(
        offices.values.singleWhere((c) => c.celebrationCode == 'ot_1_2'));
    expect(lauds.oration!.single, contains('ton Fils Jésus'));
    expect(lauds.oration!.single, endsWith('ton Royaume.'));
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
