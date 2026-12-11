import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  test('Psalm 58 only restores verses 12–16 when the option is on', () async {
    final date = DateTime(2024, 4, 12);
    final calendar = getCalendar(
      Calendar(),
      date,
      'france',
      await LiturgyData.load(),
    );
    final contexts =
        await middleOfDayDetection(calendar, date, FileSystemDataLoader());
    final chosen = contexts.values.first;
    Future<String> render(bool imprecatory) async {
      final office = await middleOfDayExport(
        chosen.copyWith(showImprecatoryVerses: imprecatory),
      );
      return office.psalmodyTierce!
          .singleWhere((p) => p.psalm == 'PSALM_58')
          .psalmData!
          .content;
    }

    final hidden = await render(false);
    final shown = await render(true);
    for (var n = 12; n <= 16; n++) {
      expect(shown, contains('{$n}'));
      expect(hidden, isNot(contains('{$n}')));
    }
    expect(shown, contains('{12}['));
    expect(hidden, isNot(contains('[')));
    expect(hidden, contains('{17}'));
    expect(shown, contains('{17}'));
  });
}
