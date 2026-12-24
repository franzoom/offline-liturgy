import 'package:offline_liturgy/assets/libraries/french_liturgy_labels.dart';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  test('French title composition keeps names and meaningful qualifiers', () {
    final cases = {
      'Nativité du Seigneur': 'de la Nativité du Seigneur',
      'Ascension du Seigneur': 'de l’Ascension du Seigneur',
      'Épiphanie du Seigneur': 'de l’Épiphanie du Seigneur',
      'La Sainte Trinité': 'de la Sainte Trinité',
      'Le Saint Sacrement du Corps et du Sang du Christ':
          'du Saint Sacrement du Corps et du Sang du Christ',
      'Les saints évêques de Coutances et Avranches':
          'des saints évêques de Coutances et Avranches',
      'L’Assomption': 'de l’Assomption',
      'Premier dimanche de l’Avent': 'du premier dimanche de l’Avent',
      'Vingt-et-unième dimanche du temps ordinaire':
          'du vingt-et-unième dimanche du temps ordinaire',
      'Dimanche des Rameaux et de la Passion du Seigneur':
          'du dimanche des Rameaux et de la Passion du Seigneur',
      'Sainte Agathe, vierge et martyre': 'de sainte Agathe, vierge et martyre',
      'Saint Pierre et saint Paul, apôtres':
          'de saint Pierre et saint Paul, apôtres',
      'Saints Donatien et Rogatien': 'des saints Donatien et Rogatien',
      'Saint Louis, roi de France': 'de Saint Louis, roi de France',
      'Saint Louis-Marie Grignon de Montfort':
          'de saint Louis-Marie Grignon de Montfort',
      'Notre-Dame du Rosaire': 'de Notre-Dame du Rosaire',
      'Tous les Saints': 'de tous les saints',
      'Bienheureux martyrs de Paris': 'des bienheureux martyrs de Paris',
      'Dédicace de l’église': 'de la dédicace de l’église',
      'Dédicace de la cathédrale Saint-Louis de Versailles, fête dans le diocèse (solennité à la cathédrale)':
          'de la dédicace de la cathédrale Saint-Louis de Versailles, fête dans le diocèse (solennité à la cathédrale)',
    };
    for (final entry in cases.entries) {
      expect(numberedVespersTitle(entry.key, first: true),
          'Premières vêpres ${entry.value}');
      expect(numberedVespersTitle(entry.key, first: false),
          'Secondes vêpres ${entry.value}');
    }
    expect(
        numberedVespersTitle('Bienheureux Édouard Poppe, prêtre',
            first: true, celebrationTitle: 'Bienheureux Édouard Poppe'),
        'Premières vêpres du bienheureux Édouard Poppe, prêtre');
    expect(
        numberedVespersTitle('Bienheureux Pierre Claverie et ses compagnons',
            first: true),
        'Premières vêpres des bienheureux Pierre Claverie et ses compagnons');
    expect(
        numberedVespersTitle(
            'Bienheureux Claude, Eustache, Louis-Joseph et Pierre-Nicolas, martyrs',
            first: false,
            celebrationTitle:
                'Bienheureux Claude, Eustache, Louis-Joseph et Pierre-Nicolas'),
        'Secondes vêpres des bienheureux Claude, Eustache, Louis-Joseph et Pierre-Nicolas, martyrs');
    expect(numberedVespersTitle('Bienheureux Nom, titre inconnu', first: true),
        'Premières vêpres — Bienheureux Nom, titre inconnu');
    expect(numberedVespersTitle('', first: true), 'Premières vêpres');
    expect(numberedVespersTitle('Titre inconnu (propre local)', first: false),
        'Secondes vêpres — Titre inconnu (propre local)');
  });

  group('real office detection', () {
    late LiturgyData data;
    final loader = FileSystemDataLoader();
    setUpAll(() async => data = await LiturgyData.load());
    Calendar calendar(DateTime date) =>
        getCalendar(Calendar(), date, 'lyon', data);
    Future<Map<String, CelebrationContext>> offices(DateTime date,
            {PrecedenceOverride? override}) =>
        vespersDetection(calendar(date), date, loader,
            precedenceOverride: override);

    test('Christmas Eve: same liturgical identity, natural title', () async {
      final date = DateTime(2026, 12, 24);
      final result = await offices(date);
      final entry = result.entries.first;
      expect(entry.key, 'I Vespers: Nativité du Seigneur');
      expect(entry.value.celebrationGlobalName, 'Nativité du Seigneur');
      expect(entry.value.officeDescription,
          'Premières vêpres de la Nativité du Seigneur');
      expect(entry.value.date, DateTime(2026, 12, 25));
      expect(entry.value.isFirstVespers, isTrue);
      expect(entry.value.isCelebrable, isTrue);
      final day = await offices(DateTime(2026, 12, 25));
      final christmas =
          day.values.firstWhere((c) => c.celebrationCode == 'roman/nativity');
      expect(christmas.officeDescription,
          'Secondes vêpres de la Nativité du Seigneur');
    });

    test('first Sunday of Advent and an ordinary weekday', () async {
      final first = (await offices(DateTime(2026, 11, 28))).values.first;
      expect(first.officeDescription,
          'Premières vêpres du premier dimanche de l’Avent');
      expect(first.isFirstVespers, isTrue);
      final weekday = (await offices(DateTime(2027, 2, 4))).values.first;
      expect(weekday.officeDescription, weekday.celebrationGlobalName);
      expect(weekday.isSecondVespers, isTrue);
    });

    test('local solemnity candidate and actual first Vespers agree', () async {
      final date = DateTime(2027, 2, 4);
      const code = 'roman/agatha_of_sicily_virgin';
      final candidate =
          (await vespersEveCandidates(calendar(date), date, loader))
              .values
              .firstWhere((c) => c.celebrationCode == code);
      expect(candidate.officeDescription,
          'Premières vêpres de sainte Agathe, vierge et martyre');
      expect(candidate.isCelebrable, isFalse);
      final raised = (await offices(date,
              override: (d, c) =>
                  d == DateTime(2027, 2, 5) && c == code ? 4 : null))
          .values
          .first;
      expect(raised.officeDescription, candidate.officeDescription);
      expect(raised.isCelebrable, isTrue);
    });

    test('votive dedication uses the same rule, Office of the Dead unchanged',
        () async {
      final date = DateTime(2027, 7, 13);
      final dedication = await votiveVespersDetection(
          calendar(date), date, loader, VotiveOffice.dedication);
      expect(dedication.values.map((c) => c.officeDescription), [
        'Secondes vêpres de la dédicace de l’église',
        'Premières vêpres de la dédicace de l’église'
      ]);
      final departed = await votiveVespersDetection(
          calendar(date), date, loader, VotiveOffice.departed);
      expect(departed.values.single.officeDescription, 'Office des défunts');
    });
  });
}
