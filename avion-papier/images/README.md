# Images du jeu

Produites par Astra (mission D85, 27/12/2026) avec son outil de génération d'images, regardées une par une et nommées par Claude.

| Fichier | Usage | Contrôle de Claude |
|---|---|---|
| `icone.jpg`, `icone-512.jpg` | icône du jeu | gardée : avion et créature lisibles en petit, aucun texte |
| `vignette-vol.jpg` | vignette : le vol et les anneaux | gardée (deuxième essai d'Astra, trois anneaux) ; le premier essai, à quatre anneaux, est écarté |
| `vignette-eclosion.jpg` | vignette : l'éclosion | gardée |
| `sol-*.jpg` | texture du sol de chaque zone, 1 024 px | gardées ; bords raccordés par Claude par fondu enchaîné (premier essai faux, refait) : l'écart entre le bord gauche et le bord droit passe de 1,0 à 3,0 niveaux à 0,3 à 1,1, soit l'écart entre deux colonnes voisines |
| `papier-cahier.jpg`, `papier-journal.jpg`, `papier-etoiles.jpg` | papier des avions | gardées |
| `papier-origami.jpg` | papier de l'avion Origami Swift | gardé le second essai ; Astra signale un raccord visible, sans effet sur une aile (la texture n'y est pas répétée) |

Les vignettes ont été réduites à 1 536 px pour le dépôt ; les originaux (1 672 × 941) sont sur « ofc » dans le dossier de la session Codex `01a2b8f8`.

Pas encore fait : l'envoi de ces images sur Roblox (il faut Roblox Studio), puis leurs identifiants dans le code.

## Textures d'effets (`effets/`)
Douze textures dessinées par Astra (mission D89 du 27/12/2026), contrôlées par Claude sur une planche : étincelle, halo, étoile, fumée, onde, rayons, trait de vitesse, confetti, plume, cœur, pièce, éclat. Le fond noir a été changé en transparence et la taille ramenée à 256 px. Elles ne sont pas encore dans le jeu : il faut d'abord les mettre en ligne sur le compte Roblox pour obtenir leurs identifiants (`Effets.luau` utilise en attendant les textures intégrées de Roblox).
