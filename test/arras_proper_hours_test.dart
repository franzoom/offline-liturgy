import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  const vaast = 'arras/vaast_of_arras_bishop';
  test('Vaast keeps the pastoral psalms with the three proper antiphons',
      () async {
    final date = DateTime(2026, 2, 6);
    final calendar = getCalendar(Calendar(), date, 'arras', data);
    final mornings = await morningDetection(calendar, date, loader);
    final lauds = await morningExport(
        mornings.values.firstWhere((c) => c.celebrationCode == vaast));
    expect(lauds.psalmody!.map((p) => p.psalm),
        ['PSALM_62', 'OT_41', 'PSALM_149']);
    expect(lauds.psalmody!.map((p) => p.antiphon!.single),
        everyElement(contains('Vaast')));
    expect(
        lauds.evangelicAntiphon!['antiphon']!.first, contains('deux malades'));
    expect(lauds.oration!.first, contains('ressentir sa protection'));

    final evenings = await vespersDetection(calendar, date, loader);
    final office = await vespersExport(
        evenings.values.firstWhere((c) => c.celebrationCode == vaast));
    expect(office.psalmody!.map((p) => p.psalm),
        ['PSALM_14', 'PSALM_111', 'NT_11']);
    expect(office.evangelicAntiphon!['antiphon']!.first,
        contains('nuée lumineuse'));
  });

  test('Vaast has first Vespers only when raised to a local solemnity',
      () async {
    final date = DateTime(2026, 2, 6);
    final eve = date.subtract(const Duration(days: 1));
    final calendar = getCalendar(Calendar(), eve, 'arras', data);
    final ordinary = await vespersDetection(calendar, eve, loader);
    expect(ordinary.values.any((c) => c.celebrationCode == vaast), isFalse);
    final raised = await vespersDetection(calendar, eve, loader,
        precedenceOverride: (d, code) => d == date && code == vaast ? 4 : null);
    final office = await vespersExport(raised.values
        .firstWhere((c) => c.celebrationCode == vaast && c.isFirstVespers));
    expect(office.psalmody!.map((p) => p.psalm),
        ['PSALM_112', 'PSALM_145', 'NT_4']);
    expect(
        office.evangelicAntiphon!['antiphon']!.first, contains('roi Clovis'));
  });

  test('Omer and Amand use their proper canticle antiphons', () async {
    for (final (date, code, word) in [
      (DateTime(2026, 9, 9), 'arras/audomar_of_terouenne_bishop', 'Omer'),
      (DateTime(2026, 2, 7), 'arras/amand_bishop', 'Amand'),
    ]) {
      final calendar = getCalendar(Calendar(), date, 'arras', data);
      final mornings = await morningDetection(calendar, date, loader);
      final lauds = await morningExport(
          mornings.values.firstWhere((c) => c.celebrationCode == code));
      final evenings = await vespersDetection(calendar, date, loader);
      final vespers = await vespersExport(
          evenings.values.firstWhere((c) => c.celebrationCode == code));
      expect(lauds.evangelicAntiphon!['antiphon']!.first, contains(word));
      expect(vespers.evangelicAntiphon!['antiphon']!.first, contains(word));
    }
  });
}
