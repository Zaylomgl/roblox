# Rapport de validation — nuits

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 2 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 19814 (dont 342 non ancrées) |
| Lumières (dont avec ombres) | 89 (3) |
| Particules / s | 138 |
| Scripts | 52 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 2045 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 12 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
  - `Workspace.Monde.Habitants.Habitant_depart.Part`
- ⚠️ **[Performance] TROP_DE_PIECES** — 19814 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 104 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.chapelle.Part (≈3048 studs², Y=42.8)`
  - `Workspace.Monde.Lieux.chapelle.Part (≈2201 studs², Y=44.1)`
  - `Workspace.Monde.Lieux.village.Part (≈783 studs², Y=19)`
  - `Workspace.Monde.Lieux.village.Part (≈760 studs², Y=19)`
  - `Workspace.Monde.Lieux.village.Part (≈655 studs², Y=19)`
  - `Workspace.Monde.Lieux.village.Part (≈591 studs², Y=19.2)`
  - `Workspace.Monde.Lieux.village.Part (≈571 studs², Y=19.2)`
  - `Workspace.Monde.Lieux.village.Part (≈551 studs², Y=19)`
  - `Workspace.Monde.Lieux.village.Part (≈540 studs², Y=36)`
  - `Workspace.Monde.Lieux.village.Part (≈496 studs², Y=19.2)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
