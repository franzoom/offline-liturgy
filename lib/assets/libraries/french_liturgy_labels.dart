/// Celebration Types
const Map<String, String> celebrationTypeLabels = {
  'firstVespers': 'Premières Vêpres',
  'secondVespers': 'Secondes Vêpres',
};

/// Liturgical Times
///
/// Keyed by the exact values `DayContent.liturgicalTime` / `CelebrationContext.
/// liturgicalTime` actually take (see `main_calendar_fill.dart`) — in
/// particular `paschaltime` for ordinary Easter-season ferial days, not
/// `easter` (which never occurs as a liturgicalTime value; it's only used as
/// a ferial-code/file-naming prefix, e.g. `easter_3_4.yaml`).
const liturgicalTimeLabels = {
  'advent': 'Temps de l’Avent',
  'ot': 'Temps Ordinaire',
  'paschaltime': 'Temps Pascal',
  'lent': 'Carême',
  'christmas': 'Temps de Noël',
  'holyweek': 'Semaine Sainte',
  'paschaloctave': 'Octave pascale',
  'christmasoctave': 'Octave de Noël',
};

const liturgicalTimeLabelsDative = {
  'advent': 'du Temps de l’Avent',
  'ot': 'du Temps Ordinaire',
  'paschaltime': 'du Temps Pascal',
  'lent': 'du Carême',
  'christmas': 'du Temps de Noël',
  'holyweek': 'de la Semaine Sainte',
  'paschaloctave': 'de l’Octave pascale',
  'christmasoctave': 'de l’Octave de Noël',
};

/// Jours de la semaine
const Map<String, String> dayOfWeekLabels = {
  'sunday': 'Dimanche',
  'monday': 'Lundi',
  'tuesday': 'Mardi',
  'wednesday': 'Mercredi',
  'thursday': 'Jeudi',
  'friday': 'Vendredi',
  'saturday': 'Samedi',
};

/// celebration names in french
const Map<String, String> liturgyLabels = {
  'christmas': 'Noël',
  'easter': 'Pâques',
  'assumption': 'Assomption',
  'introduction': 'Introduction',
  'simeon_canticle': 'Cantique de Syméon',
  'oration': 'Oraison',
  'marial_hymns': 'Hymnes mariales',
  'hymns': 'Hymne',
  'te-deum': 'Te Deum',
  'blessing': 'Bénédiction',
  'reading': 'Lecture',
  'biblical_reading': "Lecture biblique",
  'patristic_reading': 'Lecture patristique',
  'capitule': 'Capitule',
  'word_of_god': 'Parole de Dieu',
  'responsory': 'Répons',
  'our_father': 'Notre Père',
  'intercession': 'Intercession',
  'invitatory': 'Invitatoire',
  'psalmody': 'Psalmodie',
  'select-common': 'Sélectionner un commun',
  'select-office': 'Sélectionner un office',
  'select-mass': 'Sélectionner la messe',
  'select-reading-source': 'Lectures',
  'sequence': 'Séquence',
  'reading-source-day-no-common': 'Lectures du jour et propre du saint',
  'reading-source-day': 'Lectures du jour, propre et commun du saint',
  'reading-source-proper': 'Lectures propres de la mémoire',
  'reading-source-all': 'Toutes les lectures de la mémoire',
  'no-office': "Pas d’office disponible",
  'no-invitatory': "Pas d’invitatoire disponible",
  'no-data': 'Pas de donnée disponible',
  'no-hymn': 'Pas d’hymne disponible',
  'no-psalm': 'Pas de psaume disponible',
  'no-responsory': 'Pas de répons disponible',
  'no-canticle': 'Pas de cantique disponible',
  'no-oration': 'Pas d’oraison disponible',
  'no-intercession': 'Pas d’intercession disponible',
  'no-biblical-reading': 'Aucune lecture biblique',
  'no-patristic-reading': 'Aucune lecture patristique',
  'no-te-deum': 'Te Deum non disponible',
  'no-marial-hymn': 'Aucune hymne mariale disponible',
  'select-compline': 'Choisir les Complies :',
  'error-office': 'Erreur de chargement de l’office',
  'error': 'Erreur',
  'retry': 'recommencer',
  'or': '[rubric]ou bien :[/rubric]',
  "officeIntroduction":
      "V/ Dieu, viens à mon aide.\nR/ Seigneur, à notre secours.\n\nGloire au Père, et au Fils, et au Saint-Esprit,\nau Dieu qui est, qui était et qui vient,\npour les siècles des siècles.\nAmen. Alléluia.",
  "officeIntroductionLent":
      "V/ Dieu, viens à mon aide.\nR/ Seigneur, à notre secours.\n\nGloire au Père, et au Fils, et au Saint-Esprit,\nau Dieu qui est, qui était et qui vient,\npour les siècles des siècles.\nAmen.",
  "invitatoryIntroduction":
      "R/ Seigneur, ouvre mes lèvres.\nV/ Et ma bouche publiera ta louange.",
  "officeBenediction":
      "[rubric]Si l’office est présidé par un prêtre ou un diacre :[/rubric]\nV/ Le Seigneur soit avec vous.\nR/ Et avec votre esprit.\n\nQue Dieu tout-puissant vous bénisse,\nle Père, et le Fils, et le Saint-Esprit. Amen.\n\nV/ Bénissons le Seigneur.\nR/ Nous rendons grâce à Dieu.\n\n[rubric]Si l’office n’est pas présidé par un prêtre ou un diacre, et dans la récitation privée :[/rubric]\nQue le Seigneur nous bénisse,\nqu’il nous garde de tout mal\net nous conduise à la vie éternelle.\nAmen.\n\n[rubric]ou bien :[/rubric]\nQue le Dieu de l’espérance vous remplisse\nde toute joie et de toute paix\ndans la foi. Amen",
  "shortBlessing": "V/ Bénissons le Seigneur.\nR/ Nous rendons grâce à Dieu.",
  "readingAcclamation": "V/ Parole du Seigneur.\nR/ Nous rendons grâce à Dieu.",
  "gospelAcclamation":
      "V/ Acclamons la Parole de Dieu.\nR/ Louange à toi, Seigneur Jésus.",
  "complineIntroduction":
      "[rubric]On peut commencer par une révision de la journée, ou par un acte pénitentiel dans la célébration commune.[/rubric]",
  "complineConclusion":
      "Que le Seigneur nous bénisse et nous garde,\nle Père, le Fils, et le Saint-Esprit.\nAmen.",
};

/// Evangelists, keyed by the book abbreviation used at the start of a
/// Gospel's biblicalRef (e.g. "Mt 5, 1-12" -> "Matthieu").
const Map<String, String> evangelistNames = {
  'Mt': 'Matthieu',
  'Mc': 'Marc',
  'Lc': 'Luc',
  'Jn': 'Jean',
};

final RegExp evangelistAbbrevRegExp = RegExp(r'^(Mt|Mc|Lc|Jn)\b');

/// Extracts the evangelist's full name from a Gospel biblicalRef (e.g. "Mt
/// 5, 1-12" -> "Matthieu"), for the "Évangile de Jésus-Christ selon saint
/// ..." announcement read before the Gospel text.
String? evangelistName(String? biblicalRef) {
  if (biblicalRef == null) return null;
  final match = evangelistAbbrevRegExp.firstMatch(biblicalRef);
  return match != null ? evangelistNames[match.group(1)] : null;
}

/// Returns the celebration type label based on precedence
String getCelebrationTypeLabel(int precedence) {
  switch (precedence) {
    case 3:
    case 4:
      return '(Solennité)';
    case 5:
    case 7:
    case 8:
      return '(Fête)';
    case 10:
    case 11:
      return '(Mémoire obligatoire)';
    case 12:
      return '(Mémoire facultative)';
  }
  return '';
}

/// Reading Name
const Map<String, String> readingsTypeLabels = {
  'READING_1': 'Première lecture',
  'READING_2': 'Deuxième lecture',
  'READING_3': 'Troisième lecture',
  'READING_4': 'Quatrième lecture',
  'READING_5': 'Cinquième lecture',
  'READING_6': 'Sixième lecture',
  'READING_7': 'Septième lecture',
  'EPISTLE': "Épitre",
  'PSALM': 'Psaume',
  'CANTICLE': 'Cantique',
  'ALLELUIA': 'Acclamation de l’Évangile',
  'GOSPEL': 'Évangile'
};

/// mass names
const Map<String, String> massTypeLabels = {
  'EVENING_MASS': 'Messe de la veille au soir',
  'NIGHT_MASS': 'Messe de la nuit',
  'DAWN_MASS': 'Messe de l’aurore',
  'DAY_MASS': 'Messe du jour',
  'VIGIL_MASS': 'Messe de vigile',
  'EASTER_VIGIL': 'Vigile de Pâques',
  'FIRST_MASS': 'Première messe',
  'SECOND_MASS': 'Deuxième messe',
  'THIRD_MASS': 'Troisième messe',
  'CHRISM_MASS': 'Messe chrismale',
  'CAENA_DOMINI': 'Messe en mémoire de la Cène du Seigneur',
  'CELEBRATION_OF_THE_PASSION': 'Célébration de la Passion',
  'PROCESSION_WITH_PALMS': 'Procession des Rameaux',
  'MASS_OF_THE_PASSION': 'Messe de la Passion'
};

/// Conclusions of the orations of the Divine Office, keyed by the code written
/// in the data as a `{conclusion:<code>}` marker (see
/// lib/tools/oration_conclusion.dart), then by `long` (Lauds and Vespers) or
/// `short` (Office of Readings and the little hours, Compline included).
/// - `christ`: the usual conclusion;
/// - `son-mentioned`: the prayer is addressed to the Father but mentions the
///   Son at its end;
/// - `son`: the prayer is addressed to the Son.
const Map<String, Map<String, String>> orationConclusions = {
  'christ': {
    'long':
        'Par Jésus Christ, ton Fils, notre Seigneur, qui vit et règne avec toi dans l’unité du Saint-Esprit, Dieu, pour les siècles des siècles.',
    'short': 'Par Jésus, le Christ, notre Seigneur.',
  },
  'son-mentioned': {
    'long':
        'Lui qui vit et règne avec toi dans l’unité du Saint-Esprit, Dieu, pour les siècles des siècles.',
    'short': 'Lui qui vit et règne pour les siècles des siècles.',
  },
  'son': {
    'long':
        'Toi qui vis et règnes avec le Père dans l’unité du Saint-Esprit, Dieu, pour les siècles des siècles.',
    'short': 'Toi qui vis et règnes pour les siècles des siècles.',
  },
};
