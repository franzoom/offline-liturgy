// Every Sunday has First Vespers the evening before, whatever its own
// precedence (see vespers_detection.dart's "All Sundays also have First
// Vespers"). complineDetection() only granted the Compline of the eve to a
// true solemnity (precedence <= 4) landing tomorrow, because a Sunday's own
// celebration is always ferial-coded (e.g. ot_3_0) and so was filtered out
// before the precedence check ever ran. Fixed to match Vespers: tomorrow's
// Sunday itself now always gets an eve Compline too.

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

void main() {
  late LiturgyData data;
  final dataLoader = FileSystemDataLoader();

  setUpAll(() async => data = await LiturgyData.load());

  Calendar calendarFor(DateTime date) =>
      getCalendar(Calendar(), date, 'lyon', data);

  test('a plain Ordinary Time Sunday still gets an eve Compline', () async {
    final saturday = DateTime(2026, 1, 24); // eve of the 3rd Sunday OT 2026
    final sunday = DateTime(2026, 1, 25);
    final calendar = calendarFor(saturday);

    final complines = await complineDetection(calendar, saturday, dataLoader);
    final eve = complines.values.where((c) => c.isEveCompline).toList();

    expect(eve, hasLength(1));
    expect(eve.single.context.date, sunday);
    expect(eve.single.context.celebrationType, 'solemnityeve');
    expect(eve.single.context.celebrationTitle,
        contains('Dimanche du Temps Ordinaire'));
    // Today's own Saturday Compline stays available too, like Vespers2
    // alongside tomorrow's First Vespers.
    expect(complines.values.any((c) => !c.isEveCompline), isTrue);
  });

  test('the 1st Sunday of Advent gets an eve Compline from Saturday on',
      () async {
    final saturday = DateTime(2026, 11, 28);
    final sunday = DateTime(2026, 11, 29);
    final calendar = calendarFor(saturday);

    final complines = await complineDetection(calendar, saturday, dataLoader);
    final eve = complines.values.where((c) => c.isEveCompline).toList();

    expect(eve, hasLength(1));
    expect(eve.single.context.date, sunday);
    expect(eve.single.context.liturgicalTime, 'advent');
    expect(eve.single.context.liturgicalColor, 'violet');
  });

  test('a plain weekday (not the eve of a Sunday) is unaffected', () async {
    final tuesday = DateTime(2026, 11, 24);
    final calendar = calendarFor(tuesday);

    final complines = await complineDetection(calendar, tuesday, dataLoader);

    expect(complines.values.any((c) => c.isEveCompline), isFalse);
  });

  test(
      'a solemnity still wins outright over a non-privileged Sunday (eve of '
      'Christ the King)', () async {
    final saturday = DateTime(2026, 11, 21);
    final calendar = calendarFor(saturday);

    final complines = await complineDetection(calendar, saturday, dataLoader);

    // Christ the King outranks the ordinary Sunday it falls on, which isn't
    // separately celebrable — only its own eve Compline remains.
    expect(complines, hasLength(1));
    expect(complines.values.single.context.celebrationCode,
        'roman/christ_king');
  });
}
