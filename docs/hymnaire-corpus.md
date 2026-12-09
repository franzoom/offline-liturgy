# Corpus complémentaire de l’hymnaire

Contribution à relire : 136 hymnes latines, 136 fiches de traduction française,
170 occurrences, 85 gravures de référence et 103 adaptations de premières
strophes (variantes de ton comprises). Les 136 hymnes ont une partition
avec leur propre texte dès la première strophe. Pas de fac-similé ni de traduction d’invitatoire dans cette contribution.

- `assets/hymnaire/catalogue.json` : textes latins, élisions, occurrences, renvois.
- `assets/hymnaire/traductions-fr.json` : traductions séparées par identifiant.
- `assets/hymnaire/scores` : SVG locaux ; sources dans `hymnaire-source/gabc`.
- `HymnaireCatalog` expose le corpus au client hors ligne sans modifier les choix
  existants. Un ton est identifié par l’occurrence source, pas par l’incipit.
  Pour les renvois imprimés, les adaptations placent le texte de la première
  strophe sous les neumes du modèle sans modifier celui-ci. Une variante
  liée au rang liturgique n’est pas choisie sans contexte. Les sources
  de mélodie et de texte restent identifiables séparément.

## Crédits

Sources de la nouvelle gravure : *Hymnaire*, Abbaye Saint-Pierre de Solesmes ;
les notices GABC conservent les références de gravure et des témoins utilisés,
dont le *Liber Hymnarius* et GregoBase. Cette mention ne transforme pas ces
contenus en code sous licence libre.

Français : texte repris de l’édition de référence utilisée pour ce corpus.
Ne pas assimiler globalement ces textes à une traduction de l’AELF ni de
l’Abbaye. Employer « Trad. Abbaye Saint-Pierre de Solesmes » sur les entrées
où cette attribution est établie, et conserver les autres crédits confirmés.
La table des auteurs latins ne suffit pas à attribuer une traduction.

Le moteur sélectionne les occurrences d’après l’office et la rubrique.
Le client utilise `chantScoreForOccurrence` pour afficher la partition
chantable, avec le contexte de ton si nécessaire. Les anciennes méthodes
restent disponibles pour consulter séparément un témoin ou un modèle
de mélodie. Le code de l’app n’est pas inclus dans cette proposition.
