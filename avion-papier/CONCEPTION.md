# Conception — « Paper Plane For Animals » (titre de travail)

Ce document est le **contrat** entre les deux auteurs du jeu : Claude (Fable) et ChatGPT (Astra). Chaque choix renvoie à un chiffre de [ETUDE-MARCHE.md](ETUDE-MARCHE.md) (sections notées § n) ou est marqué « hypothèse ».

## 1. Le jeu en une phrase

Le joueur lance un avion en papier depuis son terrain, monte dessus et le pilote ; plus il va loin, plus la zone où il atterrit est rare ; l'endroit de l'atterrissage fait éclore une créature, qui rejoint son enclos et lui rapporte de l'argent chaque seconde.

## 2. Pourquoi ces choix

| Choix | Raison chiffrée |
|---|---|
| Tycoon de collection | Premier sous-genre en « Up-and-Coming » et « Top Trending », like médian 95 %, 30 jeux récents ≥ 5 000 CCU (§ 2, § 4) |
| Jauge de précision, distance, zones, enclos qui rapporte | Boucle commune aux douze succès récents du format (§ 4) |
| Créatures animales et œufs | « egg » 96 % de like, « animals » 92 % ; aucune licence (§ 4) |
| Serveurs de 6 joueurs, un terrain chacun | 5 à 8 joueurs par serveur chez les succès du format (§ 4) |
| Pas de vol entre joueurs en V1 | Formats avec vol moins bien notés : 85 % et 91 % contre 95 à 98 % (§ 5) |
| Renaissance, index, hors ligne, récompense du jour, paliers de temps de jeu, bonus entre amis | Le format retient mal (§ 6) ; Roblox mesure les jours de jeu sur 28 jours, le temps de jeu et le jeu entre amis (§ 7) |
| Palier de récompense à 20 minutes | Sessions de 19 minutes et plus : rétention et retours par jour les plus hauts (§ 7) |
| Première créature en moins de 60 secondes | Signal « départ pendant la première session » sous 60 s et sous 180 s (§ 7) |
| Un seul bouton, pilotage facultatif | 48 % des joueurs alternent ordinateur et téléphone (§ 7) |
| Textes du jeu en anglais, regroupés dans un module | Tous les titres en tête des classements sont en anglais ; le français s'ajoutera par traduction |
| Aucun achat aléatoire en Robux | Règle « Paid random items » (§ 7) ; les tirages de la V1 sont gratuits |
| **Le geste : lancer et piloter un avion en papier** | **Hypothèse** (voir fin du § 8 de l'étude) : le seul jeu d'avions en papier classé a 98,9 % de like sur 235 280 votes mais 48 joueurs et aucune collection ; phase active comme Race An Egg (97 %), Grow Wings (96 %), Chop a Tree (98 %) |

## 3. Boucle détaillée

1. **Lancer.** Sur le pas de tir du terrain, une jauge oscille. Un appui l'arrête : `qualite` de 0 à 1, « PERFECT » au-dessus de 0,95.
2. **Vol.** Le personnage est assis sur l'avion. Le serveur a déjà fixé la distance de base. En vol, le joueur peut tourner à gauche et à droite pour passer dans des **anneaux** (chaque anneau ajoute de la distance) ; sans rien toucher, l'avion vole droit.
3. **Atterrissage.** Le serveur calcule la distance finale, la zone, puis tire la créature (espèce selon la zone et la chance, taille, mutation). Écran d'éclosion, d'autant plus spectaculaire que la créature est rare.
4. **Retour.** Le joueur revient sur son terrain. La créature va dans l'enclos s'il reste une place, sinon dans le sac. La tirelire de l'enclos est encaissée.
5. **Dépenser.** Meilleur avion (portée et chance), emplacements d'enclos, niveau de la soufflerie.
6. **S'entraîner.** Sur la soufflerie du terrain, la **puissance** monte tant qu'on y reste.
7. **Renaître.** Remise à zéro de l'argent, de la puissance et des avions contre un multiplicateur permanent ; les créatures et l'index restent.

## 4. Contenu

### Zones (distance en studs depuis le pas de tir)

| N° | id | Nom affiché | Début | Fin |
|---|---|---|---|---|
| 1 | `prairie` | Sunny Meadow | 0 | 150 |
| 2 | `foret` | Whisper Forest | 150 | 400 |
| 3 | `lagon` | Coral Lagoon | 400 | 800 |
| 4 | `canyon` | Dusty Canyon | 800 | 1 400 |
| 5 | `glacier` | Frost Peaks | 1 400 | 2 200 |
| 6 | `volcan` | Ember Volcano | 2 200 | 3 200 |
| 7 | `nuages` | Cloud Kingdom | 3 200 | 4 500 |
| 8 | `espace` | Starfall | 4 500 | 6 000 |

Au-delà de 6 000 : la zone 8 continue (distance plafonnée à 6 400).

### Espèces (50 + 3 secrètes)

Raretés : `commun` Common, `peu_commun` Uncommon, `rare` Rare, `epique` Epic, `legendaire` Legendary, `mythique` Mythic, `secret` Secret.
Règle fixée le 28/12/2026 : plus une créature impressionne, plus elle est rare. Une espèce d'allure spectaculaire n'est jamais Rare ou moins.

| Zone | commun | commun | peu commun | rare | épique | légendaire |
|---|---|---|---|---|---|---|
| prairie | `lapin` Bunny | `poussin` Chick | `mouton` Sheep | `cochon` Piglet | `renard` Fox | `kirin_fleuri` Sunbloom Kirin |
| foret | `ecureuil` Squirrel | `herisson` Hedgehog | `hibou` Owl | `cerf` Deer | `ours` Bear | `gardien_mousse` Ancient Moss Guardian |
| lagon | `crabe` Crab | `tortue` Turtle | `pelican` Pelican | `dauphin` Dolphin | `requin` Shark | `leviathan_corail` Coral Leviathan |
| canyon | `lezard` Lizard | `suricate` Meerkat | `chameau` Camel | `scorpion` Scorpion | `condor` Condor | `sphinx` Sand Sphinx |
| glacier | `pingouin` Penguin | `phoque` Seal | `renard_polaire` Arctic Fox | `morse` Walrus | `yeti` Yeti | `mammouth_aurore` Aurora Mammoth |
| volcan | `salamandre` Salamander | `chauve_souris` Ember Bat | `tatou` Magma Armadillo | `lynx_braise` Cinder Lynx | `golem` Lava Golem | `dragon` Dragon |
| nuages | `colombe` Dove | `mouton_nuage` Cloud Sheep | `pegase` Pegasus | `griffon` Griffin | `baleine_ciel` Sky Whale | `dragon_foudre` Storm Dragon (mythique) |
| espace | `lapin_lune` Moon Bunny | `meduse` Cosmic Jelly | `renard_comete` Comet Fox | `ours_etoile` Star Bear | `baleine_galaxie` Galaxy Whale | `dragon_celeste` Celestial Dragon (mythique) |

Ce tableau donne les six espèces qui complètent chaque zone (`Formules.zonesCompletes`, ligne de la zone dans l'index).

En plus, hors des six de leur zone (ligne « Special animals » de l'index, avec les secrètes) : `roc_tempete` Tempest Roc (nuages, légendaire), `phenix_solaire` Sunfire Phoenix (volcan, mythique).

Secrètes : `grue_origami` Origami Crane (toutes zones), `dragon_papier` Golden Paper Dragon (zones 6 à 8), `paon_eclipse` Eclipse Peacock (zone 8 seulement).

Remplacées le 28/12/2026 (les fiches enregistrées qui les portaient sont nettoyées par `Profil.migrer`) : `poney`, `esprit_bois`, `kraken`, `mammouth`, `phenix`.

**Tailles** (chance, revenu, échelle du modèle) : `mini` 10 %, × 0,9, × 0,7 ; `normal` 82 %, × 1, × 1 ; `grand` Large 7,5 %, × 1,4, × 1,35 ; `geant` Giant 0,5 %, × 2,5, × 1,8.

**Finitions** (chance, revenu) : `aucune` 75 % × 1 ; légères `a_pois` Speckled 10 % × 1,05, `vichy` Gingham 7 % × 1,10, `gaufree` Embossed 3 % × 1,20 ; rares `doree` Golden 4 % × 1,6, `arc_en_ciel` Rainbow 0,9 % × 2,5, `origami` Origami 0,1 % × 4. Une finition légère ne change que l'habillage : ni lueur, ni particules, ni silhouette.

### Avions (12)

`fleche` Paper Dart (départ), `cahier` Notebook Glider, `journal` Newsprint Wing, `carton` Cardboard Cruiser, `origami` Origami Swift, `balsa` Balsa Wing, `cerf_volant` Kite Wing, `alu` Foil Falcon, `carbone` Carbon Arrow, `reacteur` Jet Paper, `stellaire` Star Glider, `legende` Golden Legend (demande au moins une renaissance).

### Ce qui fait revenir

- **Gains hors ligne** : la tirelire continue de se remplir, plafonnée en heures.
- **Récompense du jour** : série de 7 jours (jours UTC).
- **Paliers de temps de jeu** dans la session : 5, 10, 20 et 30 minutes. Le palier de 20 minutes donne une créature de taille `geant` de la meilleure zone atteinte.
- **Index** : chaque espèce découverte, avec ses mutations et le géant ; une zone complète donne un multiplicateur de revenu permanent.
- **Quêtes du jour** : trois par jour, tirées dans une liste.
- **Événements de serveur** : toutes les dix minutes, un événement de 60 secondes tiré au sort et annoncé 15 secondes avant. Chances : `tailwind` Tailwind 30 % (distance × 1,5), `lucky_skies` Lucky Skies 25 % (chance × 2), `coin_shower` Coin Shower 18 % (revenu × 1,25), `pattern_parade` Pattern Parade 12 % (plus de finitions légères), `giant_breeze` Giant Breeze 8 % (plus de grandes tailles), `golden_hour` Golden Hour 5 % (revenu × 1,75, plus de Golden), `celestial_eclipse` Celestial Eclipse 2 % (revenu × 3, chance × 3). Chances pendant un événement : Pattern Parade, 20 % Speckled, 14 % Gingham, 6 % Embossed (55 % sans finition) ; Giant Breeze, 15 % Large et 2,5 % Giant (72,5 % Normal) ; Golden Hour, 8 % Golden (71 % sans finition). Un bonus de chance (Lucky Skies, Celestial Eclipse) ne change pas la probabilité des Secret. Le bonus de revenu n'est payé que pour les secondes de l'événement (`contexte.debutEvenement`, `contexte.finEvenement`) et jamais hors ligne. L'événement d'un vol est fixé à son lancer.
  Côté serveur (`Serveur/Fenetres.luau`) : une fenêtre vaut sur [début, fin[ ; à l'heure de fin, un lancer ne reçoit plus l'événement ; le bonus de revenu reste dû à un profil tant que son dernier calcul des gains précède la fin, même après un calcul en échec ; l'état complet porte l'événement en cours (`evenement`, `finEvenement`) et l'annonce en attente (`annonce`, `heureAnnonce`). Côté client (`Partage/Bandeau.luau`) : identifiant inconnu ignoré, bandeau masqué dès l'heure atteinte. Dans Studio seulement, les attributs `EssaiEvenement`, `EssaiPeriode` et `EssaiTirage` du `Workspace` forcent l'événement, la période et le nombre tiré.
- **Bonus entre amis** : + 10 % de revenu par ami présent dans le serveur, plafonné à + 50 %.
- **Classement** : meilleure distance et argent gagné, dans le serveur (le classement mondial viendra après la première publication).

### Achats en Robux

Aucun en V1. Les emplacements sont prévus dans le code (`x2 Cash`, `VIP`, `Auto Throw`) avec un identifiant à 0, donc inactifs : créer un pass demande l'accord de Théo.

## 5. Objectifs d'équilibrage (pour le simulateur)

Un joueur moyen (jauge à 0,8 en moyenne, 30 % des anneaux, un lancer toutes les 25 secondes, achète dès qu'il peut) doit :

| Jalon | Cible |
|---|---|
| Première créature | moins de 60 s |
| Premier achat d'avion | 2 à 4 min |
| Zone 2 atteinte | 3 à 6 min |
| Zone 3 atteinte | 12 à 20 min |
| Zone 4 atteinte | 35 à 60 min |
| Première renaissance possible | 90 à 150 min |
| Zone 8 atteinte | pas avant 3 renaissances |
| Enclos plein pour la première fois | 2 à 4 min (six emplacements, un lancer toutes les 25 secondes) |
| Premier emplacement supplémentaire achetable | avant que l'enclos soit plein |

À tout moment le prochain achat utile doit être à moins de 5 minutes de revenu (pas de mur), mesuré à partir du premier revenu. Le simulateur joue plusieurs graines et publie les écarts (conventions de la critique d'Astra, I5).

## 6. Architecture et répartition

Projet Rojo, tout sous `avion-papier/`. **Un fichier n'a qu'un auteur.**

```
avion-papier/
  default.project.json                    Claude
  src/Partage/        → ReplicatedStorage.Partage
    Catalogue.luau                        Astra   données de jeu (aucune API Roblox)
    Formules.luau                         Astra   calculs purs
    Textes.luau, Reseau.luau              Claude
    Regles.luau                           Astra   toutes les règles, fonctions pures sur le profil
    Profil.luau                           Astra   profil par défaut, migration, validation
    Bestiaire.luau, Hangar.luau           Claude  apparence des créatures et des avions
    Bandeau.luau                          Claude  choix du bandeau des événements (fonction pure)
  src/Serveur/        → ServerScriptService.Serveur
    Noyau/Sauvegarde.luau                 Astra   DataStore avec verrou de session (repris de src/ServerScriptService/Noyau)
    Principal.server.luau, Monde.luau, Terrains.luau, Vol.luau   Claude
    Fenetres.luau                         Claude  fenêtres des événements et bonus de revenu dû (module pur)
  src/Client/         → StarterPlayer.StarterPlayerScripts.Client             Claude
  tests/                                  Astra   tests lune des modules purs
  outils/simulation.luau                  Astra   simulateur d'équilibrage et rapport
  modeles/                                Claude  scripts Blender et maillages
```

Les modules d'Astra n'utilisent **aucune API Roblox** sauf `Sauvegarde.luau` (DataStore reçu en paramètre pour être testable). Ils sont tous dans `src/Partage/` pour que le client affiche les mêmes calculs que le serveur ; seul le serveur modifie un profil.

Un module qui en appelle un autre du même dossier écrit, pour marcher à la fois dans Roblox et sous lune :

```lua
local Catalogue = if script then require(script.Parent.Catalogue) else require("./Catalogue")
```
 Pas de `Color3`, pas de `Vector3` : les couleurs sont des tableaux `{r, g, b}` de 0 à 255. Le hasard est toujours un paramètre `rng` (fonction qui rend un nombre dans [0, 1[). L'heure est toujours un paramètre `maintenant` (secondes Unix).

### 6.1 `Catalogue.luau`

```lua
Catalogue.RARETES   -- liste ordonnée : { id, nom, couleur = {r,g,b}, rang }
Catalogue.ZONES     -- liste ordonnée : { id, nom, debut, fin, rang }
Catalogue.ESPECES   -- dictionnaire id → { id, nom, zone, rarete, revenu, poids }   (revenu = argent par seconde, taille normale, sans mutation)
Catalogue.TAILLES   -- dictionnaire id → { id, nom, echelle, multiplicateur, chance }
Catalogue.MUTATIONS -- dictionnaire id → { id, nom, multiplicateur, chance, couleur }
Catalogue.AVIONS    -- liste ordonnée : { id, nom, prix, portee, chance, renaissancesRequises }
Catalogue.SALLE     -- niveaux de la soufflerie : { prix, gainParSeconde }
Catalogue.EMPLACEMENTS = { depart = 6, max = 30, prix = function(n) end }
Catalogue.SAC_MAX = 40
Catalogue.HORS_LIGNE_HEURES_MAX = 8
Catalogue.QUOTIDIEN -- 7 récompenses : { type = "argent"|"chance"|"creature", ... }
Catalogue.PALIERS_TEMPS -- { { secondes = 300, ... }, ... }
Catalogue.QUETES    -- modèles de quêtes : { id, texte, type = "lancers"|"distance"|"perfects"|"especes"|"argent", cible, recompense }
Catalogue.CODES     -- dictionnaire code → récompense
Catalogue.zoneDe(distance) → zone
Catalogue.especesDe(zoneId) → liste
```

Les `id` sont exactement ceux du § 4 : le Bestiaire de Claude s'appuie dessus.

### 6.2 `Formules.luau`

```lua
Formules.distanceBase(puissance, avion, renaissances) → studs        -- lancer parfait, sans anneau
Formules.distance(puissance, avion, renaissances, qualite, anneaux, evenement) → studs   -- plafonnée à 6 400
Formules.anneauxMax(distanceBase) → entier                             -- pour borner ce que le client déclare
Formules.revenuCreature(creature, profil) → argent par seconde
Formules.revenuTotal(profil, contexte) → argent par seconde            -- contexte = { amis = n, evenement = id|nil, pass = {} }
Formules.prixVente(creature) → argent
Formules.coutRenaissance(renaissances) → { argent, distance }
Formules.multiplicateurRenaissance(renaissances) → nombre
Formules.tirerCreature(zoneId, chance, rng) → { espece, taille, mutation }
Formules.abreger(nombre) → texte        -- 1.2K, 3.4M, 5.6B…
```

### 6.3 `Regles.luau`

Chaque fonction modifie `profil` sur place et rend `true, resultat` ou `false, "code_erreur"`. Elle ne modifie rien quand elle échoue.

```lua
Regles.avancer(profil, maintenant, contexte) → gainTirelire            -- fait avancer la tirelire ; hors ligne plafonné
Regles.preparerLancer(profil, qualite, contexte) → { distanceBase, anneauxMax }
Regles.atterrir(profil, lancer, anneaux, rng, maintenant, contexte) → {
    distance, zone, creature = { uid, espece, taille, mutation }, rarete,
    destination = "enclos"|"sac"|"vendue", record = bool, nouvelleEspece = bool, encaisse = nombre }
Regles.collecter(profil) → montant
Regles.entrainer(profil, secondes, contexte) → gain
Regles.acheterAvion(profil, id), Regles.equiperAvion(profil, id)
Regles.ameliorerSalle(profil), Regles.acheterEmplacement(profil)
Regles.placer(profil, uid), Regles.ranger(profil, uid), Regles.vendre(profil, uid), Regles.vendreTout(profil, filtre)
Regles.meilleurEnclos(profil)                                          -- remplit l'enclos avec les meilleures créatures
Regles.renaitre(profil)
Regles.reclamerQuotidien(profil, maintenant, rng)
Regles.reclamerPalier(profil, indice, secondesSession, rng)
Regles.quetesDuJour(profil, maintenant, rng), Regles.reclamerQuete(profil, id)
Regles.utiliserCode(profil, code)
Regles.resume(profil, contexte) → table envoyée au client (argent, revenu, puissance, distanceMax, prochain achat conseillé…)
```

### 6.4 `Profil.luau`

```lua
Profil.nouveau(maintenant) → profil
Profil.migrer(donnees, maintenant) → profil valide (complète les champs manquants, écarte les valeurs impossibles)
```

Champs : `version, argent, argentTotal, puissance, niveauSalle, avion, avions, renaissances, meilleureDistance, lancers, perfects, emplacements, enclos (liste), sac (liste), index, tirelire, dernierPassage, quotidien = { jour, serie }, paliers, quetes, codes, tutoriel, reglages, prochainUid`.

Créature : `{ uid, espece, taille, mutation }`.

## 7. Critique croisée

1. Astra critique l'étude et ce document avant de coder (`CRITIQUE-ASTRA.md`).
2. Claude contrôle la PR d'Astra : tests relancés, fichiers relus, simulateur rejoué.
3. Astra contrôle la PR de Claude : code relu, écarts avec ce contrat.
4. Deux allers-retours au plus ; ce qui reste en désaccord va à Théo avec les deux avis.
