# Rapport de validation — fjord

**Statut : ✅ OK** — 0 erreur(s), 4 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 19398 (dont 597 non ancrées) |
| Lumières (dont avec ombres) | 94 (3) |
| Particules / s | 1066 |
| Scripts | 63 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 3181 |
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
- ⚠️ **[Performance] TROP_DE_PARTICULES** — 1066 particules/s au total (seuil interne : 600).
- ⚠️ **[Performance] TROP_DE_PIECES** — 19398 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 249 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.ruines.Part (≈2386 studs², Y=22.8)`
  - `Workspace.Monde.Lieux.ruines.Part (≈1719 studs², Y=24.1)`
  - `Workspace.Monde.Lieux.depart.Part (≈882 studs², Y=107)`
  - `Workspace.Monde.Lieux.depart.Part (≈865 studs², Y=124)`
  - `Workspace.Monde.Lieux.depart.Part (≈844 studs², Y=107)`
  - `Workspace.Monde.Lieux.eglise.Part (≈788 studs², Y=311.5)`
  - `Workspace.Monde.Lieux.depart.Part (≈689 studs², Y=132.6)`
  - `Workspace.Monde.Lieux.depart.Part (≈689 studs², Y=132.6)`
  - `Workspace.Monde.Lieux.depart.Part (≈677 studs², Y=107.2)`
  - `Workspace.Monde.Lieux.depart.Part (≈677 studs², Y=117.1)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
