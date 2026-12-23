# Préséance

origine: https://liturgie.catholique.fr/wp-content/uploads/sites/11/2019/02/Table-des-préséances-des-jours-liturgiques.pdf

1. Triduum pascal de la Passion et de la Résurrection du Seigneur.

2. Nativité du Seigneur, Épiphanie, Ascension et Pentecôte. Dimanches de l’Avent, du Carême et de Pâques. Mercredi des Cendres. Jours de la semaine sainte, du lundi au jeudi inclus. Jours de l’octave de Pâques.

3. Solennités du Seigneur, de la bienheureuse Vierge Marie, des saints inscrits au calendrier général. Commémoration de tous les fidèles défunts.

4. Les solennités propres, à savoir :
   a) solennité du patron principal du lieu, de la ville ou de la cité ;
   b) solennité de la dédicace et de l’anniversaire de la dédicace de l’église propre ;
   c) solennité du titulaire de l’église propre ;
   d) solennité du titulaire, du fondateur, ou du patron principal de l’ordre ou de la congrégation.

5. Les fêtes du Seigneur inscrites au calendrier général.

6. Les dimanches du temps de Noël et les dimanches du Temps ordinaire.

7. Les fêtes de la bienheureuse Vierge Marie et des saints du calendrier général.

8. Les fêtes propres, à savoir :
   a) la fête du patron principal du diocèse ;
   b) la fête de l’anniversaire de la dédicace de la cathédrale ;
   c) la fête du patron principal de la région ou de la province, de la nation, d’un territoire plus vaste ;
   d) la fête du titulaire, du fondateur, du patron principal de l’ordre ou de la congrégation et de la province religieuse, restant sauf ce qui est prescrit au n° 4 ;
   e) les autres fêtes propres à une église ; les autres fêtes inscrites au calendrier d’un diocèse, d’un ordre ou d’une congrégation.

9. Les féries de l’Avent, du 17 au 24 décembre inclus. Les jours dans l’octave de Noël. Les féries de Carême.

10. Les mémoires obligatoires du calendrier général.

11. Les mémoires obligatoire propres, à savoir :
    a) les mémoires du patron secondaire du lieu, du diocèse, de la région ou de la province religieuse ;
    b) les autres mémoires obligatoires inscrites au calendrier d’un diocèse, d’un ordre ou d’une congrégation.

12. Les mémoires facultatives, lesquelles cependant peuvent, de la manière particulière indiquée dans les Présentations générales du Missel romain et de la Liturgie des Heures, se faire également les jours dont il est question au n° 9. De la même façon, les mémoires obligatoires qui tombent occasionnellement dans les féries du Carême peuvent être célébrées comme mémoires facultatives.

13. Les féries de l’Avent jusqu’au 16 décembre inclus. Les féries du temps de Noël, du 2 janvier au samedi après l’Épiphanie. Les féries du Temps pascal, du lundi après l’octave de Pâques au samedi avant la Pentecôte inclus. Les féries du Temps ordinaire.\*/

## Coïncidences et reports

Normes universelles de l'année liturgique et du calendrier (NUALC), n. 5, 60 et 61.

- Plusieurs célébrations le même jour : on célèbre celle du rang le plus élevé. Une fête ou une mémoire empêchée est omise cette année-là (`office_detection.dart`).
- Une solennité empêchée par un jour de rang supérieur est reportée, non omise (`Calendar.transferImpededSolemnities()`, appelée par `calendarFill()` après l'application des lieux) :
  - au jour le plus proche, avant ou après, qui n'est pas de rang 1 à 8 ;
  - à distance égale, au jour suivant : le lundi, après un dimanche de l'Avent, du Carême ou de Pâques (n. 5) ;
  - deux solennités visant le même jour sont placées l'une après l'autre, dans l'ordre des dates.
  - Les solennités du calendrier général ont déjà leur date libre dans `common_calendar_definitions.dart` (saint Joseph, Jean-Baptiste, Pierre et Paul, Immaculée Conception, et l'Annonciation, seule exception à la règle du jour le plus proche : empêchée pendant la Semaine sainte ou l'octave pascale, elle va au lundi après le 2e dimanche de Pâques) ; en pratique le report concerne les solennités propres.
- Vêpres du jour et Iʳᵉˢ Vêpres du lendemain : celles du rang le plus élevé l'emportent, celles du jour à rang égal. Une fête ou une mémoire écartée par des Iʳᵉˢ Vêpres de rang 3 ou mieux n'est plus proposée (`vespersDetection()`).
