// Where Ascension is moved to Sunday (Canada), the Wednesday evening to the
// Saturday of the 6th week of Easter are read from
// easter_6_D_before_ascension.yaml. The breviary's rubric: on Wednesday
// evening, the texts of the previous Wednesday; on Thursday, those of
// Friday; on Friday, those of Saturday; on Saturday, those of the 7th
// Sunday, each with its own oration — Thursday with its own Gospel canticle
// antiphons too. The psalmody stays that of the day in the psalter, and so
// does the verse of the Office of Readings.
//
// Expected values as published by AELF for Canada (2025; Saturday in 2026,
// May 31, 2025 being the Visitation), psalm references in this package's
// codes.

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

/// [text] without its no-break spaces and typographic apostrophes, to
/// compare its beginning with AELF's.
String _plain(String? text) => (text ?? '')
    .replaceAll(RegExp('[\u00a0\u202f]'), ' ')
    .replaceAll('\u2019', "'")
    .trim();

Matcher _startsWith(String prefix) => predicate<String?>(
    (text) => _plain(text).startsWith(prefix), 'starts with "$prefix"');

List<String?> _psalms(List<PsalmEntry>? psalmody) =>
    [for (final entry in psalmody ?? <PsalmEntry>[]) entry.psalm];

String? _firstAntiphon(List<PsalmEntry>? psalmody) =>
    psalmody?.first.antiphon?.first;

String? _gospelAntiphon(HourPrayer office) =>
    office.evangelicAntiphon?.values.first.first;

/// Lauds or Vespers as published by AELF.
typedef _Hour = ({
  List<String> psalms,
  String antiphon,
  String reading,
  String? gospelAntiphon,
  String oration,
});

/// The Office of Readings as published by AELF.
typedef _Readings = ({
  List<String> psalms,
  String verse,
  String reading,
  String patristic,
});

/// Middle of Day as published by AELF: the readings of Tierce, Sexte and
/// None, each null when not checked.
typedef _MiddleOfDay = ({
  List<String> psalms,
  String? tierce,
  String? sexte,
  String? none,
});

typedef _Day = ({
  DateTime date,
  _Hour? morning,
  _Hour? vespers,
  _Readings readings,
  _MiddleOfDay middleOfDay,
});

final _days = <_Day>[
  // Wednesday: only the evening follows the rubric
  (
    date: DateTime(2025, 5, 28),
    morning: (
      psalms: ['PSALM_76', 'OT_3', 'PSALM_96'],
      antiphon: 'Les eaux te virent, ô Dieu',
      reading: 'Rm 6, 8-11',
      gospelAntiphon: null,
      oration: 'Puisque nous célébrons dans la foi',
    ),
    vespers: (
      psalms: ['PSALM_61', 'PSALM_66', 'NT_6'],
      antiphon: 'Pas de trouble en votre cœur',
      reading: 'He 7, 24-27',
      gospelAntiphon: 'Si vous demeurez en moi',
      oration: 'Puisque nous célébrons dans la foi',
    ),
    readings: (
      psalms: ['PSALM_38_1', 'PSALM_38_2', 'PSALM_51'],
      verse: "V/ Dieu a ressuscité le Christ d'entre les morts",
      reading: '1Jn 2, 18-29',
      patristic: 'Sermon de saint Léon le Grand',
    ),
    middleOfDay: (
      psalms: ['PSALM_118_8', 'PSALM_54_1_2', 'PSALM_54_3'],
      tierce: 'Rm 4, 24b-25',
      sexte: null,
      none: null,
    ),
  ),
  (
    date: DateTime(2025, 5, 29),
    morning: (
      psalms: ['PSALM_79', 'OT_19', 'PSALM_80'],
      antiphon: 'Je suis la vigne, et vous, les sarments',
      reading: 'Ac 5, 30-32',
      gospelAntiphon: 'Encore un peu, vous ne me verrez plus',
      oration: 'Dieu qui as donné à ton peuple de participer',
    ),
    vespers: (
      psalms: ['PSALM_71_1', 'PSALM_71_2', 'NT_10'],
      antiphon: "Dieu l'a fait juge des vivants et des morts",
      reading: 'He 5, 8-10',
      gospelAntiphon: 'Votre affliction se changera en joie',
      oration: 'Dieu qui as donné à ton peuple de participer',
    ),
    readings: (
      psalms: ['PSALM_43_1', 'PSALM_43_2', 'PSALM_43_3'],
      verse: 'V/ Dieu qui a ressuscité le Seigneur',
      reading: '1Jn 3, 1-10',
      patristic: 'Sermon de saint Léon le Grand',
    ),
    middleOfDay: (
      psalms: ['PSALM_118_9', 'PSALM_55', 'PSALM_56'],
      tierce: 'Ac 2, 32-36',
      sexte: 'Ga 3, 27-28',
      none: '1Co 5, 7-8',
    ),
  ),
  (
    date: DateTime(2025, 5, 30),
    morning: (
      psalms: ['PSALM_50', 'OT_43', 'PSALM_147'],
      antiphon: 'Prends confiance, mon fils',
      reading: 'Rm 14, 7-9',
      gospelAntiphon: 'Mon Père vous donnera tout ce que vous demanderez',
      oration: 'Seigneur, écoute nos prières',
    ),
    vespers: (
      psalms: ['PSALM_114', 'PSALM_120', 'NT_11'],
      antiphon: "Le Seigneur m'a délivré des angoisses de la mort",
      reading: '1P 2, 9-10',
      gospelAntiphon: 'Je ne vous laisserai pas orphelins',
      oration: 'Seigneur, écoute nos prières',
    ),
    readings: (
      psalms: ['PSALM_37_1', 'PSALM_37_2', 'PSALM_37_3'],
      verse: 'V/ En ta résurrection, ô Christ',
      reading: '1Jn 3, 11-17',
      patristic: 'Commentaire de saint Augustin',
    ),
    middleOfDay: (
      psalms: ['PSALM_118_10', 'PSALM_58', 'PSALM_59'],
      tierce: 'Rm 5, 10-11',
      sexte: '1Co 15, 20-22',
      none: '2Co 5, 14-15',
    ),
  ),
  // Saturday: its evening is the Ascension's First Vespers
  (
    date: DateTime(2026, 5, 16),
    morning: (
      psalms: ['PSALM_91', 'OT_2', 'PSALM_8'],
      antiphon: 'Par tes actions, Seigneur',
      reading: 'Ac 10, 40-43',
      gospelAntiphon: "Sur la terre, je t'ai glorifié",
      oration: 'Forme-nous, Seigneur',
    ),
    vespers: null,
    readings: (
      psalms: ['PSALM_105_1', 'PSALM_105_2', 'PSALM_105_3'],
      verse: 'V/ Dieu nous a fait renaître',
      reading: '1Jn 3, 18-24',
      patristic: 'Homélie de saint Grégoire de Nysse',
    ),
    middleOfDay: (
      psalms: ['PSALM_118_11', 'PSALM_60', 'PSALM_63'],
      tierce: '1Co 15, 3b-5',
      sexte: 'Ep 2, 4-6a',
      none: 'Rm 6, 4',
    ),
  ),
];

void main() {
  late LiturgyData data;
  final dataLoader = FileSystemDataLoader();
  late Calendar calendar;

  setUpAll(() async {
    data = await LiturgyData.load();
    // Liturgical years 2025 and 2026
    calendar = getCalendar(Calendar(), DateTime(2025, 1, 1), 'canada', data);
  });

  /// The celebration of [code] among an office's [detected] ones.
  CelebrationContext ofCode(
          Map<String, CelebrationContext> detected, String code) =>
      detected.values.firstWhere(
          (c) => c.celebrationCode == code && c.celebrationType != 'vespers1');

  void expectHour(HourPrayer office, _Hour expected) {
    expect(_psalms(office.psalmody), expected.psalms);
    expect(_firstAntiphon(office.psalmody), _startsWith(expected.antiphon));
    expect(office.reading?.biblicalReference, expected.reading);
    if (expected.gospelAntiphon != null) {
      expect(_gospelAntiphon(office), _startsWith(expected.gospelAntiphon!));
    }
    expect(office.oration?.first, _startsWith(expected.oration));
  }

  for (final day in _days) {
    final date = day.date;
    final code = 'easter_6_${date.weekday}_before_ascension';

    group('$code (${date.toIso8601String().substring(0, 10)})', () {
      test('Lauds', () async {
        final context =
            ofCode(await morningDetection(calendar, date, dataLoader), code);
        expectHour(await morningExport(context), day.morning!);
      });

      if (day.vespers != null) {
        test('Vespers', () async {
          final context =
              ofCode(await vespersDetection(calendar, date, dataLoader), code);
          expectHour(await vespersExport(context), day.vespers!);
        });
      }

      test('Office of Readings', () async {
        final context =
            ofCode(await readingsDetection(calendar, date, dataLoader), code);
        final readings = await readingsExport(context);
        expect(_psalms(readings.psalmody), day.readings.psalms);
        expect(readings.verse, _startsWith(day.readings.verse));
        expect(readings.biblicalReading?.first.ref, day.readings.reading);
        expect(readings.patristicReading?.first.title,
            _startsWith(day.readings.patristic));
      });

      test('Middle of Day', () async {
        final context = ofCode(
            await middleOfDayDetection(calendar, date, dataLoader), code);
        final middle = await middleOfDayExport(context);
        expect(_psalms(middle.psalmody), day.middleOfDay.psalms);
        for (final (hour, expected) in [
          (middle.tierce, day.middleOfDay.tierce),
          (middle.sexte, day.middleOfDay.sexte),
          (middle.none, day.middleOfDay.none),
        ]) {
          if (expected != null) {
            expect(hour?.reading?.biblicalReference, expected);
          }
        }
      });
    });
  }
}
