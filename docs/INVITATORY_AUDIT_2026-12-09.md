# Antiennes invitatoires des solennités et fêtes — audit du 2026-12-09

Méthode : calendrier construit pour tous les lieux (`getCalendar`, année 2026-2027),
célébrations de préséance 1 à 8 relevées, puis pour chacune : antienne
`invitatory.antiphon` dans son fichier, sinon dans un de ses communs
(`celebration.commons`, hiérarchie `pastors` → `pastors_bishop`…).
Lecture des fichiers seulement, pas de rendu réel des Laudes.

## 1. Sans aucune antienne (ni propre, ni commun)

- [ ] `luxembourg/our_lord_jesus_christ_eternal_priest` — Notre Seigneur Jésus-Christ,
  prêtre éternel (fête, préséance 5). Ni invitatoire, ni commun déclaré.

## 2. Solennités qui n'ont qu'une antienne de commun

Une antienne de commun est acceptable ; à trancher au cas par cas s'il faut une
antienne propre (vérifier sur les sources AELF / propres diocésains).

| À trancher | Solennité | Lieu | Commun(s) |
|---|---|---|---|
| [ ] | Commémoration de tous les fidèles défunts (`roman/commemoration_of_all_the_faithful_departed`) | Rome (préséance 3) | `trespassed` |
| [ ] | Dédicace des églises consacrées (`<lieu>/dedication_of_consecrated_churches`) | Belgique, Canada, France, Luxembourg, Afrique du Nord | `dedicace_outside`, `dedicace_inside` |
| [ ] | Saint Louis (`france/louis_ix_of_france`) | France | `saints-male_married` |
| [ ] | Notre-Dame Consolatrice des affligés (`luxembourg/our_lady_consoler_of_the_afflicted`) | Luxembourg | `virgin-mary` |
| [ ] | Sainte Dévote (`monaco/devota_of_corsica_virgin_martyr`) | Monaco | `martyr_female_virgin` |
| [ ] | Sainte Geneviève (`nanterre/genevieve_virgin`) | Nanterre | `virgins` |
| [ ] | Saint Augustin (`north-africa/augustine_of_hippo_bishop`) | Afrique du Nord | `pastors_bishop`, `pastors_doctors` |
| [ ] | Saint Cyprien (`north-africa/cyprian_of_carthage_bishop_martyrs`) | Afrique du Nord | `martyrs`, `pastors_multiple` |
| [ ] | Notre-Dame d'Afrique (`north-africa/our_lady_of_africa`) | Afrique du Nord | `virgin-mary` |
| [ ] | Saint Maurice et ses compagnons (`switzerland/maurice_of_agaunum_and_companions_martyrs_switzerland`) | Suisse | `martyrs` |
| [ ] | Saint Nicolas de Flüe (`switzerland/nicholas_of_flue_hermit_patron_of_switzerland`) | Suisse | `saints-male_religious` |
| [ ] | Saint Hilaire (`roman/hilary_of_poitiers_bishop`) | Poitiers | `pastors_bishop`, `pastors_doctors` |
| [ ] | Saint Nicolas (`roman/nicholas_of_myra_bishop`) | Nancy | `pastors_bishop` |
| [ ] | Conversion de saint Paul (`roman/conversion_of_saint_paul_the_apostle`) | Belfort | `apostles` |

Fête de préséance 5 dans le même cas :

- [ ] Dédicace de la basilique du Latran (`roman/dedication_of_the_lateran_basilica`) — commun `dedicace_outside`.

## 3. Références sans fichier (pour mémoire)

97 entrées de calendrier (préséance ≤ 8) pointent vers un fichier absent — les
références mortes connues des diocèses français, masquées du sélecteur de lieu
par `validated_locations.json`. Dont 14 solennités locales (préséance 4) :

- `agen/stephen_first_martyr`
- `ajaccio/devota_virgin_and_martyr`, `ajaccio/our_lady_of_mercy`
- `clermont/austremonius_of_auvergne_bishop`, `clermont/procula_virgin_and_martyr`
- `dax/our_lady_of_buglose`
- `digne/vincent_and_saint_domninus_bishops`
- `le_puy/evodius_of_le_puy_bishop`, `le_puy/our_lady_at_the_annunciation_of_the_lord`
- `limoges/martial_of_limoges_bishop`
- `marseille/lazarus`
- `moulins/our_lady_at_the_annunciation_of_the_lord`
- `saint_flour/florus_bishop`
- `verdun/our_lady_of_verdun_mother_of_god`

La liste complète se régénère avec `scripts/make_index.py` (lignes `NOTE:`).
