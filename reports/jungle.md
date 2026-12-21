# Rapport de validation — jungle

**Statut : ✅ OK** — 0 erreur(s), 2 avertissement(s), 2 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 7839 (dont 47 non ancrées) |
| Lumières (dont avec ombres) | 45 (4) |
| Particules / s | 177 |
| Scripts | 14 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 2684 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] TROP_DE_PIECES** — 7839 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 200 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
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

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
