import 'dart:convert';
import 'dart:io';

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

  test('ferial titles use French capitals, and indexed titles match YAML',
      () async {
    final loader = FileSystemDataLoader();
    final index = jsonDecode(await loader.loadJson('calendar_data/index.json'))
        as Map<String, dynamic>;
    final dir = Directory('assets/calendar_data/ferial_days');
    final titleByCode = <String, String>{};
    for (final file in dir.listSync().whereType<File>()) {
      if (!file.path.endsWith('.yaml')) continue;
      final doc = loadYaml(file.readAsStringSync());
      final celebration = doc is YamlMap ? doc['celebration'] : null;
      // Some ferial files are content-only supplements, not celebrations.
      if (celebration is! YamlMap || celebration['title'] is! String) continue;
      final code = file.uri.pathSegments.last.replaceAll('.yaml', '');
      final title = celebration['title'] as String;
      titleByCode[code] = title;
      expect(
          title,
          isNot(matches(RegExp(
              r' Dimanche |Temps [Oo]rdinaire|[Tt]emps Pascal|^(Lundi|Mardi|Mercredi|Jeudi|Vendredi|Samedi) Saint$'))),
          reason: code);
      if (index.containsKey(code)) {
        expect(index[code]['title'], title, reason: 'indexed title: $code');
      }
    }
    expect(titleByCode, isNotEmpty);
    for (final entry in index.entries) {
      if (entry.value['dir'] == 'ferial_days') {
        expect(titleByCode[entry.key], entry.value['title'],
            reason: 'indexed ferial title: ${entry.key}');
      }
    }
    expect(titleByCode['advent_1_0'], 'Premier dimanche de l’Avent');
    expect(titleByCode['ot_2_0'], 'Deuxième dimanche du temps ordinaire');
    expect(titleByCode['easter_6_4_before_ascension'],
        'Jeudi de la sixième semaine du temps pascal (avant l’Ascension)');
    expect(titleByCode['lent_6_4'], 'Jeudi saint');
    // These are correctly capitalized celebration names, not generic labels.
    expect(titleByCode['christmas_1_0'], 'Dimanche de la Sainte Famille');
    expect(titleByCode['lent_6_0'],
        'Dimanche des Rameaux et de la Passion du Seigneur');
  });

  test('the eight ordinary-time preface titles have lowercase qualifiers',
      () async {
    final loader = FileSystemDataLoader();
    for (var n = 1; n <= 8; n++) {
      final doc = loadYaml(await loader
          .loadYaml('mass_missal/prefaces/sundays_in_ordinary_time_$n.yaml'));
      expect(doc['title'], contains('des dimanches du temps ordinaire'));
    }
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
