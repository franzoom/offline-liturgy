# Audit NULTC — 2026-12-24

Audit en lecture seule du package `offline_liturgy` au regard des **Normes universelles de l'année
liturgique et du calendrier** (NULTC, Missel romain 2002, 61 numéros). Aucun code n'a été modifié :
le plan de la section 6 attend validation.

- **Source** : `~/Nextcloud/Documents/Bibliothèque Liturgie/documentation liturgie/Normes universelles liturgique Missel 2002.pdf`
  (traduction non officielle, ceremoniaire.net). Complétée par la PGLH 236-240
  (`../liturgie-plus/www/pglh/pglh_chapitre-4.html`).
- **Méthode** : relecture du code, puis génération des calendriers 2000-2100 pour les 74 lieux de
  `assets/locations/`, et détection des offices (jour, vêpres, complies, laudes) sur des dates pièges.
  Les scripts sont reproduits en annexe.
- **Branche au moment de l'audit** : `oration-conclusion` (dernier commit `a829289e`).

Statut : `[ ]` non traité · `[x]` résolu · `[~]` en cours / partiel

**Bilan** : les dates et les reports sont très solides. Les écarts sont dans la façon dont les rangs
deviennent des choix d'office (ce qui est proposé, et comme quoi).

---

## 1. Ce qui est faux

### F1. Mémoires en temps privilégié composées comme des mémoires ordinaires (n. 14, 59 §12 → PGLH 238-239)

- [ ] **Où** : du 17 au 24 décembre, du 29 au 31 décembre, féries de Carême.
  `Calendar.downgradeMemorialsDuringPrivilegedTimes()` (`lib/classes/calendar_class.dart:252`)
  abaisse bien le rang à 12, mais `lib/offices/compose_office.dart:42`
  (`if (context.isMemorial) { overlayCommon(base, commonLayer); }` puis `overlay(base, properLayer)`)
  pose ensuite le commun et le propre sur la férie, comme pour une mémoire normale.
- **Exemple, laudes du 17 mars 2026, saint Patrick** :
  - lecture brève He 13, 7-9a au lieu de Jl 2, 12-13 ;
  - antienne de Zacharie « Allez, enseignez… » ;
  - intercessions du commun des pasteurs, oraison du saint ;
  - hymne du commun proposée en premier.
- Les **IIes Vêpres** du saint sont aussi proposées : Patrick (17/03/2026), Pierre Canisius
  (21/12/2026), Thomas Becket (29/12/2026).
- **Ce que dit la PGLH 239** : tout l'office reste celui de la férie.
  - Office des lectures : après la lecture patristique du temps et son répons, on ajoute la lecture
    hagiographique (avec son répons), puis on conclut par l'oraison du saint.
  - Laudes **ou** vêpres : après l'oraison conclusive, on peut ajouter l'antienne (propre ou du
    commun) et l'oraison du saint.
  - Milieu du jour et complies : de la férie (PGLH 236, déjà le cas).
- **Fréquence** : chaque année (Patrick, Pierre Canisius, Jean de Kenty, Thomas Becket, Sylvestre…).
- Messe : déjà conforme (PGMR 355 a), rien à changer.

### F2. Deux solennités de même rang le même jour : aucune n'est reportée (n. 60)

- [ ] `Calendar.transferImpededSolemnities()` (`lib/classes/calendar_class.dart:228`,
  `if (_bestPrecedence(day, excluded: key) >= precedence) continue;`) ne reporte une solennité que si
  elle est **strictement** surclassée. À égalité, les deux restent célébrables.
- **Fête-Dieu (rang 3) et Nativité de saint Jean-Baptiste (rang 3), le 24 juin** :
  - **2038** (jeudi) là où la Fête-Dieu est le jeudi : `switzerland`, `monaco`, `basel`,
    `lausanne_geneva_fribourg`, `sion_saint_maurice` ;
  - **2057 et 2068** (dimanche) partout ailleurs : France, Belgique, Canada, Luxembourg, `europe`,
    Afrique du Nord…
  - `saintJohnTheBaptist(DateTime sacredHeartDay)` (`lib/calendar_management/common_calendar_definitions.dart:102`)
    ne regarde que le Sacré-Cœur, pas la Fête-Dieu.
- **Rang 4 contre rang 4** : à Verdun (`assets/locations/verdun.yaml:52`), Notre-Dame de Verdun
  (26 octobre, rang 4) tombe sur la Dédicace des églises dont la date est inconnue
  (`france/dedication_of_consecrated_churches`, dernier dimanche d'octobre, rang 4) chaque fois que
  le 26 octobre est un dimanche : 2003, 2008, 2014, 2025, 2031, 2036…

---

## 2. Les dérives (le défaut est bon, mais la norme n'est pas suivie à la lettre)

### D1. Le dimanche du temps ordinaire reste « célébrable » sous une fête du Seigneur ou une solennité propre (n. 5)

- [ ] `lib/offices/office_detection.dart:254` :
  `isSundayFerial = date.weekday == DateTime.sunday && ferialDayCheck(celebrationCode) && !(liturgicalTime == 'ot' && bestPrecedence <= 3)`
  → sous un rang 4 ou 5, le dimanche du TO reste célébrable. Même logique dans
  `applyPrecedenceOverride` (ligne 396).
- **Dates constatées** : Croix glorieuse 14/09/2025, Dédicace du Latran 09/11/2025 (et Ières Vêpres
  le samedi 08/11), Transfiguration 06/08/2028 (Ières Vêpres le 05/08). La fête et le dimanche sont
  proposés tous les deux (office du jour, Ières et IIes Vêpres, messe). L'ordre par défaut est juste.
- **Ce que dit le n. 5** : le dimanche cède sa célébration.
- **Seule exception justifiée** : la Dédicace des églises dont la date est inconnue, que les églises
  connaissant leur date ne célèbrent pas. C'est l'origine de la règle (commits `a858a0de` du
  2026-05-11 et `02dbb5c6` du 2026-05-31).

### D2. Concurrence de vêpres entre deux solennités : le code laisse le choix (n. 61)

- [ ] `isSolemnityConflict` (`lib/offices/vespers/vespers_detection.dart:219`) garde les deux offices
  célébrables quand deux rangs ≤ 4 se disputent les vêpres.
- **Exemple, samedi 08/12/2018** : les Ières Vêpres du 2e dimanche de l'Avent passent bien en
  premier, mais les IIes Vêpres de l'Immaculée Conception, et ses complies, restent proposées.
- **Ce que dit le n. 61** : le rang le plus élevé l'emporte ; à égalité, l'office du jour en cours.
  Le commentaire du code s'appuie sur la pratique de l'AELF en 2018, contraire au n. 61.
- À garder dans tous les cas : le tie-break Nativité contre 4e dimanche de l'Avent (n. 40).

### D3. Férie proposée comme alternative célébrable à une mémoire obligatoire (n. 14, 16 c)

- [ ] Sans célébration de rang élevé, tout est célébrable : la férie l'est donc à côté d'une mémoire
  obligatoire. La mémoire passe bien en premier. Point discutable pour une application.

### D4. Écarts de rang ou de défaut sans effet pratique

- [ ] **Jeudi saint au rang 1 toute la journée** (`lib/calendar_management/main_calendar_fill.dart:319`,
  `lentDays % 7 < 4 ? 2 : 1`). La table du n. 59 lui donne le rang 2 ; le Triduum ne commence qu'à la
  messe du soir (n. 16 a, 19). Le Triduum est repéré par ses codes (`triduumCodes`,
  `lib/tools/constants.dart`), pas par son rang.
- [ ] **2e dimanche de Pâques en `paschaltime`** alors que l'octave compte huit jours (n. 24). Seul le
  libellé change (pas de Ières Vêpres propres de toute façon : `easter_2_0.yaml` n'a pas de section
  `firstVespers`). Proposition : laisser tel quel et le documenter.
- [ ] **Défauts `epiphanyDate` et `corpusDominiDate` à `sunday`**
  (`lib/calendar_management/local_calendar_fill.dart:63` et `:71`). Les n. 7 et 37 font du 6 janvier
  et du jeudi la norme, le dimanche étant la dérogation. Ne touche que `europe`, `north-america` et
  `north-africa` (qui ne déclarent rien ; `north-africa` ne déclare que l'Ascension).

### D5. Pas de messe de la veille pour l'Ascension (n. 11) — données

- [x] `assets/calendar_data/sanctoral/roman/ascension.yaml` n'avait qu'une `DAY_MASS`
  (Nativité : EVENING/NIGHT/DAWN/DAY ; Épiphanie, Pentecôte : EVENING_MASS ; Assomption,
  Jean-Baptiste, Pierre et Paul : VIGIL). **Fait** : `EVENING_MASS` ajoutée d'après le
  Missel romain 2021 (p. 295-296), avec les lectures de la messe du jour.

---

## 3. Non implémenté (hors périmètre ou laissé aux conférences des évêques)

- **n. 45-47, Rogations et Quatre-Temps** : non implémentés.
- **n. 58, fête de semaine célébrée le dimanche du TO aux messes avec le peuple** : non implémenté.
  Piste : réutiliser `PrecedenceOverride` côté messe.
- **n. 56 f, dernière phrase (saint Joseph transféré hors Carême par une conférence)** : aucune
  option ; la France ne s'en sert pas.
- **n. 48-57, établissement des calendriers propres** : couverts par la hiérarchie des lieux,
  `move:` et `delete:`. Contrôle des données propres au regard du n. 56 f (17-31 décembre, Carême,
  octave pascale) : rien d'anormal, toutes des exceptions permises. Relevés : Agen, saint Étienne
  rang 4 le 26 décembre ; fêtes de rang 8 en mars-avril (Grenoble saint Hugues ; dédicace de la
  cathédrale à Nancy, Périgueux, Vannes ; Afrique du Nord sainte Perpétue) ; mémoires de rang 11 en
  avril à Aix, Arras, Avignon, Dax.
- **Numéros doctrinaux ou pastoraux, sans traduction dans le code** : 1, 2, 4, 8-10, 17, 18, 20-23,
  26, 27, 29-32, 39, 41-43.

---

## 4. Ce qui est conforme (vérifié 2000-2100, 74 lieux)

- **n. 5, reports au lundi** : Immaculée Conception au 9 décembre (2002, 2013, 2019, 2024, 2030…),
  Annonciation au 26 mars sur un dimanche de Carême (2001, 2007, 2012, 2057…), saint Joseph au
  20 mars sur un dimanche.
- **n. 56 f, saint Joseph** : tombant le dimanche des Rameaux, anticipé au samedi 18 mars (2062,
  2073, 2084) ; tombant pendant la Semaine sainte, anticipé au samedi avant les Rameaux (2008, 2035,
  2046).
- **n. 60** :
  - Annonciation au lundi après le 2e dimanche de Pâques si Semaine sainte ou octave (2002, 2005,
    2008, 2013, 2016, 2018, 2024, 2027, 2029, 2035, 2040, 2046…) ;
  - aucune solennité surclassée non reportée (contrôle B vide) ;
  - célébrations empêchées omises (Chaire de saint Pierre le mercredi des Cendres 2023) ;
  - Jean-Baptiste au 23 juin (2022, 2033, 2044) et Pierre et Paul au 30 juin (2057, 2068) face au
    Sacré-Cœur : asymétrie voulue.
- **n. 6, 7, 25, 35-38** : Sainte Famille (30 décembre quand Noël est un dimanche : 2022…), Baptême
  (lundi quand l'Épiphanie tombe le 7 ou le 8 janvier), 2e dimanche après Noël seulement du 2 au
  5 janvier, Trinité, Christ Roi, Épiphanie, Ascension, Fête-Dieu.
- **n. 5 (dimanches)** : aucun dimanche gagné par une fête ou une mémoire (contrôle E vide).
- **n. 3, 11, 13, 61 (hors D2)** : Ières Vêpres et complies de veille justes, y compris Noël contre
  le 4e dimanche de l'Avent (n. 40) et le samedi de l'octave pascale 11/04/2026 (égalité → seulement
  les vêpres du jour) ; samedi 08/12/2018 : Ières Vêpres du 2e dimanche de l'Avent en premier.
- **n. 12, 14 (rang), 15, 16, 24** : aucune mémoire les dimanches, pendant les octaves, le mercredi des
  Cendres ni pendant la Semaine sainte ; mémoire de la Vierge Marie le samedi sans vêpres ; Te Deum
  et complies du dimanche pendant les octaves ; Jeudi saint et Triduum propres.
- **n. 19, 28, 33, 40, 43, 44** : début de l'Avent (dimanche le plus proche du 30 novembre), limites
  des temps, début du TO le lundi (ou mardi) après le Baptême, numérotation des semaines après la
  Pentecôte à rebours depuis le Christ Roi.
- **n. 59** : tous les rangs de la table sont justes (sauf le Jeudi saint, D4) ; dans
  `common_feasts.yaml`, fêtes au rang 7, Latran au rang 5.

---

## 5. Décisions à prendre

- [ ] **Jean-Baptiste en 2038, 2057, 2068** : l'anticiper au 23 juin (comme face au Sacré-Cœur, choix
  de la Congrégation pour le culte divin en 2022), ou suivre la règle générale du code
  (`_nearestFreeDay`, à égalité le jour suivant), qui donne le 25 juin ?
- [ ] **Vêpres de deux solennités (D2)** : n. 61 strict, ou rester aligné sur l'AELF ?
- [ ] **Férie face à une mémoire obligatoire (D3)** : la garder comme option ?
- [ ] **Verdun** : reporter Notre-Dame de Verdun quand elle tombe sur la Dédicace, ou garder les deux ?
- [ ] **F1** : feu vert (touche aussi l'affichage d'aelf-flutter).

---

## 6. Plan proposé (en attente de validation)

1. [ ] **Commémoraison (F1), priorité haute**
   - Repérage : marquer `isCommemoration` dans `_detectCelebrationsImpl`
     (`lib/offices/office_detection.dart`) quand une mémoire tombe un jour dont la racine est au
     rang 9 (exactement les jours de la PGLH 238 / n. 59 §9).
   - Laudes et vêpres : office entièrement férial, plus un bloc `commemoration` (antienne propre ou du
     commun, oraison du saint) après l'oraison — nouveau champ dans `HourPrayer`
     (`lib/classes/hour_prayer_class.dart`). Les IIes Vêpres du saint deviennent les vêpres fériales
     avec la commémoraison.
   - Office des lectures : férie, plus lecture hagiographique, répons et oraison du saint — nouveau
     champ dans `Readings`.
   - Inchangés : milieu du jour, complies, messe.
   - Ensuite : affichage dans aelf-flutter.
   - Tests : 17/03/2026 (Patrick), 21/12/2026 (Pierre Canisius), 29/12/2026 (Thomas Becket).
2. [ ] **Égalité de rang (F2)**
   - Dans `transferImpededSolemnities()`, à rang égal, la solennité du propre du temps reste et
     l'autre est reportée (n. 50 a). Jean-Baptiste selon la décision de la section 5.
   - Test : aucune collision ≤ 4 non résolue sur 2000-2100 pour tous les lieux (contrôle A de
     l'annexe).
3. [ ] **Le dimanche cède (D1)** : remplacer l'exception fondée sur le rang par une liste explicite
   (`france/dedication_of_consecrated_churches`) dans `_detectCelebrationsImpl` et
   `applyPrecedenceOverride`. Vêpres, milieu du jour et complies suivent.
   Tests : 14/09/2025, 08-09/11/2025, 05-06/08/2028, dernier dimanche d'octobre.
4. [ ] **Vêpres de deux solennités (D2)**, selon décision : supprimer `isSolemnityConflict` en gardant
   la règle de Noël. L'office perdant reste listé, mais non célébrable. Test : 08/12/2018.
5. [ ] **Petites dérives (D4)**
   - Jeudi saint au rang 2 (vérifier d'abord que rien ne dépend du rang 1).
   - Défauts `epiphanyDate: day` et `corpusDominiDate: thursday`, et contrôle dans
     `scripts/make_index.py` que chaque pays déclare ses trois réglages (Épiphanie, Ascension,
     Fête-Dieu).
   - D3 en option, selon décision.
   - 2e dimanche de Pâques : laissé tel quel, documenté.
6. [x] **Données (D5)** : messe de la veille de l'Ascension, après vérification dans le Missel.
7. [ ] **Documentation** : tableau « numéro NULTC → code » dans `docs/preseances.md`.

---

## Annexe — scripts d'audit

Lancés depuis la racine du dépôt, avec le fichier placé hors du dépôt :
`dart --packages=.dart_tool/package_config.json <chemin/vers/script.dart> <arguments>`.

### `audit_calendar.dart <lieu>` — collisions, solennités empêchées, dimanches, reports (2000-2100)

Préfixes de sortie : `A-COLLISION<=4` (plusieurs rangs ≤ 4 le même jour), `B-SOLEMNITY-IMPEDED`
(solennité surclassée non reportée), `E-SUNDAY-WINNER>5` (dimanche gagné par un rang > 5),
`C-TRANSFER` (fête hors de sa date propre).

```dart
import 'package:offline_liturgy/offline_liturgy.dart';

String fmt(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
const wd = ['', 'lun', 'mar', 'mer', 'jeu', 'ven', 'sam', 'dim'];

Future<void> main(List<String> args) async {
  final location = args.isNotEmpty ? args[0] : 'france';
  final data = await LiturgyData.load();
  final seen = <String>{};
  for (var year = 2000; year <= 2100; year += 2) {
    final cal = getCalendar(Calendar(), DateTime(year, 6, 1), location, data);
    final dates = cal.calendarData.keys.toList()..sort();
    for (final d in dates) {
      final day = cal.calendarData[d]!;
      final all = <(int, String)>[
        (day.precedence, day.defaultCelebrationTitle),
        for (final e in day.feastList.entries)
          for (final k in e.value) (e.key, k),
      ];
      final best = all.map((e) => e.$1).reduce((a, b) => a < b ? a : b);
      void report(String tag, String msg) {
        final line = '$tag ${fmt(d)} ${wd[d.weekday]} $msg';
        if (seen.add(line)) print(line);
      }

      // A: several items ranked <= 4 the same day
      final high = all.where((e) => e.$1 <= 4).toList();
      if (high.length > 1) report('A-COLLISION<=4', '$high');
      // B: solemnity (3/4) outranked and not transferred
      for (final e in all) {
        if ((e.$1 == 3 || e.$1 == 4) &&
            all.any((o) => o != e && o.$1 < e.$1)) {
          report('B-SOLEMNITY-IMPEDED', '$e by ${all.where((o) => o.$1 < e.$1).toList()}');
        }
      }
      // E: Sunday where something other than root wins and rank > 5
      if (d.weekday == DateTime.sunday) {
        for (final e in all) {
          if (e.$2 != day.defaultCelebrationTitle && e.$1 <= best && e.$1 > 5) {
            report('E-SUNDAY-WINNER>5', '$e root=${day.defaultCelebrationTitle}(${day.precedence})');
          }
        }
      }
      // Key dates
      for (final e in all) {
        final k = e.$2;
        if (k.contains('saint_joseph') ||
            k.contains('annunciation') ||
            k.contains('immaculate_conception') ||
            k.contains('saint_john_the_baptist') ||
            k.contains('pieter_and_saint_paul') ||
            k.contains('holy_family') ||
            k.contains('baptism_of_the_lord') ||
            k.contains('corpus_domini') ||
            k.contains('sacred_heart')) {
          final natural = switch (k) {
            _ when k.contains('saint_joseph') => DateTime(d.year, 3, 19),
            _ when k.contains('annunciation') => DateTime(d.year, 3, 25),
            _ when k.contains('immaculate_conception') => DateTime(d.year, 12, 8),
            _ when k.contains('saint_john_the_baptist') => DateTime(d.year, 6, 24),
            _ when k.contains('pieter_and') => DateTime(d.year, 6, 29),
            _ => null,
          };
          if (natural != null && natural != d) {
            report('C-TRANSFER', '$k (date propre ${fmt(natural)} ${wd[natural.weekday]})');
          }
        }
      }
    }
  }
}
```

### `detect.dart <lieu> <date>...` — détection jour / vêpres / complies

```dart
import 'package:offline_liturgy/offices/office_detection.dart' show detectOfficeCelebrations;
import 'package:offline_liturgy/offline_liturgy.dart';

String fmt(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Future<void> main(List<String> args) async {
  final data = await LiturgyData.load();
  final loader = FileSystemDataLoader();
  final loc = args[0];
  for (final s in args.skip(1)) {
    final d = DateTime.parse(s);
    final cal = getCalendar(Calendar(), d, loc, data);
    print('=== ${fmt(d)} (${['', 'lun', 'mar', 'mer', 'jeu', 'ven', 'sam', 'dim'][d.weekday]})');
    final c = await detectOfficeCelebrations(cal, d, loader);
    for (final x in c) {
      print('  day: ${x.celebrationCode} p=${x.precedence} celebrable=${x.isCelebrable}');
    }
    final v = await vespersDetection(cal, d, loader);
    for (final e in v.entries) {
      print('  vesp: ${e.value.celebrationType} ${e.value.celebrationCode} '
          'p=${e.value.precedence} celebrable=${e.value.isCelebrable}');
    }
    final k = await complineDetection(cal, d, loader);
    for (final e in k.entries) {
      print('  compl: ${e.key} celebrable=${e.value.context.isCelebrable}');
    }
  }
}
```

### `keydates.dart <lieu> <du> <au>` — calendrier jour par jour

```dart
import 'package:offline_liturgy/offline_liturgy.dart';

String fmt(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
const wd = ['', 'lun', 'mar', 'mer', 'jeu', 'ven', 'sam', 'dim'];

Future<void> main(List<String> args) async {
  final data = await LiturgyData.load();
  final loc = args[0];
  final from = DateTime.parse(args[1]);
  final to = DateTime.parse(args[2]);
  final cal = getCalendar(Calendar(), from, loc, data);
  final cal2 = getCalendar(Calendar(), to, loc, data);
  cal.calendarData.addAll(cal2.calendarData);
  for (var d = from; !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1)) {
    final day = cal.getDayContent(d);
    if (day == null) {
      print('${fmt(d)} --');
      continue;
    }
    print('${fmt(d)} ${wd[d.weekday]} ${day.liturgicalTime.padRight(15)} '
        '${day.precedence.toString().padLeft(2)} ${day.defaultCelebrationTitle.padRight(34)} '
        'w${day.breviaryWeek} ${day.feastList}');
  }
}
```

### `morning.dart <lieu> <date>` — contenu des laudes exportées (preuve de F1)

```dart
import 'package:offline_liturgy/offline_liturgy.dart';

String cut(Object? s) {
  final t = s.toString().replaceAll('\n', ' ');
  return t.length > 110 ? '${t.substring(0, 110)}…' : t;
}

Future<void> main(List<String> args) async {
  final data = await LiturgyData.load();
  final loader = FileSystemDataLoader();
  final d = DateTime.parse(args[1]);
  final cal = getCalendar(Calendar(), d, args[0], data);
  final m = await morningDetection(cal, d, loader);
  for (final e in m.entries) {
    final o = await morningExport(e.value);
    print('### ${e.value.celebrationCode} (p=${e.value.precedence})');
    print('  hymnes   : ${o.hymn?.map((h) => h.code).toList()}');
    print('  lecture  : ${cut(o.reading?.biblicalReference)}');
    print('  ant.Bén. : ${cut(o.evangelicAntiphon)}');
    print('  interc.  : ${cut(o.intercession?.content)}');
    print('  oraison  : ${cut(o.oration)}');
  }
}
```
