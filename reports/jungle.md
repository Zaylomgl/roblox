# Rapport de validation — jungle

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 11054 (dont 629 non ancrées) |
| Lumières (dont avec ombres) | 94 (5) |
| Particules / s | 537 |
| Scripts | 67 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 3626 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 120 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
  - `Workspace.Monde.Habitants.Habitant_jardin.Part`
- ⚠️ **[Performance] TROP_DE_PIECES** — 11054 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 185 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.temple.Part (≈7490 studs², Y=75.1)`
  - `Workspace.Monde.Lieux.temple.Part (≈7199 studs², Y=74)`
  - `Workspace.Monde.Lieux.temple.Part (≈5533 studs², Y=81.1)`
  - `Workspace.Monde.Lieux.temple.Part (≈5283 studs², Y=80)`
  - `Workspace.Monde.Lieux.temple.Part (≈3871 studs², Y=87.1)`
  - `Workspace.Monde.Lieux.temple.Part (≈3663 studs², Y=86)`
  - `Workspace.Monde.Lieux.cite.Part (≈2610 studs², Y=10.8)`
  - `Workspace.Monde.Lieux.temple.Part (≈2506 studs², Y=93.1)`
  - `Workspace.Monde.Lieux.temple.Part (≈2339 studs², Y=92)`
  - `Workspace.Monde.Lieux.cite.Part (≈1882 studs², Y=12.1)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
