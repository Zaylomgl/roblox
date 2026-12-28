# Travail terminé

## 2026-12-28 — Le Sunbloom Kirin en papier découpé, haute définition et version de jeu (`modeles/duo-renard/`)
- `astra/kirin.py` (Astra, mission D102) : un seul script pour les deux versions. Haute définition : 46 730 triangles, 274 objets, 194 feuilles fermées. Version de jeu (argument `jeu`) : 11 962 triangles, 156 objets. Son contrôle passe : trois appuis au sol, aucune pièce isolée, aucun repli. Relancé par Claude sous `bpy` 5.3.1 : mêmes comptes que chez lui sous Blender 5.2.6.
- `claude/kirin_jeu.py` (Claude) : appelle la construction d'Astra sans la changer, puis soude tout en **un maillage de 11 962 triangles** (aucune arête ouverte, 156 pièces fermées), couleurs de sommets et coordonnées de texture vers `palette.png` (256 × 96 px, 24 teintes). Sorties dans `claude/sortie-kirin-jeu/` : `kirin-jeu.fbx`, `kirin-jeu.glb`, `palette.png`, `jeu.json`, rendus du banc. FBX et GLB relus dans une scène vide.
- Notes face à l'image cible (`reference/astra-D96/05-kirin-legendary.jpg`) : Astra se donne 82/100 en haute définition et 77 en jeu ; Claude lui donne **73 et 69** (`claude/NOTATION-KIRIN.md`). Il manque surtout la crinière en soleil, les bois enroulés et la selle dense. Loin du 90 demandé.
- Propositions de Claude pour deux des trois manques, à soumettre à Astra : `claude/kirin_claude.py` ajoute, sans toucher à son fichier, une couronne de 36 flammes sur trois rangs derrière les oreilles, puis une selle plus dense (9 écailles claires et 17 nervures dorées) ; 60 342 triangles en haute définition, 15 082 en jeu, son contrôle réussi ; rendus dans `claude/sortie-kirin-couronne/`. Pas une version retenue.
- Rendus d'Astra gardés en JPEG dans `astra/sortie-kirin/` et `astra/sortie-kirin-jeu/` ; ses notes renvoient à des PNG qui se refont avec le script.
- **Rien n'est importé dans Roblox** : échelle à l'import, rendu des couleurs et coût sur téléphone non vérifiés.

## 2026-12-28 — Version de jeu du renard en papier découpé (`modeles/duo-renard/claude/renard_jeu.py`)
- Reconstruit le renard fusionné d'Astra (67 600 triangles, 251 objets) sans toucher à ses fichiers : mêmes patrons avec moins de segments, familles de feuilles éclaircies, le tout soudé en **un maillage de 16 164 triangles** (limite de Roblox : 20 000 par maillage), 201 pièces fermées, aucune arête ouverte. Première version : 14 638 triangles.
- Couleurs portées de deux façons : couleurs de sommets, et coordonnées de texture vers `palette.png` (256 × 128 px, 19 teintes). L'iris et la pupille sont des aplats lus dans la rampe de l'œil d'Astra, en anneaux coupés le long des cercles.
- Sorties dans `claude/sortie-jeu/` : `renard-jeu.fbx`, `renard-jeu.glb`, `palette.png`, `jeu.json`, rendus du banc commun.
- Les trois défauts relevés par Astra (D102) sont corrigés : bords de l'iris en escalier (la peau visible de la cornée est coupée le long des cercles, +886 triangles), bande rousse dans la pointe crème de la queue (la zone de couleur du cœur de queue comptait les faces de la grille d'origine), pieds sans sillons (sillons gardés, +640 triangles). Planche avant/après montrée à Théo. **Astra n'a pas relu cette version : sa note de 80/100 porte sur la précédente.**
- L'objectif de 7 500 triangles donné par Astra n'est pas atteint, et la correction s'en éloigne : en dessous de 14 000 environ, la queue et les yeux se dégradent nettement. **Rien n'est importé dans Roblox** : échelle à l'import, rendu des couleurs et coût sur téléphone non vérifiés.

## 2026-12-28 — Aperçu des créatures hors Roblox (`essais/apercu.luau`, `modeles/apercu_blocs.py`)
- Écrit les pièces de chaque créature telles que le jeu les construit, puis les dessine avec Blender : `modeles/apercu/` (les 53 créatures, les huit nouvelles, les sept finitions). Ce ne sont pas des captures du jeu.
- A servi tout de suite : la coiffe du sphinx posée à l'aveugle sur deux oiseaux et une roue de paon cachée derrière son corps ont été vues et corrigées.

## 2026-12-28 — Créatures, finitions et événements tirés au sort : les règles d'Astra branchées dans le jeu
- Règles (Astra, mission D95, branche `codex/avion-papier-regles-v2`) : 53 espèces, trois finitions légères, sept événements avec leur chance. Contrôlées par Claude : 50 tests sur 50, simulateur relancé à l'identique.
- Serveur (Claude) : un tirage au sort toutes les dix minutes (`Regles.tirerEvenement`), annonce 15 s avant. Les fenêtres d'événement sont dans `Serveur/Fenetres.luau` (module pur) : un événement vaut sur [début, fin[, et son bonus de revenu reste dû à chaque profil pour ses seules secondes, même après un calcul en échec.
- Client (Claude) : `Partage/Bandeau.luau` choisit le bandeau (événement, annonce avec décompte, amis) ; identifiant inconnu ignoré, bandeau masqué à l'heure. L'index montre les 53 espèces (`Bestiaire.lignesIndex`).
- Bestiaire (Claude) : une recette provisoire pour chacune des huit nouvelles espèces, dont une roue pour le paon ; les finitions légères changent l'habillage d'une partie des pièces, sans lueur ni particules, et ne touchent pas aux pièces lumineuses. **Ce sont encore les créatures en blocs**, pas les modèles en papier découpé.
- Relecture d'Astra (D101), deux passages : 75/100 puis **83/100** (sur `a43f018`). Tous les constats vérifiés et corrigés (`RELECTURE-ASTRA-D101.md`, `REPONSE-RELECTURE-D101.md`, `RELECTURE-ASTRA-D101-TOUR2.md`, `REPONSE-RELECTURE-D101-TOUR2.md`). Après le deuxième passage (`baf3cc2`) : fenêtres gardées tant qu'un profil présent ne les a pas dépassées, une seule lecture de l'heure par opération, action refusée tant que les gains dus ne sont pas soldés. **`baf3cc2` n'a été relu par personne : la note reste 83.** Reste vrai : ni `Interface.luau` ni le panneau de l'index ne sont ouverts par un essai.
- Essais : `essais/evenements.luau` (nouveau, 183 contrôles sur les vraies règles), `essais/bestiaire.luau` (nouveau, 15 874 contrôles : index comparé au catalogue, 207 options de recette, 1 484 créatures, finitions pièce par pièce), événements dans `essais/demarrage.luau` avec les frontières de temps à travers le serveur et un mode serveur public à graine fixe ; mutations 30 sur 30, 11 sur 11 et 16 sur 16. `tout.sh` passe à dix étapes.
- Dans Studio : attributs `EssaiEvenement`, `EssaiPeriode` et `EssaiTirage` pour voir les événements un par un (`essais/PROCEDURE-STUDIO.md`, partie 8). **Rien n'a été vu dans le moteur.**

## 2026-12-28 — Le renard en vraie 3D, deux versions sur un banc commun (`modeles/duo-renard/`)
- `commun/presenter.py` (Claude) : même studio, mêmes caméras et mêmes mesures pour tous les animaux. Écrit `heros`, `tour` (huit angles), `petit` (128 px), `visage` (la tête de près) et `comptes.json` (triangles par groupe, feuilles, feuilles non fermées, plus gros maillage face à la limite Roblox de 20 000). Essayé avec Blender 5.2.6 sur le PC de Théo et avec le module `bpy` 5.3.1.
- `astra/renard_astra.py` (Astra, mission D93) : 59 788 triangles, 195 feuilles fermées, plus gros maillage 1 256. Relancé par Claude avec les mêmes comptes. Noté 78/100 par Claude (`claude/NOTATION-ASTRA.md`), 82 par Astra lui-même (`astra/NOTES.md`). C'est le meilleur des deux : tête, regard, pose.
- `claude/renard_claude.py` (Claude) : 65 722 triangles, 188 feuilles fermées, plus gros maillage 11 400. Corps lisse fait de volumes fondus, grandes feuilles posées dessus le long de lignes de sens, queue en bandes guidées par une courbe. Points forts : dos, flancs, queue de dos. À noter par Astra (mission D94).
- Rendus gardés en JPEG dans `*/sortie/` ; les PNG se refont avec les scripts.
- **Ce sont des versions haute définition** : plus de 200 objets et environ 60 000 triangles chacune. Aucune version de jeu, rien d'importé dans Roblox, rien vu dans le moteur.

## 2026-12-28 — Direction artistique des animaux proposée par Astra (mission D92)
- `modeles/reference/astra-D92/` : huit images d'Astra dans le style papier en couches (renard : héros, planche de modelage quatre vues, détails tête et queue, version Legendary avec effets ; hibou, tortue, pingouin, dragon), la planche envoyée à Théo, l'avis d'Astra tel quel et le contrôle de Claude.
- Astra note le renard de Claude 42/100 face à l'image de Théo, déconseille de produire les 50 animaux avec le générateur actuel, et recommande : un seul renard reconstruit en vraie 3D d'après ses images 1 à 3 (volume modelé, découpes dessinées, couches paramétriques), puis cinq anatomies, puis le reste. Budget de départ proposé : 7 500 triangles par animal, atlas de 1024.
- Contrôlé par Claude : chaque image regardée ; limite Roblox de 20 000 triangles par maillage, maillages fermés et épais, TripoSR (MIT, environ 6 Go) et licence de Blender vérifiés sur les pages officielles. Non vérifié : tout ce qui touche au moteur Roblox, rien n'y a été importé.
- **Ce sont des images, pas des modèles** : le style n'est pas encore choisi par Théo, et sa reproduction en 3D dans Roblox reste à démontrer.

## 2026-12-28 — Premier renard en papier en couches (rendu seulement)
- `modeles/renard_papier_couches.py` : un renard assis fait de pétales de papier posés en couches sur des volumes (corps, jabot, visage, oreilles, grande queue en volute doublée d'or), sur un socle avec herbe, feuilles et fleurs. Image : `modeles/essais/renard-papier-couches.jpg`. Mesuré : 558 objets maillés (feuilles de papier, mais aussi volumes internes, yeux, socle et accessoires : ce ne sont pas 558 feuilles) et 52 668 triangles pour la scène entière.
- C'est de la vraie 3D, pas une image générée, mais c'est un rendu Blender : rien n'est dans le jeu. Le visage et la pose restent en dessous de l'image d'exemple de Théo.

## 2026-12-28 — Renard poussé dans les trois styles (détails et effets), en rendu seulement
- `modeles/animaux_pousses.py` : le renard refait dans chaque style, en version détaillée et en version légendaire avec effets ; planche `modeles/essais/animaux-pousses.jpg` (essai de la veille, détaillé, légendaire). Triangles mesurés dans `modeles/essais/comptes-pousses.json`.
- Rendus Blender uniquement : rien n'est dans le jeu, un seul animal est fait, aucun style n'est choisi.

## 2026-12-28 — Animation de lancement (décollage « à l'élastique »)
- L'avion recule sur le pas de tir, se cabre et tremble (0,42 s), puis repart d'un coup (0,2 s) et rejoint le début de sa trajectoire ; la force suit la jauge. Courbes dans `Partage/Decollage.luau`, traduites en position, caméra et effets dans `VolClient`.
- Contrôlé hors Roblox : `essais/decollage.luau` (33 contrôles : bornes, continuité à 240 images/s, retour exact au départ) et `essais/client.luau` (recul réel de l'avion, pas de saut, reprise de la trajectoire). **Pas encore vu dans le moteur** : à juger dans Studio (`essais/PROCEDURE-STUDIO.md`, partie 3).

## 2026-12-28 — Le vol côté joueur tourne hors Roblox, erreurs et réapparitions comprises
- `essais/client.luau` fait tourner le vrai `VolClient` et la vraie `Eclosion` dans le moteur simulé : 13 scénarios (vol normal, erreur en vol, erreur dans l'éclosion, réapparition à quatre moments, avion posé d'office, doigt resté sur une flèche, restauration répétée ou partielle), 320 contrôles. Interface, effets, sons, réseau et créatures sont doublés (`essais/doublures/`).
- Corrections de la relecture indépendante du 28/12 : registre de ménage commun (`Partage/Menage.luau`), anneaux du vol détruits après une erreur, traits de vitesse et flèches tactiles remis à zéro, écoute de l'appui de l'éclosion débranchée, restauration en étapes protégées. Onze mutations détectées sur onze (`essais/mutation-client.sh`).
- Pannes volontaires pour Studio : `Client/Essais.luau` (attribut `EssaiPanne`, sans effet dans un jeu publié).

## 2026-12-28 — Planche de choix du style : la même scène dans les trois styles
- `modeles/styles_scene.py` rend la même petite scène (lapin, renard, avion, arbres, buisson, rocher, champignon, barrière, nuage) en rond, en cube et en papier plié : `modeles/essais/planche-styles.jpg`. Triangles mesurés par scène : 46 754, 27 828 et 1 422. Aucun style n'est choisi.

## 2026-12-27 — Contrôles hors Roblox du jeu regroupés et lancés par la validation automatique
- `sh avion-papier/essais/tout.sh` lance tout, dans l'ordre : règles (44 tests d'Astra), guide (28), pose du pilote (24, quatre orientations) et sa mutation, lint et formatage, construction Rojo, essai de démarrage dans le moteur simulé. Option `--mutations` : seize règles cassées une à une sur une copie, toutes détectées (six le 27/12 au soir, seize le 28/12 à 03 h 40).
- La validation GitHub (`valider`) lance désormais ce script. **Avant ce jour, elle ne contrôlait que la Fabrique de jeux, pas ce jeu** : un « vert » d'avant ne disait rien de l'avion en papier.
- L'essai de démarrage juge maintenant le résumé reçu par le joueur et la fiche enregistrée (argent, puissance, lancers, collection) sur trois vols (posé au maximum, posé avec un anneau, sans retour du joueur), trois joueurs (amis présents) et la frontière des 21 actions du serveur.
- Le serveur annonce les distances (une par nombre d'anneaux) et la durée du vol ; la pose du pilote tient dans `Partage/Pose`. Rien de cela n'est vu dans le moteur réel.

## 2026-12-27 — Premier essai dans Roblox Studio et relecture d'Astra (D86)
- Le jeu tourne dans Studio sur « ofc » : boucle complète sans erreur de console (vol de 63 puis de 2 009 studs, éclosion, enclos, encaissement, entraînement, cadeaux, sept panneaux). Fenêtre réduite : rien de ce qui se voit en 3D n'est encore vérifié.
- Corrections tirées de l'essai : interface sous la barre de Roblox, tableau des joueurs masqué quand un panneau est ouvert, objectif et guide revus, panneaux redessinés seulement si leur contenu change, essais muets (`EssaiMuet`), crochet d'essai réservé à Studio (`ServerStorage.EssaiStudio`).
- Relecture d'Astra : 26/100 prouvés, deux bloquants corrigés (sauvegarde en mémoire hors Studio, billet de vol après une panne de pose), détail dans `REPONSE-RELECTURE.md`. Ses changements (prix des places 8 à 10, champ `vente`) sont fusionnés : 44 tests réussis.
- Douze sons du compte « Roblox » référencés (`SONS.md`), jamais écoutés.

## 2026-12-27 — Première version complète du code (pas encore essayée dans Roblox Studio)
- Règles, catalogue, profil, sauvegarde, 43 tests et simulateur d'équilibrage : Astra (`src/Partage/Catalogue|Formules|Regles|Profil.luau`, `src/Serveur/Noyau/Sauvegarde.luau`, `tests/`, `outils/`). Contrôlé par Claude : tests relancés (43 sur 43), `selene` et `stylua` propres, rapport d'équilibrage régénéré à l'identique.
- Monde de 8 zones bâti au démarrage (4 632 pièces), 6 terrains, vol piloté avec anneaux, éclosion, enclos dessinés chez chaque client, interface (7 panneaux), guide des premières minutes, ambiance par zone : Claude (`src/Serveur/`, `src/Client/`, `src/Partage/Bestiaire|Hangar|Ambiances|Reseau|Textes.luau`).
- Les 50 créatures et les 12 avions sont faits de pièces simples, sans aucun fichier importé.
- `essais/demarrage.luau` : le serveur démarre dans le moteur simulé du dépôt, un joueur vole, s'entraîne, encaisse, part ; les demandes fausses sont refusées. Commandes : `rojo build avion-papier -o /tmp/avion-papier.rbxl` puis `lune run avion-papier/essais/demarrage /tmp/avion-papier.rbxl`.
- **Non vérifié** : tout ce qui demande le vrai moteur (physique du siège, caméra, interface, sons, téléphone). Les sons n'ont pas encore d'identifiant.

## 2026-12-27 — Étude de marché et conception
- `ETUDE-MARCHE.md` : photo des classements officiels (1 631 jeux, 26 classements, 5 appareils), parts par genre, jeux récents, votes, revenus, retours, signaux de recommandation de Roblox.
- `recherche/` : scripts pour refaire la photo (`collecte.py`) et les tableaux (`analyse*.py`), données du 27/12/2026.
- `CONCEPTION.md` : boucle, contenu, objectifs d'équilibrage, contrat des modules entre Claude et Astra.
