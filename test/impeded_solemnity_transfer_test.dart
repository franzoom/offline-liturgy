// A solemnity impeded by a day of higher rank is transferred, not
// suppressed (UNLY 60): to the nearest day, before or after, that ranks
// below the feasts (precedence > 8); the following one when both are as
// near (UNLY 5: the Monday after a privileged Sunday).

import 'package:test/test.dart';
import 'package:offline_liturgy/offline_liturgy.dart';

void main() {
  late LiturgyData data;

  setUpAll(() async => data = await LiturgyData.load());

  /// The dates of [code] in the calendar of [location] around [date].
  List<DateTime> datesOf(String code, String location, DateTime date) {
    final calendar = getCalendar(Calendar(), date, location, data);
    return [
      for (final MapEntry(key: day, value: content)
          in calendar.calendarData.entries)
        if (content.feastList.values.any((keys) => keys.contains(code))) day,
    ]..sort();
  }

  group('a proper solemnity', () {
    test('goes back to the day before when it is the nearest free day', () {
      // Saint Irenaeus in Lyon (June 28), Sacred Heart in 2030: June 27 is
      // free, June 29 is Saints Peter and Paul, June 30 a Sunday
      final dates =
          datesOf('lyon/irenaeus_of_lyon_bishop', 'lyon', DateTime(2030, 3, 1));
      expect(dates, contains(DateTime(2030, 6, 27)));
      expect(dates, isNot(contains(DateTime(2030, 6, 28))));
    });

    test('on Pentecost goes to the Monday, past a feast the day before', () {
      // Saint Flour (June 1), Pentecost in 2031; May 31 is the Visitation
      final dates = datesOf(
          'saint_flour/florus_bishop', 'saint_flour', DateTime(2031, 3, 1));
      expect(dates, contains(DateTime(2031, 6, 2)));
      expect(dates, isNot(contains(DateTime(2031, 6, 1))));
    });

    test('on a Sunday of Easter goes to the Monday, not the Saturday', () {
      // Our Lady of Africa (April 30), 3rd Sunday of Easter in 2028
      final dates = datesOf('north-africa/our_lady_of_africa', 'north-africa',
          DateTime(2028, 3, 1));
      expect(dates, contains(DateTime(2028, 5, 1)));
      expect(dates, isNot(contains(DateTime(2028, 4, 30))));
    });

    test('in the Easter Octave goes after the 2nd Sunday, past a feast', () {
      // April 30, 2038 is Friday in the Octave; Monday, May 3, is the feast
      // of Saints Philip and James
      final dates = datesOf('north-africa/our_lady_of_africa', 'north-africa',
          DateTime(2038, 3, 1));
      expect(dates, contains(DateTime(2038, 5, 4)));
      expect(dates, isNot(contains(DateTime(2038, 4, 30))));
    });

    test('keeps its date and origin when not impeded', () {
      final calendar =
          getCalendar(Calendar(), DateTime(2026, 3, 1), 'north-africa', data);
      final day = calendar.getDayContent(DateTime(2026, 4, 30))!;
      expect(day.feastList[4], contains('north-africa/our_lady_of_africa'));
      expect(day.feastOrigins['north-africa/our_lady_of_africa']?.name,
          'Afrique du Nord');
    });
  });

  group('transferImpededSolemnities', () {
    // From the Friday before Palm Sunday to the Tuesday after the 2nd Sunday
    // of Easter, 2027: Lent weekdays (9), Holy Week and the Octave (2), the
    // Triduum and Easter (1), then Easter weekdays (13)
    final easterDay = DateTime(2027, 3, 28);

    Calendar holyWeekAndOctave() {
      final calendar = Calendar();
      for (var shift = -9; shift <= 9; shift++) {
        calendar.addDayContent(
            easterDay.shift(shift),
            DayContent(
              liturgicalYear: 2027,
              liturgicalTime: shift < 0 ? 'lent' : 'paschaltime',
              defaultCelebrationTitle: 'day_$shift',
              precedence: switch (shift) {
                < -7 => 9,
                >= -3 && <= 0 => 1,
                <= 7 => 2,
                _ => 13,
              },
              liturgicalColor: 'white',
              breviaryWeek: 1,
            ));
      }
      return calendar;
    }

    test('sends a Holy Week solemnity back before Palm Sunday', () {
      final calendar = holyWeekAndOctave();
      final holyTuesday = easterDay.shift(-5);
      calendar.addItemToDay(holyTuesday, 4, 'here/patron');
      calendar.setFeastOrigin(holyTuesday, 'here/patron', 'Ici', 'ici');
      calendar.transferImpededSolemnities();

      final saturday = calendar.getDayContent(easterDay.shift(-8))!;
      expect(saturday.feastList[4], ['here/patron']);
      expect(saturday.feastOrigins['here/patron']?.name, 'Ici');
      expect(calendar.getDayContent(holyTuesday)!.feastList, isEmpty);
      expect(calendar.getDayContent(holyTuesday)!.feastOrigins, isEmpty);
    });

    test('sends a solemnity late in the Octave after the 2nd Sunday', () {
      final calendar = holyWeekAndOctave();
      calendar.addItemToDay(easterDay.shift(5), 4, 'here/patron');
      calendar.transferImpededSolemnities();
      expect(calendar.getDayContent(easterDay.shift(8))!.feastList[4],
          ['here/patron']);
    });

    test('places two solemnities aiming at the same day one after the other',
        () {
      final calendar = holyWeekAndOctave();
      calendar.addItemToDay(easterDay.shift(-6), 4, 'here/patron');
      calendar.addItemToDay(easterDay.shift(-5), 4, 'here/titular');
      calendar.transferImpededSolemnities();

      expect(calendar.getDayContent(easterDay.shift(-8))!.feastList[4],
          ['here/patron']);
      expect(calendar.getDayContent(easterDay.shift(-9))!.feastList[4],
          ['here/titular']);
    });
  });
}
