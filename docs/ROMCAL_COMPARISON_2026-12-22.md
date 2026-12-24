# Comparaison avec romcal (France)

Source : [romcal](https://github.com/romcal/romcal/tree/88914c59e32497204426574117475b8b06922c0f/rites/roman1969/src/calendars/countries/france), branche `dev`, commit `88914c5` (22 décembre 2026), licence MIT, © 2018 Julian Pereira.

## Diocèses ajoutés

Albi, Beauvais, Cahors, Montauban, Pamiers, Rodez et Tarbes (`tarbes` pour Tarbes et Lourdes).

- Dates, rangs et titres viennent de romcal. Ils n’ont pas été recontrôlés sur les propres ou les ordos.
- Les 98 notices ne contiennent que le titre, le sous-titre, le commun et la couleur. Quand romcal n’indique pas de commun, celui-ci est déduit du titre du saint.
- Les diocèses portent `incomplete: true` : ils sont masqués dans le sélecteur tant que les textes propres manquent.
- Les clés déjà employées dans un autre diocèse sont reprises (ex. `saturnin_of_toulouse_bishop_and_martyr`).
- Les fêtes propres à une seule ville (Lavaur, Lézat, Saint-Girons, Ax, Saint-Ybars, Mirepoix, Saint-Affrique) sont au rang 12, comme dans romcal. C’est un repli technique, non une prescription ; un commentaire le signale dans le fichier de lieu.
- Beauvais : romcal signale que les rangs sont en cours de révision par le diocèse.
- Le sanctuaire de Lourdes, seul lieu non diocésain du dossier, n’est pas repris. Notre-Dame de Lourdes y est une solennité.

## Différences sur les diocèses déjà présents

Aucun fichier existant n’a été modifié. Les simples différences de nom de clé et les titres de patronage sans effet sur le rang ne sont pas listés. Les rangs 10 et 11 (mémoire obligatoire) sont considérés comme équivalents.

### À vérifier en priorité

| Diocèse | Célébration | offline-liturgy | romcal |
|---|---|---|---|
| Créteil | Isabelle de France | 24 avril | 24 février (comme Paris et Nanterre ici même) |
| Créteil | Dédicace de la cathédrale | 22 septembre | 20 septembre (nouvelle dédicace de 2015 ; le 22 vient du propre de 2009) |
| Paris | Dédicace de la cathédrale | 1ᵉʳ juin | 16 juin |
| Lille | Notre-Dame de la Treille | Pâques + 69 jours | 1ᵉʳ dimanche d’octobre |
| Mende | Louvent | 21 octobre | 22 octobre |
| Saint-Flour | Flour | solennité (4) | fête (8) dans le diocèse, d’après le propre de 1974 et l’annuaire diocésain |
| Carcassonne | Paul de Narbonne, 11 décembre | fête (8) | mémoire obligatoire (11) |
| Nîmes | Dédicace des églises consacrées | dernier dimanche d’octobre (France) | 14 novembre (propre de 1984) |

### Rangs

| Diocèse | Célébration | offline-liturgy | romcal |
|---|---|---|---|
| Auch | Luperc, 5 mars | 12 | 11 |
| Auch | Nativité de la Vierge Marie | 7 | 8 (fête dans les deux cas) |
| Lyon | Notre-Dame de Fourvière | 7 | 8 (fête dans les deux cas) |
| Lyon | Tous les saints évêques, 5 novembre | 12 | 11 |
| Lyon | Tous les saints du diocèse, 8 novembre | 12 | 11 |
| Toulouse | Raymond Costeran, 29 mai | 12 | 11 (ordo 2025) |
| Toulouse | Joseph-Marie Cassant, 17 juin | 11 | 12 (ordo 2025) |
| Toulouse | Louis d’Anjou, 19 août | 11 | 12 |
| Carcassonne | Louis-Antoine Ormières, 16 janvier | 11 | 12 (rang non attesté selon romcal) |
| Carcassonne | Pierre Nolasque, 30 janvier | 12 | 11 |
| Gap | Matthieu, 22 septembre | 8 | 7 (fête dans les deux cas) |
| Mende | Urbain V, 7 novembre | 11 | 12 (11 dans le propre de 1974) |
| Mende | Énimie, 6 octobre | 11 | 12 (absente du calendrier secondaire actuel) |
| Nîmes | Bénézet, 14 avril | 12 (propre de 1984) | 11 (calendrier secondaire) |

### Présent seulement dans romcal

- **Lille** : André Parsy et Louis Didion, 5 mai (béatifiés le 13 décembre 2025) ; Notre-Dame des Dunes, 8 septembre (solennité dans la région de Dunkerque).
- **Lyon** : Marcellin et Pierre déplacés au 4 juin ; Antoine-Marie Claret déplacé au 26 octobre.
- **Paris** : Saint Nom de Jésus déplacé au 4 janvier ; Marie-Thérèse de Soubiran, 7 juin ; Merry et Droctovée, 30 août.
- **Bayonne** : Marie de Jésus Crucifié (Baouardy), 30 août.
- **Carcassonne** : Bernadette Soubirous en mémoire obligatoire.
- **Coutances** : Pierre-Adrien Toulorge, 13 octobre.
- **Nanterre** : Saint Nom de Jésus déplacé au 4 janvier ; Louise de Marillac déplacée au 15 mars ; Vincent de Paul en fête, 27 septembre ; tous les saints du diocèse, 8 novembre.
- **Perpignan** : Vincent de Collioure, 19 avril ; Roch, 16 août.
- **Saint-Denis** : Louise de Marillac déplacée au 15 mars.
- **Saint-Flour** : Till, 7 janvier ; Marie de Montjournal, 9 juin ; François-Louis Méallet de Fargues et ses compagnons, 2 septembre ; Odon de Cluny, 18 novembre.

### Présent seulement dans offline-liturgy

- **Lille** : Paul Miki en mémoire facultative, 6 février.
- **Lyon** : Pauline Jaricot, 9 janvier ; Polycarpe au rang 11.
- **Toulouse** : Raymond de Barbastro, 20 juin.
- **Carcassonne, Mende, Nîmes, Perpignan** : Charles de Foucauld, 1ᵉʳ décembre.
- **Nanterre** : dédicace de la cathédrale, 3 décembre.
- **Nîmes** : Énimie, 6 octobre.
- **Saint-Flour** : Sidoine Apollinaire et Bonnet, 23 août ; Justin déplacé au 2 juin ; Ambroise déplacé au 9 décembre.
- **Strasbourg** : Alphonse-Marie Eppinger, 9 septembre.

### Clés mal orthographiées ici

`rusticu_of_narbonnes_bishop` et `julian_et_saint_basilissa_martyrs` (Carcassonne), `our_lady_off_pontmain` (Coutances), `louis_edouard_cestac_pretre` (Bayonne).
