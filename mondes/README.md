# Les mondes ouverts

Des jeux sur un vrai relief Roblox (montagnes, mer, forêts), tous portés par le même moteur : dix
écrits un par un, et ceux que [la fabrique de mondes](fabrique/README.md) ajoute toute seule. Les choix
viennent de [la recherche](../recherche/rapport-revenus-et-decors.md).

## Cinq jeux pensés pour plaire

| Jeu | Ce qu'on y fait | Jeu à succès dont il reprend l'idée | |
|---|---|---|---|
| 🦖 Steal A Dino Egg (`dinos`) | Voler un œuf, fuir la mère, faire éclore, gagner de l'argent, viser un nid plus loin | Steal An Egg | [aperçu](apercus/dinos.jpg) |
| ⛏️ Mine & Forge Legends (`mine`) | Piocher, forger une pièce de qualité tirée au sort, vendre, descendre | The Forge | [aperçu](apercus/mine.jpg) |
| 🎣 Lagoon Fishing Tales (`peche`) | Lancer, ferrer au bon moment, 25 espèces, cinq îles | Fisch, Fish It! | [aperçu](apercus/peche.jpg) |
| 🔥 Survive The Dark Forest (`nuits`) | À plusieurs : nourrir le feu, sauver quatre campeurs, éviter la Bête la nuit | 99 Nights in the Forest | [aperçu](apercus/nuits.jpg) |
| 🏙️ Sunny Bay City Life (`ville`) | Choisir une maison, cinq métiers, une voiture | Brookhaven | [aperçu](apercus/ville.jpg) |

Seule l'idée générale est reprise : noms, décors, règles et code sont à nous.

## Cinq grands paysages à explorer

4096 studs de côté chacun, dix lieux à découvrir, trente éclats cachés, un cheval, une aile
pour planer, le jour et la nuit, des animaux.

| Monde | Paysage | |
|---|---|---|
| Fjords Of The North (`fjord`) | Bras de mer, montagnes enneigées, sapins, église en bois | [aperçu](apercus/fjord.jpg) |
| Red Canyon Frontier (`canyon`) | Falaises rouges en strates, arches, oasis | [aperçu](apercus/canyon.jpg) |
| Lost Jungle Lagoon (`jungle`) | Forêt dense, pitons, temple, lagon | [aperçu](apercus/jungle.jpg) |
| Maple Valley (`automne`) | Érables rouges et or, rivière, sanctuaire | [aperçu](apercus/automne.jpg) |
| Ash & Ice Island (`volcan`) | Volcan, coulée de lave, glacier, plage noire | [aperçu](apercus/volcan.jpg) |

## Les mondes de la fabrique

![Les premiers mondes de la fabrique](apercus/serie.jpg)

| Monde | Idée de jeu | Paysage | |
|---|---|---|---|
| Penguin Egg Heist (`boreal-oeufs`) | Voler un œuf de pingouin géant | Neige, lacs gelés, mélèzes dorés | [aperçu](apercus/boreal-oeufs.jpg) · [page](lancement/boreal-oeufs.md) |
| Blossom Lake Fishing (`cerisiers-peche`) | Pêcher, puis remonter un dragon à plusieurs | Lac bordé de cerisiers | [aperçu](apercus/cerisiers-peche.jpg) · [page](lancement/cerisiers-peche.md) |
| Jade Dragon Forge (`karst-mine`) | Descendre dans la mine et forger | Pitons de jade | [aperçu](apercus/karst-mine.jpg) · [page](lancement/karst-mine.md) |
| Survive The Misty Moor (`landes-nuits`) | Survivre à un géant de pierre | Landes de bruyère | [aperçu](apercus/landes-nuits.jpg) · [page](lancement/landes-nuits.md) |
| My Lavender Garden (`lavande-jardin`) | Semer, arroser, récolter ; les plantes poussent même en l'absence du joueur | Champs de lavande | [aperçu](apercus/lavande-jardin.jpg) · [page](lancement/lavande-jardin.md) |
| Pastel Garden Dreams (`pastel-jardin`) | Un jardin de bonbons, avec les mêmes règles | Rêve pastel | [aperçu](apercus/pastel-jardin.jpg) · [page](lancement/pastel-jardin.md) |
| Steal A Goose Egg (`lavande-oeufs`) | Voler un œuf d'oie en colère | Champs de lavande | [aperçu](apercus/lavande-oeufs.jpg) · [page](lancement/lavande-oeufs.md) |
| Tame A Giant Griffin (`savane-refuge`) | Nourrir des animaux sauvages, les ramener, les faire grandir, les monter | Savane, falaises rouges et mer | [aperçu](apercus/savane-refuge.jpg) · [page](lancement/savane-refuge.md) |
| Tame A Sand Dragon (`oasis-refuge`) | Les mêmes règles, avec un dragon des dunes au bout | Désert et palmeraie | [aperçu](apercus/oasis-refuge.jpg) · [page](lancement/oasis-refuge.md) |
| Survive The Ember Lion (`savane-nuits`) | Survivre à un lion de braise | Savane au couchant | [aperçu](apercus/savane-nuits.jpg) · [page](lancement/savane-nuits.md) |

Un monde de plus, choisi d'après les classements Roblox :

```bash
./mondes/nouveau-monde.sh
```

Options, choix du prochain monde et ajout d'un paysage : [mode d'emploi de la fabrique](fabrique/README.md).

Les aperçus sont dessinés **hors de Roblox** : l'image réelle aura d'autres textures et d'autres lumières.

## Essayer un monde

**Trouver les fichiers** : sur GitHub, onglet [Actions](https://github.com/Zaylomgl/roblox/actions/workflows/pipeline.yml),
ouvrir le dernier passage ✔ **de la branche voulue** (son nom est écrit à droite ; une branche plus ancienne n'a pas
les jeux récents), puis télécharger « jeux » tout en bas (il faut être connecté). L'archive contient tous les jeux,
déjà vérifiés. Tant que les jardins ne sont pas fusionnés : [passages de `claude/nuit-2026-12-23`](https://github.com/Zaylomgl/roblox/actions/workflows/pipeline.yml?query=branch%3Aclaude%2Fnuit-2026-12-23).

1. Double-cliquer sur `<nom>.rbxl` : Roblox Studio s'ouvre. Le sol est **vide**, c'est normal.
2. Cliquer sur **Play**. Le jeu dessine le relief, un écran affiche « Création du monde… ».
3. Le personnage apparaît quand le sol est prêt autour de lui.
4. Le bouton 📋 ouvre le **bilan d'essai** : ce qui marche, les erreurs, quoi essayer ensuite. Son bouton ⏩ donne de
   quoi voir la suite du jeu sans attendre. À la fin, une photo de cette fiche suffit pour savoir quoi réparer.
   Rien de cela n'existe dans le jeu publié. Sur une place déjà publiée, ce que donne ⏩ peut rester dans votre propre
   sauvegarde.

Commandes : boutons à droite de l'écran (⬆️ améliorer, 🗺️ voyager, 🐎 ou 🚗). Au clavier : E pour
agir, G pour monter, F pour pêcher, Espace en l'air pour planer.

`dinos` a huit enclos, chaque jardin huit potagers et chaque refuge huit places : régler le nombre de joueurs par serveur sur **8** à la publication.

## La boutique

Chaque monde a la sienne, en français et en anglais : passes à vie, bonus d'un quart d'heure, monnaie,
fête pour tout le serveur. Elle est écrite dans [`moteur/Boutique.luau`](moteur/Boutique.luau) et adaptée au
mode de jeu ; le détail et les prix proposés sont dans la page de chaque monde (`lancement/<nom>.md`).

- Elle reste **cachée**, bouton compris, tant que ses articles n'existent pas sur Roblox : le jeu marche
  sans elle.
- Rien de payant n'est tiré au sort ni n'augmente une chance. À la pêche et à la mine, la monnaie améliore
  la canne ou le marteau : elle ne s'y vend donc pas ; dans un jardin non plus, car une graine donne parfois une plante mutée ([règle de Roblox](https://create.roblox.com/docs/production/monetization/paid-random-items)).
- Dans un jeu de survie, l'argent n'achète que du style.
- Les prix du dépôt ne servent qu'à créer les articles. Le jeu affiche le prix réel, lu sur Roblox.

Pour la créer, quand la page Roblox existe et que la clé est en place :

```bash
python3 pipeline/opencloud.py relier <nom> <lien de la page>
```

```bash
python3 pipeline/opencloud.py boutique --jeu <nom>
```

Puis reconstruire la place : `./mondes/verifier.sh <nom>`.

## Badges, et d'un monde à l'autre

Chaque monde sait donner cinq badges Roblox : les premiers pas, trois paliers du grand succès du jeu, et tous les lieux
découverts. Ils se créent à la main sur le Creator Hub ; noms, descriptions et images sont dans la partie « Badges » de
`lancement/<nom>.md`. Une commande les relie ensuite, sans jamais en créer (au-delà de cinq par jour, Roblox les fait payer) :

```bash
python3 pipeline/opencloud.py badges --jeu <nom>
```

Dès que deux mondes ont leur page Roblox (`opencloud.py relier`), chacun propose l'autre dans le carnet, onglet
« Ensemble ». Reconstruire les deux places après avoir relié la seconde.

## Tableau de bord et guide du premier essai

Une seule page, images comprises : l'état des mondes, leurs écrans sur téléphone et le premier
essai dessiné étape par étape.

```bash
for m in $(basename -s .luau mondes/definitions/*.luau); do lune run mondes/apercu/ecrans "$m" fr-fr; done
lune run mondes/tableau
NODE_PATH=$(npm root -g) node mondes/apercu/tableau.mjs
```

Planche des animaux et habitants, reprise dans la page si elle existe :

```bash
lune run mondes/apercu/creatures && node mondes/apercu/creatures.mjs
node mondes/apercu/creatures.mjs objets
```

Planche des grands monuments, chacun bâti seul (sans nom : les quinze) :

```bash
lune run mondes/apercu/monuments pagode temple ruines
node mondes/apercu/creatures.mjs monuments build/monuments.jpg 3 2000x900
```

Seulement les créatures de la fabrique ([image](apercus/bestiaire.jpg)) :

```bash
lune run mondes/apercu/creatures bestiaire
node mondes/apercu/creatures.mjs mondes/apercus/bestiaire.jpg 4 1600x1500
```

Résultat : `build/tableau.html`. Écrans et schémas sont dessinés hors de Roblox.

## Visiter les mondes sans Roblox

`mondes/visite/` est une page à ouvrir dans un navigateur, sur téléphone ou ordinateur : on marche,
on vole, on joue une version courte de chaque jeu et on note son avis. Elle est dessinée hors de Roblox.
Prix, gains et vitesses viennent du code du jeu ; on y est seul, et l'histoire, les courses et les
événements partagés n'y sont pas.

Les mondes de la fabrique y sont aussi. Pour juger un monde neuf, son nom suffit (environ une minute) ;
sans nom, tous les mondes sont refaits. Le site est dans `build/visite/site` :

```bash
./mondes/visite/visite.sh lavande-oeufs
```

Il garde les mondes déjà préparés : effacer `build/visite/site` pour repartir de zéro.

L'essayer comme avec un doigt, puis refaire les images de l'accueil :

```bash
NODE_PATH=$(npm root -g) node mondes/visite/essai.mjs
```

```bash
NODE_PATH=$(npm root -g) node mondes/visite/essai-jeux.mjs
NODE_PATH=$(npm root -g) node mondes/visite/essai-imprevu.mjs   # touche à tout dans le désordre
```

Ces deux derniers robots jouent aussi sur GitHub à chaque pull request qui touche aux mondes (`.github/workflows/visite.yml`).

```bash
NODE_PATH=$(npm root -g) node mondes/visite/affiches.mjs
```

| Fichier | Rôle |
|---|---|
| `exporter.luau`, `images.py`, `emballer.mjs` | Sortent un monde construit et le rangent dans un seul fichier |
| `verifier.mjs`, `gestes.sh` | Comparent les gestes et les règles de la page à ceux du jeu ; dans le pipeline, pour tous les mondes |
| `regles.luau`, `regles.js` | Règles sorties du jeu, puis les mêmes calculs dans la page |
| `jouer.js`, `modes.js` | La partie (bourse, améliorations, défis), puis chaque sorte de jeu |
| `sons.js`, `effets.js` | Sons fabriqués par le navigateur ; météo et étincelles |
| `donnees.js`, `terrain.js`, `scene.js`, `rendu.js`, `vie.js`, `gestes.js` | Lecture, sol et murs, décor, couleurs et lumière, habitants, mouvements |
| `index.html`, `style.css`, `visite.js` | La page, ses boutons et le visiteur |
| `matieres.py`, `matieres.js` | Les douze matières vues de près : calcul des images, puis lecture par la carte graphique |
| `site.mjs`, `affiches.mjs` | Réunissent la page, font les images de l'accueil |
| `essai.mjs`, `essai-jeux.mjs`, `essai-imprevu.mjs`, `serveur.mjs` | Essaient la page, jouent à chaque jeu, puis font n'importe quoi |

## Arbres, rochers et sous-bois

Le jeu fabrique lui-même ses modèles 3D au démarrage : troncs, branches, feuilles découpées,
rochers, herbes, fougères. Rien à acheter ni à importer. Trois niveaux de détail selon la
distance ; la portée s'adapte à la fluidité de l'appareil.

Roblox appelle cela les « Mesh / Image APIs ». **Un jeu publié doit les autoriser**, sinon elles échouent
([documentation](https://create.roblox.com/docs/reference/engine/classes/EditableMesh)). Une
[annonce de janvier 2025](https://devforum.roblox.com/t/client-beta-in-experience-mesh-image-apis-now-available-in-published-experiences/3267293)
demandait en plus un compte à l'identité vérifiée ; la page actuelle n'en parle pas, donc à constater au moment d'activer :

1. Ouvrir le jeu dans Roblox Studio.
2. Ouvrir **Experience Settings**, puis **Security**.
3. Activer **Allow Mesh / Image APIs**.

Sans ce réglage, le jeu marche quand même : il garde des arbres plus simples.

**Bord de mer et neige** : dans la table `nature` d'un monde, `rivage = "Sand"` (ou la matière de la grève) pose algues,
coquillages, étoiles de mer, bois flotté et oyats ; `hiver = true` habille la neige de congères, de cornouillers aux
tiges rouges et de jeunes sapins.

**Encore plus réaliste** : ranger un modèle d'arbre dans `ServerStorage`, dossier `Modeles`, avec
le nom de l'espèce (`sapin`, `erable`… : table `especes` de la définition). Il remplace tous les
arbres de cette espèce. Il doit être libre de droits, sans script caché à l'intérieur.

## Construire et vérifier

```bash
./mondes/verifier.sh
```

```bash
lune run mondes/construire fjord
```

```bash
./mondes/apercu/apercu.sh fjord
```

Aperçu, icône et miniature d'un coup, puis contrôle des images et fiches de lancement :

```bash
./mondes/apercu/apercu.sh --affiches fjord
```

```bash
node mondes/apercu/beaute.mjs fjord
```

Avant / après : ce qu'un changement a fait à l'aperçu d'un monde (planche dans `build/avant-apres/`), et les vues
les plus vides de tous les mondes, à regarder d'abord :

```bash
node mondes/apercu/comparer.mjs fjord
```

```bash
node mondes/apercu/comparer.mjs --classement
```

```bash
lune run mondes/fiches
```

Chercher les quatre plus belles photos d'un monde :

```bash
lune run mondes/cadrer fjord
```

| Fichier | Rôle |
|---|---|
| `definitions/<nom>.luau` | Un monde : forme du sol, matériaux, forêts, lieux, sentiers, couleurs, lumière, réglages du jeu |
| `fabrique/`, `fabriquer.luau`, `nouveau-monde.sh` | La fabrique : écrit une définition à partir d'un paysage, d'un mode et d'une graine ([mode d'emploi](fabrique/README.md)) |
| `moteur/Relief.luau` | Transforme la définition en relief. Même code dans Roblox et hors de Roblox |
| `moteur/Jeu.server.luau` | Ce qui est commun : arrivée, découverte, voyages, montures, améliorations |
| `moteur/Modes/` | Les règles propres à chaque sorte de jeu |
| `moteur/Boutique.luau` | Ce qui se vend dans chaque monde ; les effets sont appliqués par `Systemes/Achats.luau` |
| `moteur/Nature.luau` | Textures et modèles 3D d'arbres, rochers et herbes, calculés. Même code dans Roblox et hors de Roblox |
| `moteur/Foret.client.luau` | Fabrique ces modèles sur l'appareil du joueur et les place autour de lui |
| `moteur/Chair.luau` | Peau, couleurs et mouvements des animaux et des personnages, calculés |
| `moteur/Bestiaire.luau` | La même peau pour les quinze créatures de la fabrique (pingouins, dragons, loup de givre, baleine…) et pour les œufs |
| `moteur/Sculptures.luau` | Le cheval, sculpté dans Blender. **Fichier fabriqué** : voir « Sculpter une créature » |
| `moteur/Pierres.luau`, `moteur/Statues.luau` | Rochers, menhirs gravés, blocs, lion, serpent, visage géant, sculptés dans Blender. **Fichiers fabriqués** par `sculpture/tailler.py` |
| `moteur/Gens.luau`, `moteur/Pelages.luau` | Les personnages ; les animaux à quatre pattes. Utilisés par `Chair.luau` |
| `moteur/Places.luau`, `lib/places.luau` | Ce qui remplit les places de village : les objets, et le choix des endroits |
| `moteur/Monuments.luau` | Pierre taillée et grands ouvrages : colonnes, phare, moulin, toits japonais, statues, stèles, longue-vue |
| `moteur/Objets.luau` | Voitures, bateaux, mobilier, trésors, chapeaux : même principe, calculés |
| `moteur/Betes.client.luau` | Pose cette peau sur les modèles étiquetés « Chair » et les anime |
| `moteur/Bilan.client.luau` | Fiche « Bilan d'essai » et bouton ⏩, dans Roblox Studio seulement |
| `studio/essai-joueur.luau` | Joueur imprévisible, à exécuter dans le vrai Studio (`ESSAIS-JOUEUR.md`). Ne fait pas partie du jeu |
| `studio/nuancier.luau` | La même couleur sur chaque matière, à poser dans le vrai Studio pour voir ce que Roblox en fait. Ne fait pas partie du jeu |
| `moteur/Ecran.client.luau` | Interface, en français ou en anglais |
| `moteur/Outils.luau`, autres `*.client.luau` | Boîte à outils commune des écrans ; carnet, carte, ambiance, animaux, voyages |
| `moteur/Systemes/` | Un fichier par idée commune à tous les mondes (événements, courses, amis, marchand…), chargé tout seul |
| `affiches/`, `lancement/` | Maquettes d'icône et de miniature ; textes et réglages à recopier sur chaque page Roblox |
| `lib/details.luau`, `lib/rue.luau` | Ce qui se voit de près : toits, lucarnes, portes, jardins ; immeubles, voitures, mobilier de rue |
| `lib/` | Maisons, arbres, animaux, créatures et monstres marins, assemblage du fichier `.rbxl` |

## Ce qui est vérifié, ce qui ne l'est pas

**Vérifié hors de Roblox, à chaque changement** : relief identique à chaque calcul ; lieux plats
et au sec ; sentiers sans marche infranchissable d'un lieu à l'autre ; une partie jouée dans un
moteur simulé pour chaque monde ; modèles 3D dans les limites de Roblox, et les deux secours
(jeu sans le réglage, appareil qui n'y arrive pas) ; un budget de pièces, de lampes, d'ombres et
de messages (`BUDGET` dans `pipeline/tests/mondes.test.luau`) ; le parcours du débutant ; chaque
article de la boutique acheté une fois, et son effet mesuré ; chaque page prête à recopier.

**Mesuré chez les vrais joueurs, une fois publié** (Creator Hub, sans nom ni message) : où les
débutants s'arrêtent, `LoadingSeconds`, `FramesPerSecond`, `SessionMinutes`. Voir `Systemes/Mesures.luau`.

**Pas vérifié, à voir dans Studio** : les modèles 3D fabriqués en jeu (aspect, mémoire, durée), l'image réelle, les sons, la durée de création du relief,
la fluidité sur téléphone (`nuits`, `fjord` et `ville` dépassent 10 000 pièces), l'assise à
cheval et en voiture, le vol plané, la mémoire utilisée.

Si la fenêtre Output affiche « Le relief calculé ici diffère… », me le dire : le relief de
Roblox ne serait pas exactement celui prévu.

Durées estimées par un calcul simple, joueur efficace : dernier nid des dinosaures vers 20 min,
dernière mine vers 20 min et pioche au maximum vers 2 h 15, dernières eaux de pêche vers 40 min.
Un vrai joueur mettra sans doute plus longtemps.

## Sculpter dans Blender

### Une créature

Le cheval vient de Blender, sans aucun envoi d'image ni de modèle chez Roblox : la forme voyage dans le code.

1. `mondes/sculpture/cheval.py` décrit la forme (os, muscles, crinière, selle, bride). C'est le fichier à modifier.
2. Installer Blender une fois : `python3 -m venv blender && blender/bin/pip install bpy scikit-image scipy`.
3. `blender/bin/python -W ignore mondes/sculpture/sculpter.py` refait `mondes/moteur/Sculptures.luau` en vingt secondes environ. Ne jamais modifier ce fichier à la main.
4. Contrôler : `lune run pipeline/test mondes "peau lisse"`, puis `"bien en selle"`.

### Une pierre ou une statue

1. `mondes/sculpture/pierres.py` (rochers, menhirs, blocs) et `mondes/sculpture/statues.py` (lion, serpent, géant) décrivent les formes.
2. `blender/bin/python -W ignore mondes/sculpture/tailler.py --voir lion`, puis `node mondes/apercu/creatures.mjs monuments build/essai.jpg` : voir une forme sans rien changer au jeu.
3. Sans nom, le même script refait `Pierres.luau` et `Statues.luau` en vingt secondes environ. Au moins 90 triangles au niveau lointain, sinon le jeu reprend la version de près.
4. Poser une statue : `B.statue("lion", repère, couleur, matière, { ech = 1.5, mousse = … })` dans `lib/batir.luau`.
5. Contrôler : `MONDES=aucun lune run pipeline/test mondes "fabrique :"`.

### Couleurs dans le vrai Roblox

**Plantes d'un paysage** : `nature.flore` dans la définition (ou dans `fabrique/biomes/<paysage>.luau`), par exemple `{ "tulipe", { Grass = 0.03 }, { couleur = { 250, 120, 84 } } }` : plante, densité par sol, puis ce qu'on change. Les plantes connues sont dans `Nature.FLORE`. Essences `bambou` et `mort` : dans `especes`, comme les autres arbres. Pour les voir côte à côte :
`PLANCHE=x,z PLANCHE_DE=flore node mondes/apercu/rendre.mjs jungle build/planche.jpg --camera=…`

Mesuré dans Studio avec `studio/nuancier.luau` (23/12/2026) : à couleur égale, une pièce en `Fabric`, `LeafyGrass` ou `Ground` ne garde que 15 à 22 % de sa lumière, contre 47 à 84 % pour les autres matières essayées. `B.piece` les remplace donc (`ECLAIRCIS`). Pour le terrain, `Nature.teinteSol` éclaircit l'herbe et le grès et calme les terres trop vives ; les aperçus montrent la couleur voulue, avant correction.

### Une monture

Une monture porte deux attributs : `Assise` (de combien elle soulève les pieds du cavalier) et `Recul` (de combien il s'assoit en arrière).
