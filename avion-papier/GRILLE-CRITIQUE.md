# Grille de critique — sur 100 points

Demande de Théo du 27/12/2026 : des critiques dures mais réalistes. 100 % doit être atteignable, et 100 % ne doit pas vouloir dire « un jeu qui démarre » mais « un bon jeu ».

Règles de notation, pour Claude comme pour Astra :

- **Un point ne s'accorde qu'avec une preuve** : sortie de test, mesure, capture d'écran, essai chronométré. Sans preuve, zéro, et la ligne est marquée « à vérifier ».
- Celui qui a produit ne se note pas : l'autre note.
- Les seuils viennent de l'étude de marché (`ETUDE-MARCHE.md`) ou de la documentation de Roblox, pas d'un goût personnel. Un constat de goût se note à part, sans points.
- Chaque point perdu est accompagné de ce qu'il faut changer pour le regagner.
- **Seuils** : 100 = tout est prouvé. « Montrable à Théo » = au moins 85, avec aucune ligne des parties A et B à zéro. En dessous de 70 : pas montrable.

## A. Première minute — 15 points
Signal de Roblox : départ pendant la première session, sous 60 s et sous 180 s (étude § 7).

| N° | Critère | Points | Preuve |
|---|---|---|---|
| A1 | Un nouveau joueur obtient sa première créature en moins de 60 secondes, sans lire d'aide | 5 | trois essais chronométrés dans Studio avec un profil neuf |
| A2 | Aucune erreur dans la console du serveur ni du client pendant les cinq premières minutes | 4 | sortie de la console |
| A3 | Le prochain geste à faire est toujours indiqué jusqu'au premier achat d'avion | 3 | captures de chaque étape |
| A4 | Tout se fait au pouce : aucune cible tactile sous 44 px, rien de caché à 390 px de large | 3 | essai dans le simulateur d'appareils |

## B. Boucle de jeu — 20 points
Boucle commune aux douze succès récents du format (étude § 4).

| N° | Critère | Points | Preuve |
|---|---|---|---|
| B1 | La boucle complète se joue sans blocage : lancer, vol, atterrissage, éclosion, enclos, encaissement, achat, entraînement, renaissance | 6 | essai en jeu, une capture par étape |
| B2 | Un lancer complet, de l'appui au retour sur le terrain, dure moins de 30 secondes dans les zones 1 à 3, et l'éclosion peut se passer | 4 | chronométrage |
| B3 | L'adresse est récompensée : un lancer « PERFECT » va au moins 15 % plus loin qu'un lancer moyen, chaque anneau ajoute de la distance | 4 | test des formules et essai en jeu |
| B4 | Les éclosions à partir de « Epic » ont une mise en scène différente des éclosions communes | 3 | captures |
| B5 | Le vol se pilote au clavier, à la manette et au tactile | 3 | essai de chaque mode |

## C. Progression et équilibrage — 20 points
Palier de 19 minutes de session, retombée du format après deux mois (étude § 6 et § 7).

| N° | Critère | Points | Preuve |
|---|---|---|---|
| C1 | Les huit jalons du § 5 de la conception sont tenus par le joueur moyen | 8 (un par jalon) | rapport du simulateur |
| C2 | Aucun mur : jamais plus de cinq minutes de revenu avant le prochain achat utile | 4 | rapport du simulateur |
| C3 | Tout le contenu existe et s'obtient : 8 zones, 50 espèces, 12 avions, 4 tailles, 4 mutations | 4 | test qui parcourt le catalogue, planche des créatures |
| C4 | Trois heures simulées ne suffisent pas à tout finir ; la première renaissance arrive entre 90 et 150 minutes | 4 | rapport du simulateur |

## D. Ce qui fait revenir — 15 points
Roblox mesure les jours de jeu sur 28 jours et le jeu entre amis (étude § 7).

| N° | Critère | Points | Preuve |
|---|---|---|---|
| D1 | Gains hors ligne justes et plafonnés | 3 | tests |
| D2 | Récompense du jour avec série, en jours UTC, sans double réclamation | 3 | tests |
| D3 | Paliers de temps de jeu, dont celui de 20 minutes | 3 | tests et capture |
| D4 | Index complet avec bonus de zone | 2 | tests et capture |
| D5 | Trois quêtes par jour, réclamables une fois | 2 | tests |
| D6 | Bonus entre amis et événements de serveur visibles en jeu | 2 | essai en jeu |

## E. Solidité — 15 points

| N° | Critère | Points | Preuve |
|---|---|---|---|
| E1 | Tous les tests des règles passent, et chaque règle a au moins un test de refus | 5 | sortie de la commande de tests |
| E2 | Rien de ce que le client envoie n'est cru : chaque entrée du client a un test qui envoie une valeur fausse | 4 | liste des entrées et tests |
| E3 | Sauvegarde : verrou de session, pannes du DataStore, fermeture du serveur | 3 | tests |
| E4 | Performances : 60 images par seconde sur le PC d'essai, moins de 15 000 pièces chargées, pas de fuite sur dix minutes | 3 | mesures dans Studio |

## F. Apparence et clarté — 15 points
Vignette et titre : premier signal de l'algorithme (étude § 7).

| N° | Critère | Points | Preuve |
|---|---|---|---|
| F1 | Chacune des huit zones se reconnaît sur une seule capture : couleur dominante, repère, sol | 4 | huit captures |
| F2 | Les 50 créatures se distinguent les unes des autres et on reconnaît l'animal | 4 | planche de contrôle, une ligne par créature jugée |
| F3 | Interface lisible : texte d'au moins 14 px, contraste d'au moins 4,5 pour 1, aucun chevauchement | 3 | captures à 390 px et à 1920 px |
| F4 | L'icône et la vignette montrent le geste (l'avion) et une créature rare | 2 | les deux images |
| F5 | Sons du lancer, de l'anneau, de l'éclosion et de l'achat ; musique que le joueur peut couper | 2 | essai en jeu |

## Feuille de notes

| Date | Qui note | Version notée | A /15 | B /20 | C /20 | D /15 | E /15 | F /15 | Total | Points perdus les plus graves |
|---|---|---|---|---|---|---|---|---|---|---|
