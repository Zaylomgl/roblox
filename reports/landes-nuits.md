# Rapport de validation — landes-nuits

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 9821 (dont 469 non ancrées) |
| Lumières (dont avec ombres) | 70 (3) |
| Particules / s | 117 |
| Scripts | 65 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 1749 |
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
- ⚠️ **[Performance] TROP_DE_PIECES** — 9821 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 75 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.ruines.Part (≈1641 studs², Y=50.8)`
  - `Workspace.Monde.Lieux.ruines.Part (≈1176 studs², Y=52.1)`
  - `Workspace.Monde.Lieux.eglise.Part (≈1136 studs², Y=51.5)`
  - `Workspace.Monde.Lieux.hameau.Part (≈767 studs², Y=47)`
  - `Workspace.Monde.Lieux.hameau.Part (≈738 studs², Y=47)`
  - `Workspace.Monde.Lieux.hameau.Part (≈670 studs², Y=47)`
  - `Workspace.Monde.Lieux.phare.Part (≈605 studs², Y=47.5)`
  - `Workspace.Monde.Lieux.hameau.Part (≈581 studs², Y=47.2)`
  - `Workspace.Monde.Lieux.eglise.Part (≈565 studs², Y=64.9)`
  - `Workspace.Monde.Lieux.eglise.Part (≈565 studs², Y=64.9)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
