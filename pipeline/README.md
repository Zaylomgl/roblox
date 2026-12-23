# Pipeline de maps Roblox : construire → tester → corriger

Ce dossier contient la chaîne automatique qui **construit** les maps hors de
Roblox Studio (sous Linux), les **teste**, puis produit un **rapport** qui dit
quoi corriger. Elle tourne en local (`./pipeline/run.sh`) et sur GitHub à chaque
push (`.github/workflows/pipeline.yml`).

## Ce qui est vérifié automatiquement

| Catégorie | Vérification | Gravité |
|---|---|---|
| Scripts | Erreurs de syntaxe dans les scripts embarqués (compilation Luau) | erreur |
| Scripts | Lint selene : variables inutilisées, globales inconnues, code mort… | bloque la CI |
| Spawn | Présence d'un SpawnLocation, ancré, au-dessus de la zone mortelle | erreur |
| Accessibilité | Chaque collectible est-il atteignable depuis le spawn ? (graphe de sauts) | erreur |
| Accessibilité | Grandes surfaces jamais atteintes (zone coupée du reste ?) | info |
| Rétention | Sauvegarde de progression (DataStoreService), badges, nombre de collectibles | avertissement / info |
| Revenus | Monétisation présente (MarketplaceService) | avertissement |
| Performance | Nombre de pièces, lumières avec ombres, particules/s, pièces non ancrées | avertissement |
| Assets | Références `rbxassetid://` à vérifier à la main (impossible hors ligne) | info |
| Ambiance | Atmosphere, Sky, Bloom, ColorCorrection, SunRays | info |

Le validateur lui-même est testé (`pipeline/tests/`) sur des places artificielles
dont on connaît la réponse : saut faisable, vide trop large, marche trop haute,
rampe, pad de saut, zone mortelle, etc.

## Contrôle de types (`./pipeline/types/controler.sh`)

Le vérificateur du langage de Roblox (Luau) lit tous les scripts avec la description officielle du moteur,
et signale ce qui échouerait au premier lancement : propriété absente de cet objet, valeur du mauvais type,
écriture interdite, méthode mal nommée ou abandonnée par Roblox, arguments en trop.

- Il commence par se contrôler lui-même : `types/essai.luau` contient des fautes volontaires.
- Ce qui vient de nos propres tables, ou d'un objet cherché par son nom, reste libre : une ligne affichée
  est une vraie contradiction.
- Outils : cargo, un compilateur C++ et Node.js. La première fois, 2 à 3 minutes de compilation ; ensuite,
  quelques secondes. Pour suivre une nouvelle version de Roblox : changer `@rbxts/types` dans `types/package.json`.
- Limite : ni la physique, ni l'image, ni les droits du compte. L'essai dans Studio reste nécessaire.

## Tests du jeu (`lune run pipeline/test`)

| Fichier | Ce qui est testé |
|---|---|
| `tests/analyse.test.luau` | Le validateur de maps, sur des places artificielles |
| `tests/noyau.test.luau` | Les modules purs du noyau (`src/ServerScriptService/Noyau`) : profil, récompense quotidienne (jours UTC, séries), achats (jamais de double crédit, jamais de perte), sauvegarde (verrou de session, pannes du DataStore) |
| `tests/integration.test.luau` | Les **vrais scripts** du jeu (serveur, interface, map) exécutés dans un **moteur Roblox simulé** (`lib/moteur.luau`) avec des joueurs simulés : arrivée, interface, récompense le lendemain, achats, pass x2, collecte de cristaux, départ/retour, panne du DataStore, fermeture du serveur |
| `tests/evolution.test.luau` | Le format « +1 / évolution » : règles, durée de la partie, îles des six thèmes, partie complète, robot, sabotages |
| `tests/mondes.test.luau` | Chaque monde ouvert, écrit ou fabriqué : relief, sentiers, une partie complète, tricheurs et pannes, écrans du téléphone à l'ordinateur avec la boutique pleine, budget de performance |
| `tests/composition.test.luau` | La fabrique de mondes ([`mondes/fabrique/`](../mondes/fabrique/README.md)) : même graine, même monde ; variété de la série ; demande des joueurs ; textes dans les deux langues |
| `tests/boutique.test.luau` | Les boutiques des mondes : règles d'honnêteté, puis chaque article acheté une fois et son effet mesuré |
| `tests/rythme.test.luau` | Un robot joue chaque monde à progression avec les vrais prix : ni attente trop longue, ni jeu fini en dix minutes |
| `tests/lancement.test.luau`, `tests/textes.test.luau` | Pages Roblox prêtes à recopier et images au bon format ; textes lisibles en français et en anglais |
| `tests/reel.test.luau` | Répétition hors de Roblox des contrôles prévus pour le vrai moteur (`reel/tests-monde.luau`) : le script va au bout et repère un relief différent |
| `tests/opencloud_test.py` | `opencloud.py` sans réseau : une expérience par jeu, refus de publier par-dessus un autre jeu, boutiques séparées |
| `tests/fabrique.test.luau` | La Fabrique ([`fabrique/`](../fabrique/README.md)) : choix d'après les tendances, les 12 combinaisons parcours × thème construites et validées, parcours joueur complet (bornes, mort, chute, victoire, sauvegarde), reliques, record, pièges, sabotages volontaires |

Un seul fichier : `lune run pipeline/test mondes`. Un seul test : ajouter un morceau de son nom,
`lune run pipeline/test mondes "écrans"`. Quelques mondes : `MONDES=dinos,mine` devant la commande. Un
quart des tests, pour en lancer quatre à la fois : `PART=1/4`.

Le moteur simulé utilise les vraies instances Roblox de Lune : un nom de
propriété mal écrit ou une valeur du mauvais type fait échouer le test, comme
dans Roblox. Il ajoute les événements, les services (DataStore, Marketplace,
Players…), un ordonnanceur de tâches et une horloge virtuelle. Il ne simule
**ni la physique, ni le rendu, ni le réseau** : les tests dans le vrai moteur
passent par l'API Open Cloud « Luau Execution » (section suivante).

Chaque série de tests a été vérifiée en sabotant volontairement le code
(double crédit, verrou non libéré, faute de frappe dans une propriété…) : les
tests échouent bien.

## Roblox Open Cloud : boutique, publication, tests dans le vrai moteur

`pipeline/opencloud.py` (Python, bibliothèque standard). La clé API est lue dans
la variable d'environnement `ROBLOX_API_KEY` et n'est jamais écrite dans le
repo ; les identifiants de l'expérience sont dans `pipeline/experience.json`.

| Commande | Effet |
|---|---|
| `python3 pipeline/opencloud.py cle` | Vérifie la clé (active, non expirée) et ses 4 droits : `game-pass`, `developer-product`, `universe-places`, `universe.place.luau-execution-session` |
| `python3 pipeline/opencloud.py relier <jeu> <lien>` | Associe un jeu de la Fabrique à **sa** page Roblox (`pipeline/experience.json`, section `jeux`). Les commandes suivantes visent alors cette page |
| `python3 pipeline/opencloud.py boutique --jeu <jeu>` | Crée la boutique dans l'expérience de ce jeu ; ses identifiants vont dans `experience.json` et sont mis dans la place à la construction. Les Îles Célestes ne sont pas touchées |
| `python3 pipeline/opencloud.py boutique` | Crée sur Roblox chaque pass/produit de `Configuration.luau` dont l'`id` vaut 0 (nom, description, `prix`, mis en vente) et écrit son ID dans `Configuration.luau`. Relançable : un objet du même nom déjà sur Roblox est réutilisé, jamais dupliqué |
| `python3 pipeline/opencloud.py publier build/iles-celestes.rbxl` | Publie la place (version « Published », **visible des joueurs**) et note le numéro de version dans `build/derniere-publication.json` |
| `python3 pipeline/opencloud.py publier build/iles-celestes.rbxl --brouillon` | Envoie la place en version « Saved » : enregistrée mais **pas publiée**, pour la tester dans le vrai moteur avant les joueurs |
| `python3 pipeline/opencloud.py tester` | Lance `pipeline/reel/tests.luau` dans le vrai moteur sur la version publiée, affiche le journal du serveur Roblox, écrit `reports/<map>-moteur-reel.md` et `.json`. Code de sortie 1 si un test échoue |
| `python3 pipeline/opencloud.py tester --map <nom>` | Même chose pour une map donnée. Un jeu de la Fabrique (présent dans `jeux/catalogue.json`) est testé avec `pipeline/reel/tests-parcours.luau`, sauf le format « évolution », refusé car ses tests restent à écrire. Un monde ouvert l'est avec `pipeline/reel/tests-monde.luau` (relief identique, sol sous les pieds, arbres fabriqués), écrit et répété hors de Roblox mais **jamais lancé dans le vrai moteur** |

Ordre habituel : `boutique` → `./pipeline/run.sh` → `publier --brouillon` →
`tester` → si tout est vert, `publier` (puis `tester` à nouveau).

**Ce qui est testé dans le vrai moteur** (dernier rapport :
[`reports/iles-celestes-moteur-reel.md`](../reports/iles-celestes-moteur-reel.md)) :

- la version chargée est bien celle qui vient d'être publiée ;
- le contenu chargé par Roblox est identique au fichier construit (mêmes
  comptages que le validateur : pièces, lumières, cristaux, spawn…) ;
- le saut et la marche réels de la place sont au moins ceux supposés par le
  test d'accessibilité, et un vrai lancer de rayon trouve le sol sous le spawn ;
- les 18 tests du noyau (`tests/noyau.test.luau`), rejoués tels quels dans le
  vrai interpréteur Luau sur les modules de la place publiée ;
- le module `Sauvegarde` sur un **vrai DataStore** (verrou de session entre deux
  « serveurs », libération, refus d'écraser). Il utilise un DataStore séparé,
  `Tests_Pipeline`, et supprime sa clé de test à la fin ;
- la boutique : chaque ID de `Configuration.luau` est un vrai objet Roblox, en
  vente, au prix prévu (`MarketplaceService:GetProductInfo`) ;
- le **Terrain** : le plan `ServerStorage.PlanTerrain` se rejoue sans erreur,
  chaque île a de l'herbe exactement au niveau prévu, chaque cristal a un sol
  dessous (pièce ou Terrain), la grotte secrète et le passage pour y descendre
  ne sont pas bouchés, et l'éclairage réaliste est actif. Dans cet
  environnement la physique ne tourne pas : le Terrain n'a pas de collisions et
  les rayons le traversent, donc ces tests lisent directement ses voxels
  (`Terrain:ReadVoxels`).

**Limites de cet environnement** (documentation officielle :
<https://create.roblox.com/docs/cloud/reference/features/luau-execution.md>) :
la physique ne tourne pas, les scripts de la place ne démarrent pas d'eux-mêmes
et il n'y a pas de vrai joueur. Les deux tests qui tentent de démarrer
`Principal` et le script de la map sont donc marqués « non vérifiables », pas
« réussis ». Le parcours joueur complet reste couvert par
`tests/integration.test.luau` (moteur simulé).

## Rendu réaliste et Terrain

La map `iles-celestes` est rendue de façon réaliste sans aucun asset externe :

- **îles en Terrain voxel** (herbe 3D animée, roche, basalte, terre) et **vraie
  eau** (étang et rivière de l'Île des Cascades) ;
- éclairage `Future` avec lumière et reflets tirés du ciel
  (`EnvironmentDiffuseScale` / `EnvironmentSpecularScale` = 1), atmosphère,
  nuages volumétriques, étalonnage neutre ;
- matériaux texturés de Roblox (roche, calcaire, bois, métal, feuille d'or),
  cristaux en verre éclairés de l'intérieur plutôt qu'en néon.

Le Terrain ne peut pas être rempli hors de Roblox. La map enregistre donc chaque
opération dans `ServerStorage.PlanTerrain`, que son script de jeu rejoue au
démarrage du serveur (dans Studio, la map remplit le Terrain directement). Le
Terrain est fait de **voxels de 4 studs** : les dessus des îles sont à des
hauteurs multiples de 4, sinon la surface est arrondie (défaut trouvé dans le
vrai moteur : sol 2 studs trop bas, herbe perdue).

## Noyau commun (`src/`)

Injecté dans chaque place au moment du build (`--src src`), à la manière de Rojo :
`src/<Service>/…`, `nom.server.luau` → Script, `nom.client.luau` → LocalScript,
`nom.luau` → ModuleScript.

- `Principal.server.luau` : chargement/sauvegarde des profils, leaderstats,
  récompense quotidienne, achats (ProcessReceipt, Game Passes).
- `Noyau/API.luau` : ce qu'un script de map peut appeler (`ajouterMonnaie`,
  `depenserMonnaie`, `donneesJeu`, `possedePass`).
- `ReplicatedStorage/Partage/Configuration.luau` : monnaie, récompenses,
  passes et produits (vrais IDs Roblox, écrits par `opencloud.py boutique` ;
  un objet à 0 n'est ni affiché ni vendable).
- `StarterPlayerScripts/Interface.client.luau` : compteur, récompense du jour,
  boutique.

## Installation

Il faut [Rust/cargo](https://rustup.rs), puis :

```bash
cargo install --locked lune@0.11.1 selene@0.31.0
```

```bash
cargo install --locked stylua@2.6.0 --features luau
```

`--features luau` est indispensable : sans cette option, stylua ignore en silence
les fichiers qui utilisent des chaînes entre accents graves (c'était le cas en
CI jusqu'à la version 2 : huit fichiers n'étaient jamais vérifiés).

## Utilisation

Tout lancer (tests + lint + construction + validation de toutes les maps) :

```bash
./pipeline/run.sh
```

Une seule map :

```bash
./pipeline/run.sh maps/iles-celestes.lua
```

Étapes séparées :

```bash
lune run pipeline/build maps/iles-celestes.lua
```

```bash
lune run pipeline/validate build/iles-celestes.rbxl
```

Résultats :
- `build/<map>.rbxl` : la place, **ouvrable directement dans Roblox Studio** ;
- `reports/<map>.md` : le rapport lisible ; `reports/<map>.json` : le même pour les outils.

## Comment marche le test d'accessibilité

1. Chaque pièce solide (`CanCollide`) devient une « surface » : le rectangle de
   son dessus, vu d'en haut, à une certaine hauteur. Les coins (WedgePart) et
   pièces peu inclinées sont des rampes ; les boules et pièces très inclinées
   n'offrent qu'une petite zone au sommet.
2. On part du SpawnLocation et on explore toutes les surfaces atteignables par
   un saut, à pied ou en tombant (parcours en largeur).
3. Un saut est possible si la hauteur à monter et la distance à franchir
   tiennent dans la trajectoire balistique du personnage (vitesse initiale
   `JumpPower`, gravité, vitesse de marche), avec une marge de sécurité de 10 %.
4. Les pads de saut (attribut `Vitesse` ou `LaunchVelocity` de type Vector3)
   ajoutent des trajectoires de propulsion.
5. Un collectible est accessible s'il est à portée de main (debout ou en
   sautant) d'une surface atteinte.

**Valeurs physiques utilisées** (défauts Roblox, lus dans la base de réflexion
rbx-dom embarquée dans Lune 0.11.1, version Roblox 0.741) : `Gravity = 196.2`,
`CharacterWalkSpeed = 16`, `CharacterJumpPower = 50`,
`CharacterUseJumpPower = true`, `CharacterJumpHeight = 7.2`. D'où un saut
d'environ **6,37 studs de haut** et **8,15 studs de portée à plat**. Si la place
modifie `StarterPlayer` ou `Workspace.Gravity`, ce sont ses valeurs qui comptent.

### Limites connues (à garder en tête)

- **Approximation géométrique**, pas une simulation physique : les murs ne
  bloquent pas les trajectoires (on peut surestimer l'accès), les pièces sont
  réduites à leur boîte englobante. Un « inaccessible » doit être confirmé en jeu.
- Le **Terrain voxel** n'existe pas hors de Roblox : le validateur lit le plan
  `ServerStorage.PlanTerrain` écrit par la map et transforme ses sols
  « marchables » (dessus des îles) en pièces virtuelles. Le reste du Terrain
  (roche, eau, creusements) n'est pas modélisé ; il est vérifié dans le vrai
  moteur (voir plus haut).
- `Random` est simulé par un générateur maison : les détails aléatoires
  (position exacte d'une fleur…) diffèrent de ceux de Roblox. La structure de
  la map, elle, est identique.
- Les seuils de performance sont des **choix internes prudents**, pas des
  règles Roblox : à recaler avec des mesures sur un vrai téléphone.
- **Aucun test automatique ne mesure le plaisir de jeu.** Seules les données de
  vrais joueurs (rétention J1/J7, durée de session) le font.

## Prochaines étapes prévues

1. **Recherche de niche** à partir des classements Roblox (`apis.roblox.com/explore-api`).
2. **Boucle de jeu propre à la niche choisie** (le noyau commun — sauvegarde,
   récompenses quotidiennes, boutique — est en place).
3. ~~Tests dans le vrai moteur et publication de la place~~ : fait
   (`pipeline/opencloud.py`, section « Roblox Open Cloud » ci-dessus).
4. **Boucle d'amélioration** : lire les statistiques réelles des joueurs,
   corriger, republier.
