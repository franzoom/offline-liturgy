import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  Map<int, List<String>> day(int month, int date,
      [String location = 'toulouse']) {
    final when = DateTime(2025, month, date);
    return getCalendar(Calendar(), when, location, data)
        .getDayContent(when)!
        .feastList;
  }

  test('Toulouse keeps one location and one celebration per saint', () {
    expect(data.locationData['toulouse']!.parent, 'france');
    expect(data.locationData.keys.where((id) => id.startsWith('toulouse_')),
        isEmpty);
    for (final (month, date, precedence, saint) in [
      (1, 28, 8, 'thomas_aquinas_priest'),
      (2, 18, 11, 'bernadette_soubirous_virgin'),
      (5, 29, 12, 'raymond_costeran_and_companions_martyrs'),
      (7, 28, 12, 'urban_ii_pope'),
      (8, 19, 11, 'louis_of_toulouse_bishop'),
    ]) {
      final entries = day(month, date);
      expect(entries[precedence], contains('toulouse/$saint'));
      expect(
        entries.values
            .expand((codes) => codes)
            .where((code) => code.endsWith('/$saint')),
        ['toulouse/$saint'],
      );
    }
    expect(day(1, 28, 'france')[10], contains('roman/thomas_aquinas_priest'));
    expect(day(2, 18, 'france')[12],
        contains('france/bernadette_soubirous_virgin'));
  });

  test('Local solemnities do not replace diocesan feasts', () {
    expect(day(8, 30)[8],
        contains('toulouse/anniversary_of_the_dedication_of_the_cathedral'));
    expect(day(11, 29)[8],
        contains('toulouse/saturnin_of_toulouse_bishop_and_martyr'));
  });
}
