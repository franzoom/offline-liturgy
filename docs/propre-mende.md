# Propre de Mende

Sources : *Église de Mende, Liturgie des Heures* (approbation du 5 septembre 1979, prot. C. 975/79) et *Église de Mende, Messes et Lectionnaire* (confirmation du 28 mai 1974). Les notices sont communes à la messe et aux Heures. Les fascicules ne sont pas joints au dépôt.

## Calendrier et rangs locaux

- Un seul lieu est sélectionnable : le diocèse. Une mémoire qui n’est obligatoire que dans un lieu reste facultative à l’échelle diocésaine ; la notice en précise le lieu. Une mémoire diocésaine garde son rang même lorsqu’une fête ou une solennité est célébrée localement.
- Saint Firmin et les saints évêques sont célébrés comme fête à Banassac et à La Canourgue ; le rang diocésain reste celui d’une mémoire.
- Saint Privat : fête diocésaine ; solennité dans la ville de Mende et là où il est patron du lieu ou titulaire de l’église. La dédicace est une fête diocésaine et une solennité à la cathédrale. Utiliser le choix manuel « Solennité locale » là où il s’applique, sans ajouter de lieu au sélecteur.
- Saint Frézal, sainte Énimie et saint Hilaire : mémoire dans le diocèse ; solennité là où le saint ou la sainte est patron ou titulaire.
- Sainte Bernadette est une mémoire à Mende. Son rang et ses textes du calendrier de France ne sont pas modifiés. Saint Charles de Foucauld reste inchangé.

## Liturgie des Heures

Les parties non propres renvoient à la férie ou aux communs. La dédicace utilise le commun, sans texte local ajouté. L’office de saint Privat reprend ses hymnes et les deux sections imprimées du psaume 117 (1–18 et 19–29) pour les premières vêpres de la solennité locale. Les trois petites heures ont chacune leur antienne et leur lecture propre. Les strophes, versets et articulations des répons sont conservés ; la prose conserve ses paragraphes, pas les coupures de la page.

## Missel et Lectionnaire

Les formulaires et péricopes propres sont disponibles pour onze célébrations ; la dédicace reprend le commun. Les lectures bibliques déjà présentes, pour les mêmes péricopes, utilisent le texte du lectionnaire du moteur. La deuxième lecture de saint Privat (2 Co 12, 11c-15) n’est affichée qu’au rang de solennité. Pour saint Frézal, sainte Énimie et saint Hilaire, hors solennité, les deux lectures figurent comme choix de première lecture, sans seconde lecture. À la solennité, elles reprennent chacune leur place.

Dans le YAML, `outsideSolemnity` sur une deuxième lecture propre applique la rubrique au rang effectif : `omit` la réserve aux solennités ; `firstReadingChoice` permet de la choisir comme première lecture hors solennité ; `replaceFirstReading` en fait alors la première lecture, à la place de celle de la solennité (saint Pothin et sainte Blandine, à Lyon). Une entrée sans cette indication ne change pas. Ce même filtre réserve l’ensemble du lectionnaire quand le formulaire porte `readingsOnlyAtSolemnity: true`, comme à [Angoulême](propre-angouleme.md). Un rang non renseigné est traité comme une férie.
