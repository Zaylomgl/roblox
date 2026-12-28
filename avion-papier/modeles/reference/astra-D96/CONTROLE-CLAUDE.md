# Contrôle par Claude de la mission D96 d'Astra, et ce qui est retenu pour les règles (28/12/2026)

Demande de Théo : de nouvelles créatures par Astra ; des variantes qui augmentent un peu le rendement ; « si une créature devient plus wow, il faut que ce soit un animal un peu plus rare et impressionnant » ; des tailles différentes ; des événements spéciaux avec un taux de chance.

La proposition d'Astra est gardée telle quelle : [AVIS-ASTRA-D96.md](AVIS-ASTRA-D96.md). Images : `01` à `08` et `planche.jpg` (envoyée à Théo).
**C'est de la conception : aucun code n'a changé, aucun modèle 3D de ces créatures n'existe.**

## Images : regardées une par une

| Fichier | Verdict | Remarque |
|---|---|---|
| `01-lapin-common.jpg`, `02-poussin-common.jpg` | retenues | simples, peu de couches : le bas de l'échelle |
| `03-mouton-uncommon.jpg` | retenue | un cran au-dessus : la laine en rangées |
| `04-cochon-rare.jpg` | retenue | collerette, queue en spirale, pose |
| `05-kirin-legendary.jpg` | retenue | nettement plus impressionnant que le renard Epic |
| `06-paon-eclipse-secret.jpg` | retenue | le sommet de l'échelle |
| `07-variantes.jpg` | retenue avec réserve | montre bien « même silhouette, autre habillage » ; le lapin y est plus plat que sur l'image 1 (Astra le dit) |
| `08-tailles.jpg` | retenue avec réserve | proportions approximatives (environ 0,74 / 1 / 1,29 / 1,73 d'après Astra) ; les valeurs exactes restent celles du jeu |

## Calculs refaits par Claude

| Calcul d'Astra | Refait | Résultat |
|---|---|---|
| 50 − 5 remplacées + 8 nouvelles = 53 espèces ; 16 + 8 + 8 + 8 + 7 + 3 + 3 | oui | exact |
| Finitions : les sept chances font 100 % ; rendement moyen 1,0405 avant, 1,0585 après, soit +1,73 % | oui | exact |
| Tailles : 100 % ; rendement moyen 1,0275 ; combiné 1,0691 avant, 1,0876 après | oui | exact |
| Événements : 30 + 25 + 18 + 12 + 8 + 5 + 2 = 100 % | oui | exact |
| Gain direct des événements : 1 620 + 1 350 + 1 440 = 4 410 pièces par heure pour 100 par seconde, soit +1,225 % | oui | exact |
| Tableaux de Pattern Parade, Giant Breeze et Golden Hour : chaque colonne fait 100 % | oui | exact |
| Fox à 20 pièces par seconde ; Storm Dragon à 360 ; Celestial Dragon à 540 | relu dans `Catalogue.luau` (base × coefficient) | exact |
| Chances d'obtenir les trois ajouts (0,050 %, 0,498 %, 0,002 %) | refait avec les poids de la zone | exact à l'arrondi près |

## Vérifié dans le code du jeu

- L'éclosion a lieu à l'atterrissage : il n'y a pas d'œuf à garder pour plus tard. La chance et l'événement sont déjà fixés sur le billet du vol au moment du lancer (`Regles.preparerLancer`). La crainte d'Astra (stocker des œufs pour les ouvrir pendant un événement) ne s'applique donc pas.
- La chance de l'avion multiplie aujourd'hui le poids de toutes les espèces « rares et au-dessus », Secret compris (`Formules.poids`). Écarter les Secret des bonus d'événement demande donc une règle explicite.

## Corrections de Claude

1. **Identifiants** : le code est en français et les mutations actuelles s'appellent `aucune`, `doree`, `arc_en_ciel`, `origami`. On garde ces identifiants, on n'en change aucun, et les nouveaux suivent la même convention. Les noms affichés restent en anglais.
2. **Les deux ajustements Mythic** (poids 500 → 100, revenu × 5/3 pour Storm Dragon et Celestial Dragon) ne sont retenus que si le simulateur d'équilibrage ne montre pas de recul de la progression : à mesurer dans la mission de règles.
3. **Bonus de revenus pendant un événement** : il ne doit compter que pour les secondes réellement passées dans l'événement, et jamais hors ligne. À écrire et à tester.

## Ce qui est retenu pour la mission de règles (D95)

### Espèces : 53

| Emplacement | Avant | Après | Identifiant | Rareté | Poids et revenu |
|---|---|---|---|---|---|
| Sunny Meadow, 6ᵉ | Pony | Sunbloom Kirin | `kirin_fleuri` | Legendary | ceux du Pony |
| Whisper Forest, 6ᵉ | Forest Spirit | Ancient Moss Guardian | `gardien_mousse` | Legendary | ceux du Forest Spirit |
| Coral Lagoon, 6ᵉ | Baby Kraken | Coral Leviathan | `leviathan_corail` | Legendary | ceux du Baby Kraken |
| Frost Peaks, 6ᵉ | Mammoth | Aurora Mammoth | `mammouth_aurore` | Legendary | ceux du Mammoth |
| Ember Volcano, 4ᵉ | Phoenix | Cinder Lynx | `lynx_braise` | Rare | ceux du Phoenix |
| Ember Volcano, ajout | — | Sunfire Phoenix | `phenix_solaire` | Mythic | poids 50, revenu 405 |
| Cloud Kingdom, ajout | — | Tempest Roc | `roc_tempete` | Legendary | poids 500, revenu 300 |
| Starfall, ajout | — | Eclipse Peacock | `paon_eclipse` | Secret | poids 2, revenu 1 500, zone 8 seulement |

Identifiants retirés : `poney`, `esprit_bois`, `kraken`, `mammouth`, `phenix`. Le jeu n'a jamais été publié : aucune sauvegarde de joueur n'existe. Une sauvegarde qui contiendrait une espèce inconnue doit quand même être refusée ou nettoyée proprement, avec un test.

### Finitions : un seul tirage par animal, pas de cumul

| Identifiant | Nom affiché | Chance | Rendement |
|---|---|---:|---:|
| `aucune` | None | 75 % | ×1 |
| `a_pois` | Speckled | 10 % | ×1,05 |
| `vichy` | Gingham | 7 % | ×1,10 |
| `gaufree` | Embossed | 3 % | ×1,20 |
| `doree` | Golden | 4 % | ×1,60 |
| `arc_en_ciel` | Rainbow | 0,9 % | ×2,50 |
| `origami` | Origami | 0,1 % | ×4 |

### Tailles
Inchangées : Mini, Normal, Large, Giant.

### Événements : un tirage toutes les 600 secondes, 60 secondes, jamais « rien »

| Identifiant | Nom affiché | Chance | Effet |
|---|---|---:|---|
| `tailwind` | Tailwind | 30 % | distance ×1,5 |
| `lucky_skies` | Lucky Skies | 25 % | chance de l'avion ×2 |
| `coin_shower` | Coin Shower | 18 % | revenus des enclos ×1,25 |
| `pattern_parade` | Pattern Parade | 12 % | finitions : `aucune` 55 %, `a_pois` 20 %, `vichy` 14 %, `gaufree` 6 %, les autres inchangées |
| `giant_breeze` | Giant Breeze | 8 % | tailles : Normal 72,5 %, Large 15 %, Giant 2,5 %, Mini inchangé |
| `golden_hour` | Golden Hour | 5 % | revenus ×1,75 ; `doree` 8 %, `aucune` 71 % |
| `celestial_eclipse` | Celestial Eclipse | 2 % | revenus ×3 ; chance de l'avion ×3 |

- Les effets sur la distance, la chance, les finitions et les tailles sont ceux de l'événement inscrit sur le billet du vol au lancer, comme aujourd'hui.
- Les bonus de chance des événements ne s'appliquent pas aux espèces Secret.
- Annonce 15 secondes avant le début : côté serveur et affichage (Claude).

## Partage du travail

- **Astra** (ses fichiers : `Catalogue`, `Formules`, `Regles`, `Profil`, `Sauvegarde`, `tests/`, `outils/`) : les règles ci-dessus, leurs tests, le rapport du simulateur avant et après.
- **Claude** (`Bestiaire`, serveur, client, `essais/`) : l'allure provisoire des huit nouvelles espèces et des trois finitions, le tirage des événements côté serveur avec l'annonce, les bandeaux et effets, les essais.

## Ce qui reste le choix de Théo

Tout ce tableau est une proposition sur une branche en brouillon : il peut refuser une créature, un chiffre ou un événement d'un mot. Rien n'est publié.
