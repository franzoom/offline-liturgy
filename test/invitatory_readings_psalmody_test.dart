import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

/// The invitatory never offers a psalm already said at Lauds or at the
/// Office of Readings of the same celebration.
void main() {
  Future<(Morning, Readings)> officesOn(DateTime date) async {
    final data = await LiturgyData.load();
    final calendar = getCalendar(Calendar(), date, 'france', data);
    final options =
        await morningDetection(calendar, date, FileSystemDataLoader());
    final chosen = options.values.firstWhere((option) => option.isCelebrable);
    return (
      await morningExport(chosen),
      await readingsExport(chosen.copyWith(celebrationType: 'readings')),
    );
  }

  Set<String> codes(List<PsalmEntry>? psalmody) => {
        for (final entry in psalmody ?? const <PsalmEntry>[])
          if (entry.psalm case final String code) code,
      };

  test('8 December: Psalm 23 of the Office of Readings is excluded', () async {
    final (lauds, readings) = await officesOn(DateTime(2026, 12, 8));
    expect(codes(readings.psalmody), contains('PSALM_23'));
    expect(codes(lauds.psalmody), isNot(contains('PSALM_23')));
    expect(lauds.invitatory!.psalms, isNot(contains('PSALM_23')));
    expect(lauds.invitatory!.psalms!.first, 'PSALM_94');
  });

  test('the invitatory shares no psalm with Lauds or Readings', () async {
    for (var day = DateTime(2026, 11, 29);
        day.isBefore(DateTime(2027, 1, 10));
        day = day.add(const Duration(days: 1))) {
      final (lauds, readings) = await officesOn(day);
      final used = {...codes(lauds.psalmody), ...codes(readings.psalmody)};
      expect(lauds.invitatory?.psalms ?? const <String>[],
          everyElement(isNot(isIn(used))),
          reason: '$day');
    }
  });
}
