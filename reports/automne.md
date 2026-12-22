# Rapport de validation — automne

**Statut : ✅ OK** — 0 erreur(s), 4 avertissement(s), 2 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 6610 (dont 335 non ancrées) |
| Lumières (dont avec ombres) | 59 (2) |
| Particules / s | 746 |
| Scripts | 38 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 2251 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 120 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
  - `Workspace.Monde.Habitants.Habitant_moulin.Part`
- ⚠️ **[Performance] TROP_DE_PARTICULES** — 746 particules/s au total (seuil interne : 600).
- ⚠️ **[Performance] TROP_DE_PIECES** — 6610 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 205 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.pagode.Part (≈1124 studs², Y=19.5)`
  - `Workspace.Monde.Lieux.pagode.Part (≈1039 studs², Y=27.2)`
  - `Workspace.Monde.Lieux.pagode.Part (≈842 studs², Y=36)`
  - `Workspace.Monde.Lieux.depart.Part (≈811 studs², Y=19)`
  - `Workspace.Monde.Lieux.depart.Part (≈756 studs², Y=19)`
  - `Workspace.Monde.Lieux.depart.Part (≈711 studs², Y=19)`
  - `Workspace.Monde.Lieux.pagode.Part (≈665 studs², Y=44.2)`
  - `Workspace.Monde.Lieux.depart.Part (≈637 studs², Y=19)`
  - `Workspace.Monde.Lieux.pagode.Part (≈632 studs², Y=28.1)`
  - `Workspace.Monde.Lieux.depart.Part (≈625 studs², Y=19.2)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
