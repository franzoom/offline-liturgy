import 'package:offline_liturgy/assets/libraries/biblical_book_labels.dart';
import 'package:test/test.dart';

void main() {
  test('announcements follow the Mass lectionary', () {
    const cases = {
      'Is 41, 13-20': 'Lecture du livre du prophète Isaïe',
      '1 M 1, 10-15': 'Lecture du premier livre des Martyrs d’Israël',
      'cf. 2 Chr 36, 14-16': 'Lecture du deuxième livre des Chroniques',
      'Rm 12, 1-2': 'Lecture de la lettre de saint Paul apôtre aux Romains',
      'Gn 1, 1-2, 2': 'Lecture du livre de la Genèse',
    };
    cases.forEach((ref, expected) {
      expect(readingAnnouncement(ref), expected, reason: ref);
    });
  });

  test('no announcement for a Gospel or a missing reference', () {
    expect(readingAnnouncement('Mt 11, 11-15'), isNull);
    expect(readingAnnouncement(null), isNull);
  });
}
