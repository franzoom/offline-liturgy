import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  final loader = FileSystemDataLoader();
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

  test('Le formulaire de Pontmain est propre à Laval', () async {
    final date = DateTime(2025, 1, 17);
    final calendar = getCalendar(Calendar(), date, 'laval', data);
    final contexts = (await massDetection(calendar, date, loader)).values;
    final context = contexts.firstWhere(
        (item) => item.celebrationCode == 'laval/our_lady_of_pontmain');
    final mass = await massExport(context);
    expect(mass.collect, isNotEmpty);
    final proper = await massExport(
      context.copyWith(massReadingSource: MassReadingSource.proper),
    );
    expect(proper.readingParts?.map((e) => e.partType),
        ['READING_1', 'PSALM', 'GOSPEL']);
    final parts = proper.readingParts!;
    expect(
        (parts[0].partContents.first as MassReading).biblicalRef, 'Is 9, 1-6');
    expect((parts[1].partContents.first as MassPsalm).biblicalRef,
        'Lc 1, 46b-47, 48-49, 50-51, 52-53, 54-55');
    expect(
        (parts[2].partContents.first as MassGospel).biblicalRef, 'Jn 2, 1-11');
    expect(mass.collect!.first, contains('persévérants dans la prière'));
    expect(mass.prayerAfterCommunion!.first, contains('ferment de l’unité'));
    expect(day(1, 17, 'france')[8] ?? [],
        isNot(contains('laval/our_lady_of_pontmain')));
  });
}
