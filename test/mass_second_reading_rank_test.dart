// The readings of the feasts whose second reading depends on the rank they
// are celebrated at (outsideSolemnity), and of the solemnities and Sundays
// whose two readings must not be offered as a choice.

import 'package:offline_liturgy/classes/mass_class.dart';
import 'package:offline_liturgy/offices/masses/mass_extract.dart';
import 'package:offline_liturgy/tools/data_loader.dart';
import 'package:test/test.dart';

const _dir = 'calendar_data/sanctoral';
const _pothinus =
    'lyon/pothinus_of_lyon_bishop_blandina_of_lyon_virgin_and_companions_martyrs';
const _cathedral = 'lyon/dedication_of_the_cathedral_of_saint_john_the_baptist';

void main() {
  final loader = FileSystemDataLoader();

  /// The references of the first and second readings of [massType]
  Future<List<List<String?>>> readings(String code, int precedence,
      [String massType = 'DAY_MASS']) async {
    final masses =
        await massExtract('$_dir/$code.yaml', loader, precedence: precedence);
    final parts = masses.ofType(massType)!.readingParts!;
    return [
      for (final type in ['READING_1', 'READING_2'])
        [
          for (final part in parts.where((p) => p.partType == type))
            for (final c in part.partContents) (c as MassReading).biblicalRef,
        ],
    ];
  }

  test('firstReadingChoice: Our Lady of Fourvière', () async {
    const code = 'lyon/our_lady_of_fourviere';
    expect(await readings(code, 7), [
      ['Mi 5, 1-4a', 'Ep 1, 3-6.11-12'],
      isEmpty,
    ]);
    expect(await readings(code, 4), [
      ['Mi 5, 1-4a'],
      ['Ep 1, 3-6.11-12'],
    ]);
  });

  test('replaceFirstReading: saints Pothinus and Blandina', () async {
    for (final precedence in [8, 11, 12]) {
      expect(await readings(_pothinus, precedence), [
        ['Ap 7, 13-17'],
        isEmpty,
      ]);
    }
    expect(await readings(_pothinus, 4), [
      ['Sg 3, 1-9'],
      ['Ap 7, 13-17'],
    ]);
  });

  test('omit: Dedication of the cathedral of Lyon', () async {
    expect(await readings(_cathedral, 8), [
      ['Ap 21, 1-5a'],
      isEmpty,
    ]);
    expect(await readings(_cathedral, 4), [
      ['Ap 21, 1-5a'],
      ['He 12, 18-19.22-24'],
    ]);
  });

  test('two readings, no choice between them', () async {
    expect(await readings('roman/transfiguration_of_the_lord_sunday', 5), [
      ['Dn 7, 9-10.13-14'],
      ['2P 1, 16-19'],
    ]);
    const john = 'roman/saint_john_the_baptist';
    expect(await readings(john, 3, 'VIGIL_MASS'), [
      ['Jr 1, 4-10'],
      ['1P 1, 8-12'],
    ]);
    expect(await readings(john, 3), [
      ['Is 49, 1-6'],
      ['Ac 13, 22-26'],
    ]);
    const peterAndPaul = 'roman/saint_pieter_and_saint_paul';
    expect(await readings(peterAndPaul, 3, 'VIGIL_MASS'), [
      ['Ac 3, 1-10'],
      ['Ga 1, 11-20'],
    ]);
    expect(await readings(peterAndPaul, 3), [
      ['Ac 12, 1-11'],
      ['2Tm 4, 6-8.17-18'],
    ]);
  });
}
