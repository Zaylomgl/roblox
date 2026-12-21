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

## Aller vers le « hyper réaliste »

Tout est fait de formes simples et du Terrain de Roblox. Les jeux photoréalistes utilisent en
plus des modèles 3D détaillés, faits à la main ou pris dans le Creator Store. L'emplacement est prévu :

1. Dans Studio, ranger un modèle d'arbre dans `ServerStorage`, dossier `Modeles`.
2. Lui donner le nom de l'espèce à remplacer (`sapin`, `feuillu`… : table `especes` de la définition).
3. Au lancement, le jeu le met à la place de tous les arbres de cette espèce.

Un modèle doit être libre de droits, et sans script caché à l'intérieur.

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

| Fichier | Rôle |
|---|---|
| `definitions/<nom>.luau` | Un monde : forme du sol, matériaux, forêts, lieux, sentiers, couleurs, lumière, réglages du jeu |
| `moteur/Relief.luau` | Transforme la définition en relief. Même code dans Roblox et hors de Roblox |
| `moteur/Jeu.server.luau` | Ce qui est commun : arrivée, découverte, voyages, montures, améliorations |
| `moteur/Modes/` | Les règles propres à chaque sorte de jeu |
| `moteur/Ecran.client.luau` | Interface, en français ou en anglais |
| `lib/` | Maisons, arbres, animaux, assemblage du fichier `.rbxl` |

## Ce qui est vérifié, ce qui ne l'est pas

**Vérifié hors de Roblox, à chaque changement** : relief identique à chaque calcul ; lieux plats
et au sec ; sentiers sans marche infranchissable d'un lieu à l'autre ; une partie jouée dans un
moteur simulé pour chaque monde.

**Pas vérifié, à voir dans Studio** : l'image réelle, les sons, la durée de création du relief,
la fluidité sur téléphone (`nuits`, `fjord` et `ville` dépassent 10 000 pièces), l'assise à
cheval et en voiture, le vol plané, la mémoire utilisée.

Si la fenêtre Output affiche « Le relief calculé ici diffère… », me le dire : le relief de
Roblox ne serait pas exactement celui prévu.

Durées estimées par un calcul simple, joueur efficace : dernier nid des dinosaures vers 20 min,
dernière mine vers 20 min et pioche au maximum vers 2 h 15, dernières eaux de pêche vers 40 min.
Un vrai joueur mettra sans doute plus longtemps.
