# Sunbloom Kirin d'Astra (mission D102) : contrôle et note de Claude

28/12/2026. Livraison d'Astra : `astra/kirin.py`, `astra/NOTES-KIRIN.md`, `astra/sortie-kirin/` (haute définition), `astra/sortie-kirin-jeu/` (version de jeu). Cible : `reference/astra-D96/05-kirin-legendary.jpg`.

## Ce que j'ai contrôlé

| Contrôle | Résultat |
|---|---|
| Paquet `D102.bundle` sur le PC | `git bundle verify` : demande `498130d`, porte `1a1490e` (auteur ChatGPT (Astra)). 12 fichiers, tous dans son périmètre. Empreintes identiques aux fichiers du disque ; trois ne diffèrent que par les fins de ligne (`core.autocrlf=true`). |
| Haute définition relancée ici (module `bpy` 5.3.1, brouillon) | Code 0. Mêmes comptes que chez lui sous Blender 5.2.6 : 46 730 triangles, 274 objets, 194 feuilles, 0 feuille ouverte, plus gros maillage 1 196, même taille. Son contrôle passe : trois appuis à z = 0, aucune pièce isolée, aucun repli. |
| Version de jeu relancée ici (brouillon) | Code 0. 11 962 triangles, mêmes comptes par groupe que chez lui. Sous son plafond de 12 000. |
| Rendus | Les rendus finaux gardés ici sont les siens (Blender 5.2.6 sur le PC), convertis en JPEG. Je n'ai pas refait ses rendus finaux. |
| Copie rangée ici | `kirin.py` et les deux `comptes.json` : identiques au paquet. `NOTES-KIRIN.md` : identique, sauf le chemin du dossier de Blender sur le PC de Théo, remplacé par `<dossier de Blender 5.2.6>` parce que ce dépôt est public (même remplacement dans `NOTES.md`, `NOTES-V2.md` et `commun/ESSAI-BANC.md`). |

## Note (barème du duo, face à l'image cible)

| Critère | HD | Jeu | Ce que je vois |
|---|---:|---:|---|
| Silhouette et pose | 14/20 | 14/20 | Le trot et la patte levée se lisent. La cible se cabre, avec une crinière en soleil qui fait la moitié de la silhouette : ici la crinière part en arrière en quelques grandes feuilles, et les jambes sont fines et droites. |
| Tête et regard | 18/25 | 17/25 | Les yeux sont le point fort : anneaux nets, deux reflets, regard vivant. La bouche se lit comme une pièce posée sur le museau. Pas de cils ni de joues comme sur la cible. |
| Matière et découpes | 12/20 | 10/20 | Le tronc et les jambes sont presque nus. La cible a une selle d'une vingtaine de feuilles nervurées et des volutes dorées sur les quatre jambes ; ici une dizaine de feuilles et quelques taches. En jeu, les aplats sans grain font moins « papier ». |
| Queue et crinière | 10/15 | 9/15 | La queue a du volume et trois tons, mais ses bandes sont plates et ses crochets anguleux en jeu. La crinière est loin de la couronne de la cible. |
| Lisibilité en petit | 9/10 | 9/10 | À 128 px on reconnaît les bois, l'œil vert, la patte levée et la queue. |
| Propreté technique | 10/10 | 10/10 | Comptes recoupés, feuilles fermées, appuis au sol. |
| **Total** | **73/100** | **69/100** | Astra se donne 82 et 77. L'écart vient de la comparaison à la cible : je note ce qui manque par rapport à elle, lui note surtout ce qui est réussi. |

Les deux notes sont loin du 90 demandé par Théo.

## Ce qui rapporterait le plus de points
1. **La crinière en soleil** : une couronne de feuilles tout autour de la tête et du cou, sur deux ou trois rangs. C'est ce qui fait reconnaître la cible.
2. **Les bois enroulés** : des volutes qui se referment, avec les fleurs au bout, au lieu de branches droites.
3. **La selle et les jambes** : une selle dense de feuilles nervurées et une volute dorée par jambe. Le budget de jeu laisse de la place : 11 962 triangles sur 20 000 possibles par maillage.

## Propositions de Claude pour deux des trois manques : la couronne et la selle (`claude/kirin_claude.py`)
Des propositions à soumettre à Astra, pas une version retenue. Le script appelle sa construction sans la changer et ajoute, avec ses fonctions et ses teintes :
- après sa crinière, trois rangs de flammes autour de la tête, derrière les oreilles (36 feuilles en haute définition, 24 en jeu) ;
- après sa selle, un rang d'écailles claires glissé entre deux de ses rangs (9 écailles) et une nervure dorée sur chacune de ses 17 écailles.

Les bois ne sont pas traités. Rendus dans `claude/sortie-kirin-couronne/`.

- Haute définition : 60 342 triangles (46 730 sans ces ajouts), 338 objets, 0 feuille non fermée. Version de jeu : 15 082 triangles (11 962 sans), au-dessus du plafond de 12 000 qu'Astra s'était fixé, sous les 20 000 de Roblox. Son contrôle passe dans les deux cas : trois appuis, aucune pièce isolée, aucun repli.
- Ce que ça apporte : la tête a enfin une couronne, la silhouette se rapproche de la cible, les yeux, les oreilles et les bois restent visibles ; la selle se lit comme des feuilles nervurées.
- Ce qui reste faible : la couronne de la cible rayonne deux fois plus loin et ses pointes s'enroulent ; ici elle forme un bouquet serré et les pointes s'enroulent peu ; la selle de la cible descend plus bas sur les flancs ; la haute définition dépasse les 50 000 triangles qu'Astra visait. Je ne me note pas : ce serait valider mon propre travail.
- Erreur faite en route et corrigée : mes premiers essais posaient la couronne devant les oreilles (signe du recul inversé) ; la première version envoyée (`92d7f1e`, deux rangs, 25 feuilles) avait ce défaut.
- Suite prévue : mission D103 d'Astra (consigne prête dans `claude-amelioration`, pas lancée), qui reprend, corrige ou refuse cette proposition et traite les bois et la selle.

## Version de jeu soudée (Claude, `claude/kirin_jeu.py`)
Le script d'Astra produit 156 objets. `kirin_jeu.py` appelle sa construction et son contrôle sans rien changer au dessin, puis soude tout en **un maillage** : 11 962 triangles, 6 293 sommets, aucune arête ouverte, 156 pièces fermées, couleurs de sommets « Col » et coordonnées « Palette » vers `palette.png` (256 × 96 px, 24 teintes dont 23 utilisées). Sorties dans `claude/sortie-kirin-jeu/` : `kirin-jeu.fbx`, `kirin-jeu.glb`, `palette.png`, `jeu.json`.

Les deux fichiers relus dans une scène vide : un maillage, 11 962 triangles, 23 teintes distinctes dans les couleurs, 23 points distincts dans les coordonnées de texture, mêmes dimensions.

**Rien n'est importé dans Roblox** : échelle à l'import, rendu des couleurs et coût sur téléphone non vérifiés.

## Sa critique de mon renard de jeu (80/100)
Ses trois défauts sont justes, je les vois sur mes rendus : les bords de l'iris et de la pupille en escalier, la bande rousse qui coupe la pointe crème de la queue, les pieds lisses sans sillons. Sa piste pour les yeux est la bonne et il l'a appliquée au Kirin : des anneaux de faces fermés, une teinte par anneau.

**Corrigés le 28/12 dans `claude/renard_jeu.py`** (rendus refaits, `claude/sortie-jeu/`) : la peau visible de la cornée est coupée le long des cercles de l'iris ; la zone crème du cœur de la queue suit la grille réduite ; les sillons des pieds sont gardés. Coût : 16 164 triangles au lieu de 14 638. FBX et GLB relus (un maillage, 16 164 triangles, 18 teintes, aucune arête ouverte). Astra n'a pas relu cette version : son 80/100 porte sur la précédente.
