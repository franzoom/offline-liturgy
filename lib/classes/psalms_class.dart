/// A numbered passage removed by [Psalm.withoutImprecatoryVerses].
class PsalmOmission {
  /// Insertion point in the filtered [Psalm.content], in UTF-16 code units.
  final int offset;

  /// Verse numbers encountered in the removed passage, including a partial
  /// opening verse when applicable. Numbering gaps are not filled in.
  final List<int> verseNumbers;

  PsalmOmission._(this.offset, Iterable<int> verseNumbers)
      : verseNumbers = List.unmodifiable(verseNumbers);
}

class Psalm {
  // The verse number is optional: an imprecatory block may start mid-verse
  // (e.g. Psalm 58, inside verse 6).
  static final _imprecatoryBlock = RegExp(
    r'\n?(\{[^}]+\})?\[.*?\]',
    dotAll: true,
  );

  static final _verseNumber = RegExp(r'\{(\d+)\}');

  final String? title;
  final String? subtitle;
  final String? biblicalReference;
  final String? shortReference;
  final String? commentary;
  final String content;

  /// Display metadata only; no markers are inserted into [content].
  final List<PsalmOmission> imprecatoryOmissions;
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
    this.imprecatoryOmissions = const [],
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
    final omissions = <PsalmOmission>[];
    var previousEnd = 0;
    var removedLength = 0;
    int? currentVerse;
    final filtered = content.replaceAllMapped(_imprecatoryBlock, (match) {
      final kept = content.substring(previousEnd, match.start);
      for (final tag in _verseNumber.allMatches(kept)) {
        currentVerse = int.parse(tag[1]!);
      }

      final block = match[0]!;
      final tags = _verseNumber.allMatches(block).toList();
      final openingText = block.substring(
        0,
        tags.isEmpty ? block.length - 1 : tags.first.start,
      );
      final startsMidVerse = match[1] == null && openingText.trim() != '[';
      final verses = <int>{
        if (startsMidVerse && currentVerse != null) currentVerse!,
        for (final tag in tags) int.parse(tag[1]!),
      };
      if (verses.isNotEmpty) {
        omissions.add(PsalmOmission._(match.start - removedLength, verses));
      }
      if (tags.isNotEmpty) currentVerse = int.parse(tags.last[1]!);
      previousEnd = match.end;
      removedLength += match.end - match.start;
      return '';
    });

    return Psalm(
      title: title,
      subtitle: subtitle,
      biblicalReference: biblicalReference,
      shortReference: shortReference,
      commentary: commentary,
      content: filtered,
      imprecatoryOmissions: removedLength == 0
          ? imprecatoryOmissions
          : List.unmodifiable(omissions),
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
      imprecatoryOmissions: imprecatoryOmissions,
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
      imprecatoryOmissions: imprecatoryOmissions,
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
      imprecatoryOmissions: imprecatoryOmissions,
      latin: latin,
      greek: greek,
      hebrew: hebrew,
    );
  }
}
