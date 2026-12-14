import 'package:offline_liturgy/classes/location_class.dart';
import 'package:test/test.dart';

void main() {
  test('a location name starts with a capital letter', () {
    final location = Location.fromYaml('metz', '''
language: french
geography: diocese
frenchName: diocèse de Metz
frenchLocative: dans le diocèse de Metz
''');

    expect(location.frenchName, 'Diocèse de Metz');
    expect(location.frenchLocative, 'dans le diocèse de Metz');
  });
}
