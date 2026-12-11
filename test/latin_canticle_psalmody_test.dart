import 'package:offline_liturgy/assets/libraries/psalms_library.dart';
import 'package:offline_liturgy/offline_liturgy.dart';
import 'package:test/test.dart';

void main() {
  test('the Latin Gospel canticles mark and break each Roman half-verse',
      () async {
    final loader = FileSystemDataLoader();
    // Roman Office division; see the Ordinary in the Latin Supplementum
    // Liturgiae Horarum (Custody of the Holy Land), pp. 9 and 14.
    for (final (code, first, last) in [
      ('NT_1', 46, 55),
      ('NT_2', 68, 79),
      ('NT_3', 29, 32),
    ]) {
      final canticle = (await latinCanticlesLibrary.get(code, loader))!;
      final verses = canticle.content.trim().split('\n\n');
      expect(verses, hasLength(last - first + 1), reason: code);
      for (final (index, verse) in verses.indexed) {
        expect(
          verse,
          matches(
              RegExp('^\\{${first + index}\\}[^\\n*]+\\u00a0\\*\\n[^\\n*]+\$')),
          reason: code,
        );
      }
    }

    final magnificat = (await latinCanticlesLibrary.get('NT_1', loader))!;
    expect(magnificat.content, startsWith('{46}Magníficat *\nánima méa'));
    expect(magnificat.content, contains('spíritus méus *\nin Déo'));

    final nuncDimittis = (await latinCanticlesLibrary.get('NT_3', loader))!;
    expect(nuncDimittis.content, contains('óculi méi *\nsalutáre túum'));
    expect(nuncDimittis.content, contains('quod parásti *\nánte fáciem'));
  });
}
