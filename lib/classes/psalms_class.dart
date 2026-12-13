class Psalm {
  // The verse number is optional: an imprecatory block may start mid-verse
  // (e.g. Psalm 58, inside verse 6).
  // The lookahead skips the markers left by a previous filtering.
  static final _imprecatoryBlock =
      RegExp(r'\n?(\{[^}]+\})?\[(?!\d+(?:–\d+)?\]).*?\]', dotAll: true);
  static final _verseNumber = RegExp(r'\{(\d+)\}');

  /// Replaces each imprecatory block of [text] with a line naming the omitted
  /// verses, e.g. "[6–9]". A block without any verse number just disappears.
  static String _omitImprecatoryVerses(String text) =>
      text.replaceAllMapped(_imprecatoryBlock, (match) {
        final block = match[0]!;
        final tags = _verseNumber.allMatches(block).toList();
        // Text between "[" and the first verse number belongs to the verse
        // already started before the block.
        final startsMidVerse = match[1] == null &&
            block
                .substring(block.indexOf('[') + 1,
                    tags.isEmpty ? block.length - 1 : tags.first.start)
                .trim()
                .isNotEmpty;
        final current = startsMidVerse
            ? _verseNumber
                .allMatches(text.substring(0, match.start))
                .lastOrNull
                ?.group(1)
            : null;
        final verses = [
          if (current != null) current,
          for (final tag in tags) tag[1]!,
        ];
        if (verses.isEmpty) return '';
        final label = verses.first == verses.last
            ? verses.first
            : '${verses.first}–${verses.last}';
        final before = match.start == 0 ? '' : '\n';
        final after =
            match.end == text.length || text[match.end] == '\n' ? '' : '\n';
        return '$before[$label]$after';
      });

  final String? title;
  final String? subtitle;
  final String? biblicalReference;
  final String? shortReference;
  final String? commentary;
  final String content;
  // The Latin and Greek variants of this text (currently only set for the
  // evangelic canticles: Magnificat, Benedictus, Nunc dimittis), offered as
  // an alternative display, never merged into [content].
  final Psalm? latin;
  final Psalm? greek;
  // The Hebrew variant (set for PSALM_x psalms), same display role.
  final Psalm? hebrew;

  const Psalm({
    this.title,
    this.subtitle,
    this.biblicalReference,
    this.shortReference,
    this.commentary,
    required this.content,
    this.latin,
    this.greek,
    this.hebrew,
  });

  factory Psalm.fromMap(Map<String, dynamic> data) {
    return Psalm(
      title: data['title']?.toString(),
      subtitle: data['subtitle']?.toString(),
      biblicalReference: data['biblicalReference']?.toString(),
      shortReference: data['shortReference']?.toString(),
      commentary: data['commentary']?.toString(),
      content: data['content']?.toString() ?? '', // default value if null
    );
  }

  Psalm withoutImprecatoryVerses() {
    return Psalm(
      title: title,
      subtitle: subtitle,
      biblicalReference: biblicalReference,
      shortReference: shortReference,
      commentary: commentary,
      content: _omitImprecatoryVerses(content),
      latin: latin?.withoutImprecatoryVerses(),
      greek: greek?.withoutImprecatoryVerses(),
      hebrew: hebrew?.withoutImprecatoryVerses(),
    );
  }

  Psalm withLatin(Psalm? latin) {
    return Psalm(
      title: title,
      subtitle: subtitle,
      biblicalReference: biblicalReference,
      shortReference: shortReference,
      commentary: commentary,
      content: content,
      latin: latin,
      greek: greek,
      hebrew: hebrew,
    );
  }

  Psalm withGreek(Psalm? greek) {
    return Psalm(
      title: title,
      subtitle: subtitle,
      biblicalReference: biblicalReference,
      shortReference: shortReference,
      commentary: commentary,
      content: content,
      latin: latin,
      greek: greek,
      hebrew: hebrew,
    );
  }

  Psalm withHebrew(Psalm? hebrew) {
    return Psalm(
      title: title,
      subtitle: subtitle,
      biblicalReference: biblicalReference,
      shortReference: shortReference,
      commentary: commentary,
      content: content,
      latin: latin,
      greek: greek,
      hebrew: hebrew,
    );
  }
}
