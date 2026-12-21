import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart';
import 'package:offline_liturgy/tools/oration_conclusion.dart';
import 'package:test/test.dart';

void main() {
  test('long and short conclusions replace the marker', () {
    const text = 'Dieu éternel, écoute-nous. {conclusion:christ}';
    expect(resolveOrationConclusion(text, OrationLength.long),
        'Dieu éternel, écoute-nous. ${orationConclusions['christ']!['long']}');
    expect(resolveOrationConclusion(text, OrationLength.short),
        'Dieu éternel, écoute-nous. Par Jésus, le Christ, notre Seigneur.');
  });

  test('the three codes have a long and a short form', () {
    for (final code in ['christ', 'son-mentioned', 'son']) {
      for (final length in OrationLength.values) {
        expect(orationConclusions[code]![length.name], isNotEmpty);
      }
    }
  });

  test('the conclusion goes where the marker stood', () {
    expect(
        resolveOrationConclusion(
            'Prière. {conclusion:son}\n[rubric]\nAmen', OrationLength.short),
        'Prière. Toi qui vis et règnes pour les siècles des siècles.\n[rubric]\nAmen');
  });

  test('an oration laid out in lines gets its conclusion on a line of its own',
      () {
    expect(
        resolveOrationConclusion(
            'Dieu qui es bon,\n>accorde-nous la paix. {conclusion:christ}',
            OrationLength.short),
        'Dieu qui es bon,\n>accorde-nous la paix.\nPar Jésus, le Christ, notre Seigneur.');
  });

  test('an oration without marker is unchanged, an unknown code is dropped',
      () {
    expect(
        resolveOrationConclusion('Prière. Par le Christ.', OrationLength.long),
        'Prière. Par le Christ.');
    expect(
        resolveOrationConclusion(
            'Prière. {conclusion:nope}', OrationLength.long),
        'Prière.');
    expect(resolveOrationConclusions(null, OrationLength.long), isNull);
  });
}
