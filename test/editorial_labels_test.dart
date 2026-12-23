import 'dart:convert';

import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('public captions retain standard French forms', () {
    expect(massTypeLabels['DAWN_MASS'], 'Messe de l’aurore');
    expect(liturgicalTimeLabels['ot'], 'Temps ordinaire');
    expect(liturgicalTimeLabels['paschaltime'], 'Temps pascal');
    expect(liturgicalTimeLabels['holyweek'], 'Semaine sainte');
    expect(liturgicalTimeLabelsDative['advent'], 'du temps de l’Avent');
    expect(liturgicalTimeLabelsDative['ot'], 'du temps ordinaire');
    expect(liturgicalTimeLabelsDative['paschaltime'], 'du temps pascal');
    expect(liturgicalTimeLabelsDative['christmas'], 'du temps de Noël');
    expect(liturgicalTimeLabelsDative['holyweek'], 'de la Semaine sainte');
    expect(celebrationTypeLabels['firstVespers'], 'Premières vêpres');
    expect(celebrationTypeLabels['secondVespers'], 'Secondes vêpres');
    expect(liturgyLabels['select-compline'], 'Choisir les complies :');
    // A standalone day label retains its initial, unlike a phrase.
    expect(dayOfWeekLabels['thursday'], 'Jeudi');
    expect(liturgicalTimeLabels['paschaloctave'], 'Octave pascale');
    expect(liturgicalTimeLabelsDative['paschaloctave'], 'de l’octave pascale');
  });

  test('both office introductions distinguish versicle from response', () {
    for (final key in ['officeIntroduction', 'officeIntroductionLent']) {
      final text = liturgyLabels[key]!;
      expect(text.split('\n').take(2),
          ['V/ Dieu, viens à mon aide.', 'R/ Seigneur, à notre secours.']);
      expect(text, contains('qui est, qui était et qui vient'));
    }
  });

  test('the generated calendar and the notices agree on Remi de Reims',
      () async {
    final loader = FileSystemDataLoader();
    final index = jsonDecode(await loader.loadJson('calendar_data/index.json'))
        as Map<String, dynamic>;
    for (final zone in ['france', 'lille']) {
      final key = '$zone/remigius_of_reims_bishop';
      final notice =
          loadYaml(await loader.loadYaml('calendar_data/sanctoral/$key.yaml'));
      expect(notice['celebration']['title'], 'Saint Remi');
      expect(index[key]['title'], 'Saint Remi');
    }
    expect(
        index['roman/francis_xavier_priest']['title'], 'Saint François Xavier');
  });
  test('the two missing hymns are first in the correct offices', () async {
    final loader = FileSystemDataLoader();
    final data = await LiturgyData.load();
    for (final (date, code) in [
      (DateTime(2025, 4, 19), 'pour-inventer-d-autres-espaces'),
      (DateTime(2026, 4, 4), 'pour-inventer-d-autres-espaces'),
    ]) {
      final calendar = getCalendar(Calendar(), date, 'france', data);
      final choices = await morningDetection(calendar, date, loader);
      final office = await morningExport(
          choices.values.firstWhere((context) => context.isCelebrable));
      expect(office.hymn!.first.code, code);
      expect(office.hymn!.first.hymnData!.author, 'D. Rimaud / CNPL');
    }
    for (final date in [DateTime(2024, 12, 28), DateTime(2026, 12, 28)]) {
      final calendar = getCalendar(Calendar(), date, 'france', data);
      final choices = await readingsDetection(calendar, date, loader);
      final office = await readingsExport(
          choices.values.firstWhere((context) => context.isCelebrable));
      expect(office.hymn!.first.code, 'pourquoi-ce-lourd-silence');
      expect(office.hymn!.first.hymnData!.author, 'CFC / CNPL');
      expect(office.hymn!.map((h) => h.code), contains('une-parole-a-suffi'));
    }
  });
}
