# Hymne française proposée en premier — annule et remplace #20

Le site AELF et le serveur de l'application Android utilisent l'API AELF.
Le mode historique Flutter conserve un cache local de réponses, mais
ce cache n'est pas rempli en mode liturgie hors ligne. Ne pas lancer de
requête réseau à l'ouverture d'un office ni ressusciter l'ancien mode.

La présélection est donc une **table d'identifiants d'écarts attestés**,
du 31 décembre 2026 au 30 juin 2027 en France. La table de réordonnancement est générée en Dart, sans asset ni copie
de texte. Après hydratation, elle remonte l'option déjà au
menu, laisse les autres dans leur ordre, et conserve toutes les
alternatives. Un contexte différent, une option mal hydratée,
une date hors relevé, un office votif ou un autre pays ne changent rien.
Les premières vêpres acceptent la date résolue ou la veille civile
uniquement si le contexte exact des deux dates n'est pas ambigu.

## Périmètre mesuré

- 398 dates moteur reconstituées, dont 182 jours du 31/12/2026 au 30/06/2027
  et les 247 dates historiques de #20 (chevauchement).
- 684 réponses/observations API France : 665 correspondances uniques dans
  le menu, 18 absences, un HTTP 404 (office des lectures de Pâques).
  128 anciennes références comparées en direct, toutes identiques.
- Couverture de tous les menus à plusieurs hymnes aux grandes Heures
  pendant les temps privilégiés et du milieu du jour durant les six
  mois ; échantillonnage du temps ordinaire aux grandes Heures, complété
  pour les cas dont le choix de commun change leur hymne initiale ;
  Complies échantillonnées (40 concordances, 4 titres absents).
- 421 entrées de contexte, 416 offices/date corrigés (37 960 octets de
  source Dart). Ni texte d'hymne ni partition ni son dans ce changement.
- Comparaison avant/après du moteur f06d5980 : 1 875 témoins comparés au
  relevé, 1 216 ordres corrigés et 659 inchangés, sur trois chemins
  (moteur direct et exports simulant les deux modes Flutter) ; 6 447
  autres témoins exactement inchangés. Changement France → Belgique → France
  sur le même calendrier : défaut de cache reproduit puis corrigé en
  comparant l’instance DayContent. Fin de couverture explicite. 36 tests ciblés (30 antérieurs
  + 6 nouveaux) verts et analyse Dart sans erreur/avertissement.
- Recette **moteur**, pas recette physique de Flutter. Le menu et ses
  alternatives sont préservés ; le reset du choix manuel aux changements
  de date/office dans les widgets Flutter doit être contrôlé à part
  avant intégration. Aucune modification du grégorien.

## Hymnes absentes des menus natifs

Les 18 observations absentes sont traitées en deux catégories. Quinze
sont des choix datés, strictement limités au contexte France et à
l’office observé (y compris l’option de complies du samedi pendant
l’octave pascale). La table manuelle `frenchAelfHymnAdditions` ne modifie
aucune liste saisonnière ni commune. L’hymne du jour est hydratée depuis
le catalogue local, puis placée en premier ; les autres choix restent
accessibles, et l’hymne n’est pas ajoutée aux menus des autres jours.
Les complies du dimanche et les antiennes mariales sont inchangées.

« Viens en nous, Esprit Créateur » est la traduction française déjà
stockée dans `veni-creator-spiritus.yaml`, extraite seule pour les deux
dates de mai. Ses six strophes concordent intégralement, après
normalisation typographique, avec le texte de l’API aux deux dates.
Aucune partition ni son ajouté, aucune modification du texte latin.
Les trois hymnes relevant réellement d'un propre sont ajoutées aux
sections liturgiques correspondantes, indépendamment de toute date :
IIes vêpres de Marie, Mère de Dieu ; Ires vêpres de saint Joseph ;
IIes vêpres des Rameaux. Les deux solennités reprennent le comportement
normal du propre (il prime sur le commun ou la férie) et les Rameaux
conservent les alternatives du temps. Au-delà de juin, les ajouts datés
cessent et l'ordre habituel reprend, mais les trois propres restent corrigés.

Recette complémentaire : 18/18 identifications vérifiées par comparaison
du texte, 16 égalités normalisées et deux variantes d'une lettre (non
modifiées). Trois modes sur 398 dates : 45 ajouts datés exactement ciblés,
8 277 autres témoins identiques ; puis 33 effets sur les vraies vêpres
propres (11 occurrences par mode) et 8 289 autres témoins identiques.
57 tests ciblés verts, analyse Dart sans problème.

## Renouvellement (mainteneur, hors app et CI)

Exporter les contextes de comparaison sans appliquer la préférence :
```sh
dart run tool/observe_french_aelf_hymns.dart --mode=engine $(cat dates.txt) > contexts.jsonl
dart run tool/observe_french_aelf_hymns.dart --mode=simplified $(cat dates.txt) > simplified.jsonl
dart run tool/observe_french_aelf_hymns.dart --mode=advanced $(cat dates.txt) > advanced.jsonl
python tool/collect_french_aelf_hymns.py contexts.jsonl observations.jsonl \
  --date-range 2026-12-31 2027-06-30 --offices laudes lectures vepres tierce sexte none
python tool/generate_french_aelf_hymns.py .
dart format lib/tools/french_aelf_hymn_preferences.dart
dart test test/french_aelf_hymns_test.dart
```
Les observations de date/office enregistrent seulement les identifiants
reconnus, les contextes et titres introuvables ; jamais les textes.
PyYAML est nécessaire pour le collecteur seul. Les requêtes sont espacées
d'au moins 0,85 s, les refus 403/429 arrêtent le relevé. Pour une nouvelle
période, adapter dans `tool/generate_french_aelf_hymns.py` le commentaire,
les constantes Dart émises `frenchAelfHymnCoverageStart` et
`frenchAelfHymnCoverageEnd`, ainsi que les deux bornes de l’assertion sur
`key.split('|')[0]`. Adapter aussi `dates.txt` et `--date-range` ; vérifier
les tests de fin de couverture, les six offices (dont les trois heures
médianes), l'ensemble des références sur le moteur courant et le périmètre choisi.
Ne pas réutiliser un `observations_extra.jsonl` d’une période antérieure.
Les ajouts datés sont à revoir séparément sur preuves, jamais prolongés
automatiquement. Ajouter `test/french_aelf_dated_hymns_test.dart` à la recette.
