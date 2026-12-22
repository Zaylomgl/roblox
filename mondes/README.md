# Les mondes ouverts

Dix jeux sur un vrai relief Roblox (montagnes, mer, forêts), tous fabriqués par le même
moteur. Les choix viennent de [la recherche](../recherche/rapport-revenus-et-decors.md).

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

Les aperçus sont dessinés **hors de Roblox** : l'image réelle aura d'autres textures et d'autres lumières.

## Essayer un monde

1. Double-cliquer sur `<nom>.rbxl` : Roblox Studio s'ouvre. Le sol est **vide**, c'est normal.
2. Cliquer sur **Play**. Le jeu dessine le relief, un écran affiche « Création du monde… ».
3. Le personnage apparaît quand le sol est prêt autour de lui.

Commandes : boutons à droite de l'écran (⬆️ améliorer, 🗺️ voyager, 🐎 ou 🚗). Au clavier : E pour
agir, G pour monter, F pour pêcher, Espace en l'air pour planer.

`dinos` a huit enclos : régler le nombre de joueurs par serveur sur **8** à la publication.

## Tableau de bord et guide du premier essai

Une seule page, images comprises : l'état des dix mondes, leurs écrans sur téléphone et le premier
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

Résultat : `build/tableau.html`. Écrans et schémas sont dessinés hors de Roblox.

## Visiter les mondes sans Roblox

`mondes/visite/` est une page à ouvrir dans un navigateur, sur téléphone ou ordinateur : on marche,
on vole, on joue une version courte de chaque jeu et on note son avis. Elle est dessinée hors de Roblox.
Prix, gains et vitesses viennent du code du jeu ; on y est seul, et l'histoire, les courses et les
événements partagés n'y sont pas.

Tout refaire (environ quatre minutes), dans `build/visite/site` :

```bash
./mondes/visite/visite.sh
```

L'essayer comme avec un doigt, puis refaire les images de l'accueil :

```bash
NODE_PATH=$(npm root -g) node mondes/visite/essai.mjs
```

```bash
NODE_PATH=$(npm root -g) node mondes/visite/essai-jeux.mjs
```

```bash
NODE_PATH=$(npm root -g) node mondes/visite/affiches.mjs
```

| Fichier | Rôle |
|---|---|
| `exporter.luau`, `images.py`, `emballer.mjs` | Sortent un monde construit et le rangent dans un seul fichier |
| `verifier.mjs` | Compare les gestes et les règles de la page à ceux du jeu |
| `regles.luau`, `regles.js` | Règles sorties du jeu, puis les mêmes calculs dans la page |
| `jouer.js`, `modes.js` | La partie (bourse, améliorations, défis), puis chaque sorte de jeu |
| `sons.js`, `effets.js` | Sons fabriqués par le navigateur ; météo et étincelles |
| `donnees.js`, `terrain.js`, `scene.js`, `rendu.js`, `vie.js`, `gestes.js` | Lecture, sol et murs, décor, couleurs et lumière, habitants, mouvements |
| `index.html`, `style.css`, `visite.js` | La page, ses boutons et le visiteur |
| `matieres.py`, `matieres.js` | Les douze matières vues de près : calcul des images, puis lecture par la carte graphique |
| `site.mjs`, `affiches.mjs` | Réunissent la page, font les images de l'accueil |
| `essai.mjs`, `essai-jeux.mjs`, `serveur.mjs` | Essaient la page, puis jouent à chaque jeu |

## Arbres, rochers et sous-bois

Le jeu fabrique lui-même ses modèles 3D au démarrage : troncs, branches, feuilles découpées,
rochers, herbes, fougères. Rien à acheter ni à importer. Trois niveaux de détail selon la
distance ; la portée s'adapte à la fluidité de l'appareil.

Roblox appelle cela les « Mesh / Image APIs ». D'après des extraits de sa documentation, **un jeu
publié doit les autoriser**, et seul un compte à l'âge ou à l'identité vérifiés (13 ans et plus) le peut :

1. Ouvrir le jeu dans Roblox Studio.
2. Ouvrir **Experience Settings**, puis **Security**.
3. Activer **Allow Mesh / Image APIs**.

Sans ce réglage, le jeu marche quand même : il garde des arbres plus simples.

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

Icône et miniature, puis fiches de lancement :

```bash
node mondes/apercu/affiches.mjs fjord
```

```bash
lune run mondes/fiches
```

| Fichier | Rôle |
|---|---|
| `definitions/<nom>.luau` | Un monde : forme du sol, matériaux, forêts, lieux, sentiers, couleurs, lumière, réglages du jeu |
| `moteur/Relief.luau` | Transforme la définition en relief. Même code dans Roblox et hors de Roblox |
| `moteur/Jeu.server.luau` | Ce qui est commun : arrivée, découverte, voyages, montures, améliorations |
| `moteur/Modes/` | Les règles propres à chaque sorte de jeu |
| `moteur/Nature.luau` | Textures et modèles 3D d'arbres, rochers et herbes, calculés. Même code dans Roblox et hors de Roblox |
| `moteur/Foret.client.luau` | Fabrique ces modèles sur l'appareil du joueur et les place autour de lui |
| `moteur/Chair.luau` | Peau, couleurs et mouvements des animaux et des personnages, calculés |
| `moteur/Gens.luau`, `moteur/Pelages.luau` | Les personnages ; les animaux à quatre pattes. Utilisés par `Chair.luau` |
| `moteur/Places.luau`, `lib/places.luau` | Ce qui remplit les places de village : les objets, et le choix des endroits |
| `moteur/Monuments.luau` | Pierre taillée et grands ouvrages : colonnes, phare, moulin, stèles, longue-vue |
| `moteur/Objets.luau` | Voitures, bateaux, mobilier, trésors, chapeaux : même principe, calculés |
| `moteur/Betes.client.luau` | Pose cette peau sur les modèles étiquetés « Chair » et les anime |
| `moteur/Bilan.client.luau` | Fiche « Bilan d'essai », dans Roblox Studio seulement |
| `moteur/Ecran.client.luau` | Interface, en français ou en anglais |
| `moteur/Outils.luau`, autres `*.client.luau` | Boîte à outils commune des écrans ; carnet, carte, ambiance, animaux, voyages |
| `moteur/Systemes/` | Un fichier par idée commune aux dix mondes (événements, courses, amis, marchand…), chargé tout seul |
| `affiches/`, `lancement/` | Maquettes d'icône et de miniature ; textes et réglages à recopier sur chaque page Roblox |
| `lib/details.luau`, `lib/rue.luau` | Ce qui se voit de près : toits, lucarnes, portes, jardins ; immeubles, voitures, mobilier de rue |
| `lib/` | Maisons, arbres, animaux, assemblage du fichier `.rbxl` |

## Ce qui est vérifié, ce qui ne l'est pas

**Vérifié hors de Roblox, à chaque changement** : relief identique à chaque calcul ; lieux plats
et au sec ; sentiers sans marche infranchissable d'un lieu à l'autre ; une partie jouée dans un
moteur simulé pour chaque monde ; modèles 3D dans les limites de Roblox, et les deux secours
(jeu sans le réglage, appareil qui n'y arrive pas) ; un budget de pièces, de lampes, d'ombres et
de messages (`BUDGET` dans `pipeline/tests/mondes.test.luau`) ; le parcours du débutant.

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
