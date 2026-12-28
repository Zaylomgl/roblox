# Animaux : trois essais de style à comparer

Préparé dans la nuit du 27 au 28/12/2026 pour Théo. **Aucun style n'est choisi ici** : c'est à Théo de décider. Planche : `comparaison-styles-animaux.jpg` (le même lapin et le même renard dans chaque style, plus leur vignette à 96 px, la taille d'une carte du jeu). Script : `../styles_animaux.py`. Mesures : `comptes-styles.json`.

## Planche unique du 28/12/2026 : la même scène dans les trois styles

`planche-styles.jpg` montre la même petite scène du jeu (lapin, renard, avion en papier, arbre, sapin, buisson, rocher, champignon, barrière, nuage) dans les trois styles, avec la même caméra et la même lumière. Script : `../styles_scene.py`. Les animaux et les décors sont ceux des deux planches de la nuit, sans retouche ; seul l'avion est nouveau (une version simple par style).

| | A — Rond et lisse | B — Cube | C — Papier plié |
|---|---|---|---|
| Triangles de la scène entière (mesurés, `comptes-scene.json`) | 46 754 | 27 828 | 1 422 |

Ce sont des rendus Blender : rien n'est dans le jeu, et rien ne dit encore comment chaque style se comportera dans Roblox (non vérifié). **Aucun style n'est choisi ici.**

## Ce qui est mesuré

| | A — Rond et lisse | B — Cube | C — Papier plié |
|---|---|---|---|
| Triangles du lapin (tel que rendu) | 15 360 | 9 996 | 544 |
| Triangles du renard (tel que rendu) | 13 624 | 8 832 | 572 |
| Pièces assemblées par animal | 16 à 18 | 17 | 12 à 17 |
| Formes de base | sphères lissées | cubes aux arêtes arrondies | facettes planes, sans lissage |

- Les chiffres de A et B sont ceux du rendu, volontairement fin. Calcul, pas rendu : avec des sphères deux fois moins découpées (16 segments au lieu de 32), une sphère passe de 960 à 224 triangles, soit environ 3 600 triangles pour le lapin A. Le résultat à l'écran n'a pas été rendu à ce réglage.
- Limite du jeu pour mémoire : la grille demande moins de 15 000 pièces chargées ; 30 animaux visibles au plus sur un terrain plein de six enclos côté joueur (`GRILLE-CRITIQUE.md`, relecture D86).

## Ce qui change selon le style

| Question | A — Rond et lisse | B — Cube | C — Papier plié |
|---|---|---|---|
| Lien avec le thème « avion en papier » | aucun lien particulier | aucun lien particulier | reprend le pliage des avions |
| Travail pour 50 animaux | chaque espèce demande des formes propres (museau, oreilles, queue) | un gabarit commun (un cube, quatre pattes) et des détails par espèce | chaque espèce demande un pliage propre |
| Mutations (doré, arc-en-ciel, origami) | changement de matière | changement de matière | la mutation « origami » ne se distinguerait plus de l'animal normal : à repenser |
| Tailles (mini à géant) | mise à l'échelle | mise à l'échelle | mise à l'échelle |
| Vignette à 96 px (voir la planche) | yeux et joues visibles | yeux visibles, silhouette carrée pour tous | silhouette plus fine, yeux petits |

La dernière ligne est une lecture de la planche par Claude, pas une mesure : à juger par Théo sur l'image.

## Ce qui est pareil pour les trois
- Ce sont de vrais modèles (Blender), plus des assemblages de pièces de base comme aujourd'hui. Pour entrer dans le jeu, ils doivent être mis en ligne sur le compte Roblox de Théo (gratuit, modération de Roblox) : **accord de Théo toujours attendu**.
- Rien n'a été essayé dans Roblox : rendu, couleurs et coût réel dans le moteur sont **non vérifiés**.
- Aucune donnée de marché ne départage ces styles : l'étude (`ETUDE-MARCHE.md`) ne mesure pas le style graphique des jeux.

## Ce qu'il reste à faire après le choix
1. Refaire le lapin et le renard au propre dans le style retenu, avec leurs variantes de taille et de mutation.
2. Les importer dans Studio et les regarder dans le jeu avant d'en faire cinquante.
3. Décliner les 50 espèces, zone par zone.
