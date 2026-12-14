/// French Mass-reading announcements ("Lecture du livre de..."), as worded
/// by the lectionary (AELF `intro_lue`),
/// keyed by the normalized book abbreviation used at the start of a
/// `biblicalRef` (e.g. "Rm 12, 1-2" -> key "RM" -> "Romains").
///
/// Covers the Old and New Testament books used as a Mass first/second
/// reading (READING/EPISTLE part type). Deliberately excludes:
/// - the four Gospels, announced differently ("Évangile de Jésus Christ
///   selon saint ..."), see `evangelistName` in french_liturgy_labels.dart
/// - the Psalms and OT canticles, announced as "Psaume"/"Cantique de ..."
///   rather than "Lecture de ...", handled by the PSALM part type
const Map<String, String> readingAnnouncements = {
  // Pentateuque
  'GN': 'Lecture du livre de la Genèse',
  'EX': 'Lecture du livre de l’Exode',
  'LV': 'Lecture du livre des Lévites',
  'NB': 'Lecture du livre des Nombres',
  'DT': 'Lecture du livre du Deutéronome',
  // Livres historiques
  'JOS': 'Lecture du livre de Josué',
  'JG': 'Lecture du livre des Juges',
  'RT': 'Lecture du livre de Ruth',
  '1S': 'Lecture du premier livre de Samuel',
  '1SM': 'Lecture du premier livre de Samuel',
  '2S': 'Lecture du deuxième livre de Samuel',
  '2SM': 'Lecture du deuxième livre de Samuel',
  '1R': 'Lecture du premier livre des Rois',
  '2R': 'Lecture du deuxième livre des Rois',
  '1CH': 'Lecture du premier livre des Chroniques',
  '1CHR': 'Lecture du premier livre des Chroniques',
  '2CH': 'Lecture du deuxième livre des Chroniques',
  '2CHR': 'Lecture du deuxième livre des Chroniques',
  'ESD': 'Lecture du livre d’Esdras',
  'NE': 'Lecture du livre de Néhémie',
  'TB': 'Lecture du livre de Tobie',
  'JDT': 'Lecture du livre de Judith',
  'EST': 'Lecture du livre d’Esther',
  '1M': 'Lecture du premier livre des Martyrs d’Israël',
  '2M': 'Lecture du deuxième livre des Martyrs d’Israël',
  // Livres poétiques et sapientiaux
  'JB': 'Lecture du livre de Job',
  'PR': 'Lecture du livre des Proverbes',
  'QO': 'Lecture du livre de Qohèleth',
  'CT': 'Lecture du Cantique des Cantiques',
  'SG': 'Lecture du livre de la Sagesse',
  'SI': 'Lecture du livre de Ben Sira le Sage',
  // Grands prophètes
  'IS': 'Lecture du livre du prophète Isaïe',
  'JR': 'Lecture du livre du prophète Jérémie',
  'LM': 'Lecture du livre des Lamentations',
  'BA': 'Lecture du livre du prophète Baruc',
  'EZ': 'Lecture du livre du prophète Ézékiel',
  'DN': 'Lecture du livre du prophète Daniel',
  // Petits prophètes
  'OS': 'Lecture du livre du prophète Osée',
  'JL': 'Lecture du livre du prophète Joël',
  'AM': 'Lecture du livre du prophète Amos',
  'AB': 'Lecture du livre d’Abdias',
  'JON': 'Lecture du livre du prophète Jonas',
  'MI': 'Lecture du livre du prophète Michée',
  'NA': 'Lecture du livre du prophète Nahoum',
  'HA': 'Lecture du livre du prophète Habacuc',
  'SO': 'Lecture du livre du prophète Sophonie',
  'AG': 'Lecture du livre du prophète Aggée',
  'ZA': 'Lecture du livre du prophète Zacharie',
  'ML': 'Lecture du livre du prophète Malachie',
  // Nouveau Testament
  'AC': 'Lecture du livre des Actes des Apôtres',
  'RM': 'Lecture de la lettre de saint Paul apôtre aux Romains',
  '1CO': 'Lecture de la première lettre de saint Paul apôtre aux Corinthiens',
  '2CO': 'Lecture de la deuxième lettre de saint Paul apôtre aux Corinthiens',
  'GA': 'Lecture de la lettre de saint Paul apôtre aux Galates',
  'EP': 'Lecture de la lettre de saint Paul apôtre aux Éphésiens',
  'PH': 'Lecture de la lettre de saint Paul apôtre aux Philippiens',
  'COL': 'Lecture de la lettre de saint Paul apôtre aux Colossiens',
  '1TH':
      'Lecture de la première lettre de saint Paul apôtre aux Thessaloniciens',
  '2TH':
      'Lecture de la deuxième lettre de saint Paul apôtre aux Thessaloniciens',
  '1TM': 'Lecture de la première lettre de saint Paul apôtre à Timothée',
  '2TM': 'Lecture de la deuxième lettre de saint Paul apôtre à Timothée',
  'TT': 'Lecture de la lettre de saint Paul apôtre à Tite',
  'PHM': 'Lecture de la lettre de saint Paul apôtre à Philémon',
  'HE': 'Lecture de la lettre aux Hébreux',
  'JC': 'Lecture de la lettre de saint Jacques',
  '1P': 'Lecture de la première lettre de saint Pierre apôtre',
  '2P': 'Lecture de la deuxième lettre de saint Pierre apôtre',
  '1JN': 'Lecture de la première lettre de saint Jean',
  '2JN': 'Lecture de la deuxième lettre de saint Jean',
  '3JN': 'Lecture de la troisième lettre de saint Jean',
  'JUDE': 'Lecture de la lettre de saint Jude apôtre',
  'JD': 'Lecture de la lettre de saint Jude apôtre',
  'AP': 'Lecture de l’Apocalypse de saint Jean',
};

/// Matches an optional "cf." marker, optional stray leading punctuation
/// (e.g. a stray opening quote), an optional book-number prefix (1-4) and
/// the book's letters, e.g. "Cf. 1 Co 12, 3-7" -> groups ("1", "Co").
final RegExp _bookAbbreviationRegExp = RegExp(
  r'^(?:cf\.?\s*)?[^A-Za-zÀ-ÿ0-9]*(\d)?\s*([A-Za-zÀ-ÿ]+)',
  caseSensitive: false,
);

/// Extracts the standard Mass-reading announcement from a `biblicalRef`
/// such as "Gn 2, 18-24" or "1 Co 15, 1-11". Returns null if the reference
/// doesn't start with a recognized non-Gospel book abbreviation.
String? readingAnnouncement(String? biblicalRef) {
  if (biblicalRef == null) return null;
  final match = _bookAbbreviationRegExp.firstMatch(biblicalRef.trim());
  if (match == null) return null;
  final key = '${match.group(1) ?? ''}${match.group(2)!.toUpperCase()}';
  return readingAnnouncements[key];
}
