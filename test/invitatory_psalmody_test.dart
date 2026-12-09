import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:offline_liturgy/offices/morning/invitatory_psalmody.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(LiturgyData.load);

  Future<(CelebrationContext, Morning)> laudsOn(DateTime date) async {
    final data = await LiturgyData.load();
    final calendar = getCalendar(Calendar(), date, 'france', data);
    final options =
        await morningDetection(calendar, date, FileSystemDataLoader());
    final chosen = options.values.firstWhere((option) => option.isCelebrable);
    return (chosen, await morningExport(chosen.copyWith(psalmTones: true)));
  }

  test('a section counts as a recitation of its whole psalm', () {
    expect(
      psalmCodes([
        PsalmEntry(psalm: 'PSALM_23_1'),
        PsalmEntry(psalm: 'PSALM_23_2'),
        PsalmEntry(psalm: 'PSALM_94'),
        PsalmEntry(psalm: 'OT_23'),
        PsalmEntry(),
      ]),
      {'PSALM_23', 'PSALM_94', 'OT_23'},
    );
  });

  test('4 December: Psalm 99 at Lauds is still excluded', () async {
    final (_, lauds) = await laudsOn(DateTime(2026, 12, 4));
    expect(psalmCodes(lauds.psalmody!), contains('PSALM_99'));
    expect(lauds.invitatory!.psalms, isNot(contains('PSALM_99')));
    expect(lauds.invitatory!.psalms!.first, 'PSALM_94');
  });

  test('8 December: Psalm 23 at Readings is excluded', () async {
    final (choice, lauds) = await laudsOn(DateTime(2026, 12, 8));
    expect(choice.celebrationCode, 'roman/immaculate_conception');
    expect(psalmCodes(lauds.psalmody!), isNot(contains('PSALM_23')));
    expect(await psalmsInOtherHours(choice), contains('PSALM_23'));
    expect(lauds.invitatory!.psalms, isNot(contains('PSALM_23')));
    expect(lauds.invitatory!.psalms!.first, 'PSALM_94');
    expect(lauds.invitatory!.psalmsData,
        hasLength(lauds.invitatory!.psalms!.length));
    expect(lauds.invitatory!.psalmsSvgData,
        hasLength(lauds.invitatory!.psalms!.length));
  });

  test('9 December: Psalm 66 at Vespers is excluded', () async {
    final (choice, lauds) = await laudsOn(DateTime(2026, 12, 9));
    expect(psalmCodes(lauds.psalmody!), isNot(contains('PSALM_66')));
    expect(await psalmsInOtherHours(choice), contains('PSALM_66'));
    expect(lauds.invitatory!.psalms, isNot(contains('PSALM_66')));
  });

  test('an ordinary Advent day keeps the unused alternatives in order',
      () async {
    final (_, lauds) = await laudsOn(DateTime(2026, 12, 5));
    expect(lauds.invitatory!.psalms!.first, 'PSALM_94');
    expect(lauds.invitatory!.psalms!.length, greaterThan(1));
  });
}
