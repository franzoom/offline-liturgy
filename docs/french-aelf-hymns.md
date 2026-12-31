# Hymne française proposée en premier — annule et remplace #20

Le site AELF et le serveur de l'application Android utilisent l'API AELF.
Le mode historique Flutter conserve un cache local de réponses, mais
ce cache n'est pas rempli en mode liturgie hors ligne. Ne pas lancer de
requête réseau à l'ouverture d'un office ni ressusciter l'ancien mode.

La présélection est donc une **table d'identifiants d'écarts attestés**,
du 31 décembre 2026 au 30 juin 2027 en France. Elle est générée en Dart
(aucun asset supplémentaire ni chargement/copie de texte). Une seule
fonction intervient après hydratation : elle remonte l'option déjà au
menu, laisse les autres dans leur ordre, et conserve toutes les
alternatives. Un contexte différent, une option absente/mal hydratée,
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

Absences distinctes du défaut d'ordre : notamment « Dieu s’est fait
homme » après Noël, l'hymne de Complies de l'octave pascale, les
hymnes du 5e dimanche de Carême et certaines options après l'Ascension
ne figurent pas au menu concerné. Cette PR ne les injecte pas et
n'invente pas de correspondance. Voir les dates dans le dossier de
recette. Au-delà de juin, l'ordre habituel reprend sans erreur.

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
