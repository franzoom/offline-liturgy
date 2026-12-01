// Every Sunday has First Vespers the evening before, whatever its own
// precedence (see vespers_detection.dart's "All Sundays also have First
// Vespers"). complineDetection() only granted the Compline of the eve to a
// true solemnity (precedence <= 4) landing tomorrow, because a Sunday's own
// celebration is always ferial-coded (e.g. ot_3_0) and so was filtered out
// before the precedence check ever ran. Fixed to match Vespers: tomorrow's
// Sunday itself now always gets an eve Compline too, and — like a true
// solemnity's eve already did — it always supersedes Saturday's own ferial
// Compline rather than merely coexisting alongside it.
//
// A plain Sunday's eve keeps celebrationType 'normal', not 'solemnityeve':
// unlike a true solemnity, it does not take the dedicated "solemnity" text
// override in _complineText — confirmed against aelf_antiphons_reference_test,
// which otherwise regresses on every non-solemnity Sunday (AELF keeps the
// regular, seasonally-varying ferial Saturday antiphon for those).

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

void main() {
  late LiturgyData data;
  final dataLoader = FileSystemDataLoader();

  setUpAll(() async => data = await LiturgyData.load());

  Calendar calendarFor(DateTime date) =>
      getCalendar(Calendar(), date, 'lyon', data);

  test(
      'a plain Ordinary Time Sunday gets an eve Compline that replaces '
      "Saturday's own, with the regular (not solemnity) text", () async {
    final saturday = DateTime(2026, 1, 24); // eve of the 3rd Sunday OT 2026
    final sunday = DateTime(2026, 1, 25);
    final calendar = calendarFor(saturday);

    final complines = await complineDetection(calendar, saturday, dataLoader);

    expect(complines, hasLength(1));
    final eve = complines.values.single;
    expect(eve.isEveCompline, isTrue);
    expect(eve.context.date, sunday);
    expect(eve.context.celebrationType, 'normal');
    expect(
        eve.context.celebrationTitle, contains('Dimanche du Temps Ordinaire'));
  });

  test(
      'the 1st Sunday of Advent gets an eve Compline that replaces '
      "Saturday's own", () async {
    final saturday = DateTime(2026, 11, 28);
    final sunday = DateTime(2026, 11, 29);
    final calendar = calendarFor(saturday);

    final complines = await complineDetection(calendar, saturday, dataLoader);

    expect(complines, hasLength(1));
    final eve = complines.values.single;
    expect(eve.isEveCompline, isTrue);
    expect(eve.context.date, sunday);
    expect(eve.context.celebrationType, 'normal');
    expect(eve.context.liturgicalTime, 'advent');
    expect(eve.context.liturgicalColor, 'violet');
  });

  test('a plain weekday (not the eve of a Sunday) is unaffected', () async {
    final tuesday = DateTime(2026, 11, 24);
    final calendar = calendarFor(tuesday);

    final complines = await complineDetection(calendar, tuesday, dataLoader);

    expect(complines.values.any((c) => c.isEveCompline), isFalse);
  });

  test(
      'a true solemnity still takes the special solemnity text, unlike a '
      'plain Sunday (eve of Christ the King)', () async {
    final saturday = DateTime(2026, 11, 21);
    final calendar = calendarFor(saturday);

    final complines = await complineDetection(calendar, saturday, dataLoader);

    // Christ the King outranks the ordinary Sunday it falls on, which isn't
    // separately celebrable — only its own eve Compline remains.
    expect(complines, hasLength(1));
    final eve = complines.values.single;
    expect(eve.context.celebrationCode, 'roman/christ_king');
    expect(eve.context.celebrationType, 'solemnityeve');
  });
}
