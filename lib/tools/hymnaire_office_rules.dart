/// Selects occurrences by the rubrics in the scanned Hymnaire (fols. 17–101
/// and 157–214), not by incipit or by the French hymn supplied by the app.
/// These are occurrences, not score IDs: an explicit melodic renvoi does not
/// grant a score with a different text, even when its contour is the same.
abstract final class HymnaireOfficeRules {
  static List<String> select({
    required DateTime date,
    required String office,
    required String liturgicalTime,
    String? celebrationCode,
    String? ferialCode,
    int? precedence,
    int? psalterWeek,
    List<String> celebrationCodes = const [],
    String? celebrationType,
    bool isEveCompline = false,
    bool? readingsAtNight,
  }) {
    final resolved = _code(celebrationCode);
    final ferial = _code(ferialCode);
    final hour = _hour(office, celebrationType);
    if (hour.isEmpty) return const [];
    final selected = _choose(
      date,
      hour,
      liturgicalTime,
      resolved,
      ferial,
      precedence,
      psalterWeek,
      celebrationType,
      readingsAtNight,
    );
    return List.unmodifiable(selected.map((id) => 'hs-$id'));
  }

  /// Contextual melodic *model*, never the score of the selected text.
  /// The app can name or link to this model separately. Returns null when
  /// there is no verified contextual override; use the occurrence's own
  /// renvoi metadata in that case instead.
  static String? melodyModelFor({
    required String occurrenceId,
    required DateTime date,
    required String liturgicalTime,
    String? celebrationCode,
    String? celebrationType,
    int? precedence,
  }) {
    if (occurrenceId.contains(':')) {
      final sourceId = occurrenceId.split(':').first;
      return const {
        'hs-p004-01': 'hs-p004-01', // Before 17 December: Rector potens.
        'hs-p008-02': 'hs-p004-01', // From 17 December: same model.
        'hs-p013-01': 'hs-p006-01', // Christmas to Epiphany: Veni redemptor.
        'hs-p023-01': 'hs-p023-01', // After Epiphany: Dicamus laudes.
        'hs-p065-01': 'hs-p064-01', // Pentecost: Iam Christus.
      }[sourceId];
    }
    if (liturgicalTime != 'ot') return null;
    final grade =
        _grade(date.weekday == DateTime.sunday, precedence, celebrationType);
    if (occurrenceId == 'hs-p144-01') {
      final model = _compline[grade];
      return model == null ? null : 'hs-$model';
    }
    if (const {
      'hs-p093-01',
      'hs-p093-02',
      'hs-p119-01',
      'hs-p120-01',
      'hs-p120-02'
    }.contains(occurrenceId)) {
      final model = _tierce[grade];
      return model == null ? null : 'hs-$model';
    }
    return null;
  }

  static String _code(String? code) => (code ?? '').split('/').last;

  static String _hour(String value, String? type) => switch (value) {
        'laudes' || 'morning' => 'm',
        'readings' || 'lectures' => 'r',
        'vespers1' || 'vespersI' => 'v1',
        'vespers2' || 'vespersII' => 'v2',
        'vespers' || 'vepres' => type == 'vespers1'
            ? 'v1'
            : type == 'vespers2'
                ? 'v2'
                : 'v',
        'compline' || 'complies' => 'c',
        'tierce' || 'terce' => 't',
        'sexte' || 'sext' => 's',
        'none' || 'nones' => 'n',
        _ => '',
      };

  static List<String> _choose(
    DateTime date,
    String hour,
    String season,
    String code,
    String ferial,
    int? rank,
    int? week,
    String? type,
    bool? readingsAtNight,
  ) {
    final vespers = hour.startsWith('v');
    final sunday = date.weekday == DateTime.sunday;
    final smallHour = hour == 't' || hour == 's' || hour == 'n';
    final majorHour = vespers || hour == 'm' || hour == 'r';
    final office = vespers ? 'v' : hour;
    final temporal = ferial.isNotEmpty ? ferial : code;
    final isFerial = code.isEmpty
        ? temporal.isNotEmpty && (rank == 6 || (rank ?? 0) >= 9)
        : code == temporal &&
            (code.startsWith('ot_') ||
                code.startsWith('advent') ||
                (code.startsWith('christmas') &&
                    !const {'christmas_26', 'christmas_27', 'christmas_28'}
                        .contains(code)) ||
                code.startsWith('lent_') ||
                code.startsWith('easter_'));

    // Explicit propers override the current weekday or Sunday.
    final proper = _proper[code];
    if (proper != null && majorHour) return proper[office] ?? const [];
    if (majorHour && code.startsWith('baptism_of_the_lord_')) {
      return switch (hour) {
        'v1' => const ['p023-02'],
        'v2' || 'r' => const ['p025-01'],
        'm' => const ['p026-01'],
        _ => const [],
      };
    }
    if (majorHour && code == 'nativity') {
      return _three(office, 'p009-01', 'p011-01', 'p012-02');
    }
    if (majorHour && code == 'ascension') {
      return _three(office, 'p055-01', 'p058-01', 'p059-01');
    }
    if (code == 'pentecost') {
      return switch (office) {
        'v' => const ['p061-01'],
        'r' => const ['p061-03'],
        'm' => const ['p063-01'],
        'c' => const ['p061-02'],
        't' => const ['p064-01'],
        // Fol. 81: same texts as before Ascension but a different model.
        's' => const ['p065-01:hs-p053-02'],
        'n' => const ['p065-01:hs-p054-01'],
        _ => const [],
      };
    }

    // Do not mistake a proper/Common celebration for the ferial hymn.
    if (majorHour && !isFerial && code != 'epiphany') return const [];

    switch (season) {
      case 'advent':
        final late = date.month == DateTime.december && date.day >= 17;
        if (majorHour) {
          return late
              ? _three(office, 'p004-02', 'p006-01', 'p008-01')
              : _three(office, 'p001-01', 'p002-01', 'p003-01');
        }
        // Fol. 20 prints Rector potens; the borrowed texts at the other
        // small hours have no verified underlay on this tune.
        if (!smallHour) return const [];
        if (late) return [_borrowedMiddle('p008-02', office, second: true)];
        if (office == 's') return const ['p004-01'];
        return [_borrowedMiddle('p004-01', office)];
      case 'nativity':
      case 'christmasoctave':
      case 'christmas':
        final afterEpiphany = code == 'epiphany' ||
            RegExp(r'^christmas_2_[0-6]$').hasMatch(temporal);
        if (afterEpiphany) {
          if (office == 's') return const ['p023-01'];
          if (smallHour) {
            return [_borrowedMiddle('p023-01', office, second: true)];
          }
          return _three(office, 'p020-01', 'p021-01', 'p022-01');
        }
        if (smallHour) return [_borrowedMiddle('p013-01', office)];
        return _three(office, 'p009-01', 'p012-01', 'p012-02');
      case 'lent':
        if (office == 't') return const ['p033-01'];
        if (office == 's') return const ['p034-01'];
        if (office == 'n') return const ['p034-02'];
        if (office == 'c') {
          final match = RegExp(r'^lent_([0-5])_[0-6]$').firstMatch(temporal);
          if (match == null) return const [];
          final lentWeek = int.parse(match.group(1)!);
          // Fol. 44 groups the days following Ash Wednesday with
          // weeks 2 and 4 (Christe); Ash Wednesday itself is not specified.
          if (temporal == 'lent_0_3') return const [];
          return lentWeek == 0 || lentWeek == 2 || lentWeek == 4
              ? const ['p028-03']
              : const ['p028-02'];
        }
        final regularLent = sunday
            ? _three(office, 'p027-01', 'p030-01', 'p031-01')
            : _three(office, 'p028-01', 'p030-02', 'p032-01');
        if (RegExp(r'^lent_5_[1-6]$').hasMatch(temporal)) {
          // Fol. 51 expressly permits the Holy Week hymns from Monday 5.
          return [
            ...regularLent,
            ..._three(office, 'p035-01', 'p036-01', 'p037-01')
          ];
        }
        return regularLent;
      case 'holyweek':
        if (temporal == 'lent_6_6') {
          return switch (office) {
            'v' => const ['p044-01'],
            'r' => const ['p042-01'],
            'm' => const ['p043-01'],
            // Fol. 59: comme le Vendredi saint.
            't' => const ['p040-01'],
            's' => const ['p040-02'],
            'n' => const ['p041-01'],
            _ => const [],
          };
        }
        if (temporal == 'lent_6_5') {
          return switch (office) {
            't' => const ['p040-01'],
            's' => const ['p040-02'],
            'n' => const ['p041-01'],
            'r' => const ['p036-01'],
            'm' => const ['p037-01'],
            'v' => const ['p035-01'], // only if the engine offers this office
            _ => const [],
          };
        }
        if (smallHour) {
          // Fol. 54 says just "à une heure médiane" on Palm Sunday,
          // without naming it. Offer the proper as an explicit alternate.
          final regular =
              {'t': 'p033-01', 's': 'p034-01', 'n': 'p034-02'}[office]!;
          return [regular, if (temporal == 'lent_6_0') 'p038-01'];
        }
        if (temporal == 'lent_6_4' && (office == 'v' || office == 'c')) {
          return const [];
        }
        if (office == 'c') return const ['p028-02'];
        return _three(office, 'p035-01', 'p036-01', 'p037-01');
      case 'paschaloctave':
      case 'paschaltime':
        // Fol. 76 sends the little hours and compline back to the same
        // hymns before Ascension. Transferred Ascension has distinct codes.
        if (office == 'c') return const ['p047-01'];
        if (office == 't') return const ['p053-01'];
        if (office == 's') return const ['p053-02'];
        if (office == 'n') return const ['p054-01'];
        final afterAscension = !temporal.endsWith('_before_ascension') &&
            (code == 'ascension' ||
                RegExp(r'^easter_(?:6_[5-6]|7_[0-6])$').hasMatch(temporal));
        if (afterAscension) {
          return _three(office, 'p056-01', 'p058-01', 'p059-01');
        }
        final normal = _three(office, 'p045-01', 'p048-01', 'p051-01');
        if (season == 'paschaltime' && !sunday) {
          return [
            ...normal,
            ..._three(office, 'p046-01', 'p050-01', 'p052-01')
          ];
        }
        return normal;
      case 'ot':
        if (office == 'c') {
          // Verified against fols. 212–214: five genuinely different
          // Te lucis models, and Christe as an explicitly alternate text.
          if (code == 'commemoration_of_all_the_faithful_departed') {
            return const [];
          }
          final grade = _grade(sunday, rank, type);
          final score = _compline[grade];
          return score == null ? const [] : [score, 'p144-01'];
        }
        if (smallHour) {
          // Fol. 161: the first set is for all days. The texts labelled
          // “2e semaine” are additional options, not a calendar-parity rule.
          if (office == 's') return const ['p093-01', 'p120-01'];
          if (office == 'n') return const ['p093-02', 'p120-02'];
          final score = _tierce[_grade(sunday, rank, type)];
          return score == null ? const [] : [score, 'p119-01'];
        }
        if (week == null || week < 1 || week > 4) return const [];
        final odd = week.isOdd;
        final row = (odd ? _ordinaryOdd : _ordinaryEven)[date.weekday % 7];
        var selected = row[hour] ?? const <String>[];
        if (sunday && hour == 'v') selected = const [];
        if (office == 'r' && readingsAtNight != null && selected.length > 1) {
          selected = readingsAtNight ? [selected.first] : selected.sublist(1);
        }
        if (!sunday && temporal.startsWith('ot_34_')) {
          return [
            ..._three(office, 'p084-01', 'p081-01', 'p083-01'),
            ...selected
          ];
        }
        return selected;
      default:
        return const [];
    }
  }

  static String _borrowedMiddle(String source, String hour,
      {bool second = false}) {
    final text = switch ((second, hour)) {
      (false, 't') => 'p091-01',
      (false, 's') => 'p093-01',
      (false, 'n') => 'p093-02',
      (true, 't') => 'p119-01',
      (true, 's') => 'p120-01',
      (true, 'n') => 'p120-02',
      _ => throw ArgumentError.value(hour),
    };
    return '$source:hs-$text';
  }

  static String? _grade(bool sunday, int? rank, String? type) {
    if (type?.startsWith('holy_') ?? false) return null;
    if (type == 'solemnity' ||
        type == 'solemnityeve' ||
        (rank != null && rank <= 4 && rank >= 1)) {
      return 'solemnity';
    }
    if (rank == 5 || rank == 7 || rank == 8) return 'feast';
    if (sunday && (rank == null || rank == 6)) return 'sunday';
    if (rank == 10 || rank == 11 || rank == 12) return 'memorial';
    if (rank == 9 || rank == 13) return 'ferial';
    return null;
  }

  static List<String> _three(String hour, String v, String r, String m) =>
      switch (hour) { 'v' => [v], 'r' => [r], 'm' => [m], _ => const [] };

  static const _compline = {
    'sunday': 'p142-01',
    'solemnity': 'p142-02',
    'feast': 'p142-03',
    'memorial': 'p143-01',
    'ferial': 'p143-02',
  };
  static const _tierce = {
    'sunday': 'p091-01',
    'solemnity': 'p091-02',
    'feast': 'p092-01',
    'memorial': 'p092-02',
    'ferial': 'p092-03',
  };
  static const _proper = {
    'holy_family_sunday': {
      'v': ['p014-01'],
      'r': ['p015-01'],
      'm': ['p016-01']
    },
    'holy_family_week': {
      'v': ['p014-01'],
      'r': ['p015-01'],
      'm': ['p016-01']
    },
    'mary_mother_of_god': {
      'v': ['p017-01'],
      'r': ['p019-01'],
      'm': ['p019-02']
    },
    'holy_trinity': {
      'v': ['p066-01'],
      'r': ['p067-01'],
      'm': ['p068-01']
    },
    'corpus_domini': {
      'v': ['p070-01'],
      'r': ['p072-01'],
      'm': ['p073-01']
    },
    'sacred_heart': {
      'v': ['p074-01'],
      'r': ['p075-01'],
      'm': ['p076-01']
    },
    'christ_king': {
      'v': ['p078-01'],
      'r': ['p079-01'],
      'm': ['p080-01']
    },
  };

  // Sunday through Saturday, indexed by the date of the resolved office.
  static const _ordinaryOdd = [
    {
      'v1': ['p087-01', 'p088-01'],
      'r': ['p088-02', 'p089-01'],
      'm': ['p090-01'],
      'v2': ['p094-01']
    },
    {
      'r': ['p095-01', 'p095-02'],
      'm': ['p096-01'],
      'v': ['p098-01'],
      'v2': ['p098-01']
    },
    {
      'r': ['p099-01', 'p099-02'],
      'm': ['p100-01'],
      'v': ['p101-02'],
      'v2': ['p101-02']
    },
    {
      'r': ['p102-01', 'p102-02'],
      'm': ['p103-01'],
      'v': ['p104-02'],
      'v2': ['p104-02']
    },
    {
      'r': ['p105-01', 'p105-02'],
      'm': ['p106-01'],
      'v': ['p107-02'],
      'v2': ['p107-02']
    },
    {
      'r': ['p108-01', 'p109-01'],
      'm': ['p109-02'],
      'v': ['p110-02'],
      'v2': ['p110-02']
    },
    {
      'r': ['p111-01', 'p112-01'],
      'm': ['p113-01']
    },
  ];
  static const _ordinaryEven = [
    {
      'v1': ['p114-01'],
      'r': ['p115-01', 'p116-02', 'p116-01'],
      'm': ['p118-01'],
      'v2': ['p121-01']
    },
    {
      'r': ['p122-01', 'p122-02'],
      'm': ['p123-01'],
      'v': ['p124-02'],
      'v2': ['p124-02']
    },
    {
      'r': ['p125-01', 'p126-01'],
      'm': ['p127-01'],
      'v': ['p128-02'],
      'v2': ['p128-02']
    },
    {
      'r': ['p129-01', 'p130-01'],
      'm': ['p130-02'],
      'v': ['p131-02'],
      'v2': ['p131-02']
    },
    {
      'r': ['p132-01', 'p133-01'],
      'm': ['p134-01'],
      'v': ['p135-02'],
      'v2': ['p135-02']
    },
    {
      'r': ['p136-01', 'p137-01'],
      'm': ['p137-02'],
      'v': ['p138-02'],
      'v2': ['p138-02']
    },
    {
      'r': ['p139-01', 'p139-02'],
      'm': ['p140-01']
    },
  ];
}
