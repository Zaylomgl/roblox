# Rapport de validation — fjord

**Statut : ✅ OK** — 0 erreur(s), 4 avertissement(s), 2 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 20900 (dont 596 non ancrées) |
| Lumières (dont avec ombres) | 94 (3) |
| Particules / s | 744 |
| Scripts | 58 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 2973 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 120 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
  - `Workspace.Monde.Habitants.Habitant_cascade.Part`
- ⚠️ **[Performance] TROP_DE_PARTICULES** — 744 particules/s au total (seuil interne : 600).
- ⚠️ **[Performance] TROP_DE_PIECES** — 20900 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 296 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.ruines.Part (≈2386 studs², Y=18.8)`
  - `Workspace.Monde.Lieux.ruines.Part (≈1719 studs², Y=20.1)`
  - `Workspace.Monde.Lieux.eglise.Part (≈1200 studs², Y=279.5)`
  - `Workspace.Monde.Lieux.depart.Part (≈884 studs², Y=87)`
  - `Workspace.Monde.Lieux.depart.Part (≈868 studs², Y=104)`
  - `Workspace.Monde.Lieux.depart.Part (≈842 studs², Y=87)`
  - `Workspace.Monde.Lieux.depart.Part (≈679 studs², Y=97.1)`
  - `Workspace.Monde.Lieux.depart.Part (≈679 studs², Y=87.2)`
  - `Workspace.Monde.Lieux.depart.Part (≈643 studs², Y=87.2)`
  - `Workspace.Monde.Lieux.depart.Part (≈611 studs², Y=87)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
