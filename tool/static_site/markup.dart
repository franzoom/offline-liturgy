/// Converts the plain-text markup of the liturgical YAML files into HTML.
///
/// The markup is the one rendered by aelf-flutter's YamlTextParser and
/// PsalmParser:
/// - a blank line separates paragraphs, `>` at a line start indents it;
/// - `{n}` at a line start is a verse number (psalms);
/// - `%…%` is italic, `_x_` underlines an accented syllable (psalms),
///   `**…**` is bold, `^xx` is a superscript, `[rubric]…[/rubric]` is red;
/// - `R/`, `V/`, `*` and `+` are red liturgical symbols; a leading `R/`,
///   `V/` or `*` moves to the symbol column on the left.
library;

const _response = '℟';
const _versicle = '℣';

final _paragraphSplit = RegExp(r'\n\s*\n');
final _verseNumber = RegExp(r'^\{([^}]+)\}');
final _leadingSymbol = RegExp('^($_response[0-9]*|$_versicle|\\*)\\s*');
final _inline = RegExp(
  r'(\[rubric\])|(\[/rubric\])|(%)|(\*\*)|_([^_\n]+?)_|\^([a-zA-Z0-9éèêâàîïôûù]+)'
  '|($_response[0-9]*|$_versicle)|(\\*|\\+)|([^%_^*+\\[$_response$_versicle]+|.)',
);

String escapeHtml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _typography(String text) => text
    .replaceAll('R/', _response)
    .replaceAll('V/', _versicle)
    .replaceAll("'", '’')
    .replaceAllMapped(RegExp(r' ([:;!?»])'), (m) => ' ${m[1]}')
    .replaceAll('« ', '« ');

/// Renders [content] as a sequence of `<p>` elements. With [psalm], verse
/// numbers `{n}` are drawn in the left gutter.
String markupToHtml(String? content, {bool psalm = false}) {
  if (content == null || content.trim().isEmpty) return '';
  final state = _InlineState();
  final out = StringBuffer();
  for (final paragraph in content.split(_paragraphSplit)) {
    if (paragraph.trim().isEmpty) continue;
    out.write('<p>');
    for (final rawLine in paragraph.split('\n')) {
      if (rawLine.trim().isEmpty) continue;
      var line = rawLine.trim();
      String? verse;
      final verseMatch = psalm ? _verseNumber.firstMatch(line) : null;
      if (verseMatch != null) {
        verse = verseMatch[1];
        line = line.substring(verseMatch.end);
      }
      var indent = 0;
      while (line.startsWith('>')) {
        indent++;
        line = line.substring(1).trimLeft();
      }
      line = _typography(line);
      String? lead;
      final leadMatch = _leadingSymbol.firstMatch(line);
      if (leadMatch != null) {
        lead = leadMatch[1];
        line = line.substring(leadMatch.end);
      }
      out.write('<span class="ln${indent > 0 ? ' i$indent' : ''}">');
      if (verse != null) {
        out.write('<span class="vn">${escapeHtml(verse)}</span>');
      }
      if (lead != null) out.write('<span class="lead">${_symbol(lead)}</span>');
      out.write(_inlineHtml(line, state));
      out.write('</span>');
    }
    out.write('</p>');
  }
  return out.toString();
}

/// [text] stripped of its markup, for plain-text contexts (`<title>`).
String plainText(String text) => text
    .replaceAll(RegExp(r'\^|%|_|\[/?rubric\]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Renders a short text (an antiphon, a title) without paragraphs.
String inlineMarkup(String? text) {
  if (text == null) return '';
  return _inlineHtml(_typography(text.trim()), _InlineState())
      .replaceAll('\n', '<br>');
}

class _InlineState {
  bool italic = false;
  bool rubric = false;
  bool bold = false;
}

/// Glyphs of the LiturgicalSymbols font (aelf-flutter), with their readable
/// form for screen readers and copy-paste.
const _glyphs = {
  _response: ('\u{E000}', 'R/'),
  _versicle: ('\u{E002}', 'V/'),
  '*': ('\u{E00E}', '*'),
  '+': ('\u{E00D}', '+'),
};

/// The antiphon marker A/ of the LiturgicalSymbols font.
const antiphonGlyph =
    '<span class="sym" role="img" aria-label="Antienne">\u{E001}</span>';

String _symbol(String symbol) {
  final base = symbol.startsWith(_response) ? _response : symbol;
  final (glyph, label) = _glyphs[base] ?? (symbol, symbol);
  final sub = symbol.length > base.length
      ? '<sub>${symbol.substring(base.length)}</sub>'
      : '';
  return '<span class="sym" role="img" aria-label="$label">$glyph$sub</span>';
}

String _inlineHtml(String line, _InlineState state) {
  final out = StringBuffer();
  void text(String t) {
    var html = escapeHtml(t);
    if (state.bold) html = '<b>$html</b>';
    if (state.italic) html = '<i>$html</i>';
    if (state.rubric) html = '<span class="rubric">$html</span>';
    out.write(html);
  }

  for (final m in _inline.allMatches(line)) {
    if (m[1] != null) {
      state.rubric = true;
    } else if (m[2] != null) {
      state.rubric = false;
    } else if (m[3] != null) {
      state.italic = !state.italic;
    } else if (m[4] != null) {
      state.bold = !state.bold;
    } else if (m[5] != null) {
      out.write('<u>');
      text(m[5]!);
      out.write('</u>');
    } else if (m[6] != null) {
      out.write('<sup>');
      text(m[6]!);
      out.write('</sup>');
    } else if (m[7] != null || m[8] != null) {
      out.write(_symbol((m[7] ?? m[8])!));
    } else if (m[9] != null) {
      text(m[9]!);
    }
  }
  return out.toString();
}
