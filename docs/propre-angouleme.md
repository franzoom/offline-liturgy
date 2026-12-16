# Propre d’Angoulême

Source de la transcription : *Calendrier et propre du diocèse d’Angoulême*, PDF de 46 pages, calendrier p. 2, Heures pp. 3–35 et appendice pp. 36–45. Les renvois dans cette note sont aux pages du PDF, pas aux numéros de l’ancienne table des matières. Le fascicule source n’est pas joint au dépôt.

## Calendrier et notices

- La dédicace du 28 janvier est une fête dans le diocèse ; elle est solennité à la cathédrale et utilise le commun de la dédicace.
- Saint Ausone, le 22 mai, est une fête. Saint Cybard, le 1er juillet, est une mémoire obligatoire ; la notice indique la solennité à la cathédrale, sans créer de sous-calendrier.
- Les entrées absentes du calendrier moteur ont été ajoutées d’après le fascicule. L’entrée préexistante du 18 août, absente de ce document, est conservée. Le rang préexistant de saint Aptone n’est pas modifié : le tableau fourni ne le qualifie pas.
- Le calendrier reste marqué incomplet dans cette PR : la mise à jour ne change pas la disponibilité du diocèse dans le sélecteur.

## Liturgie des Heures

- Treize célébrations ont leurs lectures, répons et oraisons propres. Pour saint Ausone et saint Cybard, les parties propres des autres Heures sont aussi transcrites. Pour la dédicace, le fascicule prescrit le commun. Les lectures facultatives de l’appendice n’ont pas été ajoutées comme choix si aucun office ne les appelle explicitement.
- Pour saint Cybard, le Te Deum et les premières vêpres apparaissent au rang de solennité. Les premières vêpres reprennent celles du jour, avec l’oraison de solennité. Les petites heures reprennent la férie au rang de mémoire ; au rang de solennité elles prennent les psaumes 119–121 sous l’antienne propre, la lecture et l’oraison du fascicule.
- Le moteur ne distingue pas encore, selon le rang, les deux libellés de l’oraison de saint Cybard pour les lectures, les laudes et les secondes vêpres ; ces trois offices gardent la formule de mémoire. Le versicule des lectures de saint Ausone ne peut pas actuellement ajouter l’Alléluia selon le temps. Les variantes prises en charge utilisent les mécanismes existants ; aucune règle générale n’est ajoutée.

## Messe et lectionnaire

La confirmation romaine du 18 mai 1972 (prot. 138/72) porte sur le calendrier et les traductions des messes et offices propres. Voir [Notitiae 8 (1972), p. 205](https://www.cultodivino.va/content/dam/cultodivino/rivista-notitiae/1970/notitiae-08-%281972%29/Notitiae-075-1972.pdf#page=11) et [p. 211](https://www.cultodivino.va/content/dam/cultodivino/rivista-notitiae/1970/notitiae-08-%281972%29/Notitiae-075-1972.pdf#page=17). Ces pages ne donnent pas les formulaires ni les péricopes. Aucune lecture des Heures n’est recopiée dans la messe par déduction.

Le document *Lectionnaire propre du diocèse d’Angoulême – mis en forme* (14 pages) fournit les lectures d’Ausone et de Cybard (pp. 1–5), les collectes, et les formulaires propres d’Ausone et de Cybard (pp. 6–14). Les collectes de ce document se substituent à celles provisoirement tirées des Heures. Les conclusions abrégées sont développées selon le destinataire de la prière ; les paragraphes des lectures et les strophes des psaumes restent distincts. La préface propre d’Ausone est transcrite sans le début du Sanctus, déjà affiché par le missel. La dédicace garde les textes de son commun ; aucune prière propre n’est donnée pour les bienheureux du 18 août.

Le fascicule prescrit les lectures de la férie pour les mémoires. Pour Cybard, `readingsOnlyAtSolemnity` réserve l’ensemble des lectures propres au rang de solennité : le moteur applique le filtre de rang commun à la détection des choix et à l’export de la messe (voir [Mende](propre-mende.md)). Il utilise le rang effectif, y compris « Solennité locale » ; sans rang connu, les lectures réservées restent masquées. La rubrique du fascicule vise Angoulême et les églises dont le saint est titulaire ; aucun nouveau territoire ni rang n’est ajouté au calendrier.
