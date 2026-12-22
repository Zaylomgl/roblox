# Rapport de validation — canyon

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 2 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 6803 (dont 343 non ancrées) |
| Lumières (dont avec ombres) | 60 (3) |
| Particules / s | 225 |
| Scripts | 38 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 3537 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 120 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
  - `Workspace.Monde.Habitants.Habitant_tour.Part`
- ⚠️ **[Performance] TROP_DE_PIECES** — 6803 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 274 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.cite.Part (≈3058 studs², Y=50.8)`
  - `Workspace.Monde.Lieux.cite.Part (≈2209 studs², Y=52.1)`
  - `Workspace.Monde.Lieux.depart.Part (≈875 studs², Y=71)`
  - `Workspace.Monde.Lieux.depart.Part (≈836 studs², Y=71)`
  - `Workspace.Monde.Lieux.depart.Part (≈820 studs², Y=88)`
  - `Workspace.Monde.Lieux.depart.Part (≈672 studs², Y=71.2)`
  - `Workspace.Monde.Lieux.depart.Part (≈639 studs², Y=81.1)`
  - `Workspace.Monde.Lieux.depart.Part (≈639 studs², Y=71.2)`
  - `Workspace.Monde.Lieux.depart.Part (≈623 studs², Y=71)`
  - `Workspace.Monde.Lieux.depart.Part (≈607 studs², Y=71)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
