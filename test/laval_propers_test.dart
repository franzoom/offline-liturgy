import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  late LiturgyData data;
  setUpAll(() async => data = await LiturgyData.load());

  Map<int, List<String>> day(int month, int date, [String location = 'laval']) {
    final when = DateTime(2025, month, date);
    return getCalendar(Calendar(), when, location, data)
        .getDayContent(when)!
        .feastList;
  }

  test('Le diocèse reste masqué tant que le propre est incomplet', () {
    Iterable<String> ids(List<LocationNode> nodes) sync* {
      for (final node in nodes) {
        yield node.location.id;
        yield* ids(node.children);
      }
    }

    expect(ids(data.locationTree), isNot(contains('laval')));
  });

  test('Laval conserve les rangs diocésains et les transferts fixes', () {
    expect(day(1, 17)[8], contains('laval/our_lady_of_pontmain'));
    expect(day(1, 18)[11], contains('roman/anthony_of_egypt_abbot'));
    expect(day(11, 22)[8],
        contains('laval/anniversary_of_the_dedication_of_the_cathedral'));
    expect(
        day(11, 23).values.expand((values) => values),
        isNot(
            contains('laval/anniversary_of_the_dedication_of_the_cathedral')));
    expect(day(12, 1)[12], contains('laval/tugdual_of_treguier_bishop'));
    expect(day(12, 8)[3], contains('roman/immaculate_conception'));
  });
}
