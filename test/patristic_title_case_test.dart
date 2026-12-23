import 'dart:io';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/offices/readings/readings_extract.dart';
import 'package:offline_liturgy/assets/libraries/biblical_book_labels.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

Iterable<String> _patristicTitles(dynamic node,
    {bool inReading = false}) sync* {
  if (node is Map) {
    for (final entry in node.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is String &&
          const [
            'patristicReading',
            'patristicReadingA',
            'patristicReadingB',
            'patristicReadingC'
          ].contains(key)) {
        yield* _patristicTitles(value, inReading: true);
      } else if (inReading && key == 'title' && value is String) {
        if (value.isNotEmpty) yield value;
      } else {
        yield* _patristicTitles(value);
      }
    }
  } else if (node is List) {
    for (final value in node) {
      yield* _patristicTitles(value, inReading: inReading);
    }
  }
}

void main() {
  test('patristic headings are not supplied in full capitals', () {
    final files = Directory('assets/calendar_data')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.yaml'));
    final failures = <String>[];
    var count = 0;
    for (final file in files) {
      for (final title in _patristicTitles(loadYaml(file.readAsStringSync()))) {
        count++;
        // Roman numerals and series abbreviations can remain in capitals;
        // the surrounding caption must have ordinary mixed case.
        if (title == title.toUpperCase() && title != title.toLowerCase()) {
          failures.add('${file.path}: $title');
        }
      }
    }
    expect(count, greaterThan(900));
    expect(failures, isEmpty);
  });

  test('Advent Office of Readings exports natural French attribution',
      () async {
    final loader = FileSystemDataLoader();
    final data = await LiturgyData.load();
    final date = DateTime(2026, 12, 23);
    final calendar = getCalendar(Calendar(), date, 'france', data);
    final choices = await readingsDetection(calendar, date, loader);
    final office = await readingsExport(choices.values.singleWhere(
      (context) => context.celebrationCode.startsWith('advent-23_'),
    ));
    final patristic = office.patristicReading!.single;
    expect(patristic.title,
        'Traité de saint Hippolyte de Rome contre l’hérésie de Noet');
    expect(patristic.subtitle, '« Le mystère aujourd’hui manifesté... »');
    // Biblical reading still uses its own title, with its normal spelling.
    expect(readingAnnouncement(office.biblicalReading!.first.ref),
        'Lecture du livre du prophète Isaïe');
    expect(patristic.content, isNotEmpty);
    expect(patristic.responsory, isNotEmpty);
  });

  test('year-specific readings preserve names and their independent subtitles',
      () async {
    final loader = FileSystemDataLoader();
    const path = 'calendar_data/ferial_days/lent_4_0.yaml';
    final yearA = (await readingsExtract(path, loader, year: 'A'))
        .patristicReading!
        .single;
    final yearC = (await readingsExtract(path, loader, year: 'C'))
        .patristicReading!
        .single;
    expect(yearA.title, 'Commentaire de saint Augustin sur l’Évangile de Jean');
    expect(yearA.subtitle, 'Jésus, Lumière et Chemin');
    expect(yearC.title, 'Homélie de saint Pierre Chrysologue');
    expect(yearC.subtitle, 'Le pardon du Père');
  });

  test('Roman numerals and bibliographic sigla survive the reformatted title',
      () async {
    final loader = FileSystemDataLoader();
    final reading =
        await readingsExtract('calendar_data/ferial_days/ot_32_6.yaml', loader);
    expect(reading.patristicReading!.single.title, 'Homélie du II^e siècle');
    final local = await readingsExtract(
        'calendar_data/sanctoral/angouleme/gautier_of_lesterps_abbot.yaml',
        loader);
    expect(local.patristicReading!.single.title,
        'Homélie de saint Grégoire le Grand sur l’Évangile (5, PL 76)');
  });

  test('Académie exceptions remain capitals: Saint Louis and Sainte Vierge',
      () async {
    final loader = FileSystemDataLoader();
    for (final region in ['france', 'roman', 'versailles']) {
      final office = await readingsExtract(
          'calendar_data/sanctoral/$region/louis_ix_of_france.yaml', loader);
      expect(office.patristicReading!.single.title,
          'Enseignements de Saint Louis à son fils aîné Philippe');
    }
    final gonzaga = await readingsExtract(
        'calendar_data/sanctoral/roman/aloysius_gonzaga_religious.yaml',
        loader);
    expect(gonzaga.patristicReading!.single.title,
        'Dernière lettre de saint Louis de Gonzague à sa mère');
    final nativity = await readingsExtract(
        'calendar_data/sanctoral/roman/nativity_of_the_blessed_virgin_mary.yaml',
        loader);
    expect(nativity.patristicReading!.single.title,
        contains('Sainte Mère de Dieu'));
  });
}
