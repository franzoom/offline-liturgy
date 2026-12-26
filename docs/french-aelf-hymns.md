# Hymne française par défaut

Pour les offices dont le choix est connu, la première option hors ligne reprend
celle du site AELF (zone France), sans supprimer ni réordonner les autres.
Le choix se fait après la résolution de l’office : date civile, heure,
célébration, rang et commun doivent correspondre. Les premières vêpres et les
complies de la veille sont distinctes. Les diocèses français peuvent suivre le
choix national si leur office coïncide ; les propres différents, les offices
votifs et les calendriers hors de France gardent leur fonctionnement.

Le [serveur Android](https://github.com/HackMyChurch/aelf-dailyreadings-server/blob/336acc9beeaa362357e7722150efa7db75054165/lib/input.py#L40-L50)
lit déjà l’hymne fournie par l’[API AELF](https://api.aelf.org/). Le choix interne
de l’API n’est pas reproduit : le relevé JSON ne contient que des identifiants
pour les dates contrôlées. Ni requête réseau à l’ouverture ni extrapolation
aux dates absentes. Une hymne qui n’est pas au menu n’est pas injectée. Les
antiennes mariales et l’hymnaire grégorien ne changent pas. Le relevé du
10 décembre 2026 contient 861 offices, dont 214 pendant la période
du 10 décembre 2026 au 10 janvier 2027, et des dates ciblées de Carême
et du temps pascal.

Pour actualiser : relever les sorties `hymne.titre`, incipit et auteur des
offices AELF France par date (JSONL avec `date`, `office`, `url`, `ref`,
`incipit`, `auteur`), puis observer les mêmes dates côté moteur et régénérer :

```sh
dart run tool/observe_french_hymn_choices.dart $(cat dates.txt) > contextes.jsonl
python3 tool/build_french_aelf_hymns.py contextes.jsonl releves.jsonl
dart test test/french_aelf_hymns_test.dart
```

Le script Python utilise PyYAML. Le relevé livré ne copie aucun texte d’hymne.
