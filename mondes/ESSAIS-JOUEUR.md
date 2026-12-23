# Tout ce qu'un joueur peut faire, et ce qui l'a essayé

Trois sortes d'essais. **Robot du jeu** : le vrai code du jeu, dans un Roblox simulé, pour chaque monde. **Robot de la visite** : la page du navigateur. **Vrai Roblox** : Studio, par l'agent relié au PC ; lui seul prouve le résultat.

| Ce que fait le joueur | Robot du jeu | Robot de la visite | Vrai Roblox |
|---|---|---|---|
| Toucher chaque bouton visible, menus ouverts ou non, sans ordre | ✔ | ✔ | à essayer |
| Actionner chaque objet à portée, appui double compris | ✔ | ✔ | à essayer |
| Monter, descendre, remonter vite de suite | ✔ | ✔ | à essayer |
| Être assis au bon endroit, monture face à la route | ✔ | ✔ | réussi le 23/12 (`a698429`) : cheval, oie, pingouin. Barque et voiture à essayer |
| Ouvrir l'aile en selle, en barque, sur la tyrolienne | ✔ | en selle | à essayer |
| Voyager par la carte en barque, en selle, avec l'aile | ✔ | ✔ | à essayer |
| Nager loin du bord, tomber de haut | ✔ (posé dans l'eau) | ✔ | à essayer |
| Mourir en selle, en vol, en barque, en portant un œuf, la ligne à l'eau | ✔ | sans objet | à essayer |
| Insister sur les boutons une fois mort | ✔ | sans objet | à essayer |
| Partir en plein geste et revenir | ✔ | ✔ (page rouverte) | à essayer |
| Acheter sans argent, avec trop d'argent | ✔ | ✔ | à essayer |
| Voler un œuf : fuir, hésiter, se faire rattraper | ✔ | ✔ | rapporté le 23/12 dans `oasis-oeufs` ; volé, rapporté et éclos dans `lavande-oeufs` et `boreal-oeufs`. Se faire rattraper : à essayer |
| Tricher : demandes absurdes, rafales, déplacements impossibles | ✔ | sans objet | non |
| Jouer à deux au même endroit, voler son voisin | ✔ | sans objet | à essayer (deux joueurs) |
| Jouer au téléphone : boutons assez grands, rien ne se chevauche | ✔ (mise en page calculée) | ✔ | à essayer (émulateur) |
| Payer avec de vrais Robux | reçu simulé | sans objet | jamais fait, demande l'accord du propriétaire |

Relancer : `MONDES=pastel-jardin lune run pipeline/test mondes "imprévisible"`, et `node mondes/visite/essai-imprevu.mjs pastel-jardin`. `GRAINE=5` change la suite de gestes, `GESTES=1000` l'allonge.

## Le même essai dans le vrai Roblox

`mondes/studio/essai-joueur.luau` refait ces gestes avec la vraie physique, en trois à quatre minutes.

1. Ouvrir le monde dans Studio et lancer un essai (Play).
2. Attendre l'arrivée du personnage, puis exécuter le fichier entier côté client.
3. Ne rien toucher. Prendre une capture quand la console affiche 📸.
4. Lire la dernière ligne : `[Essai] FIN : … ✔, … ✖`. Chaque ✖ dit le geste et ce qui n'allait pas.

Ce que les robots du dépôt ne voient pas : la physique de Roblox (heurter, glisser, rester coincé), l'image réelle, le retard du réseau.
