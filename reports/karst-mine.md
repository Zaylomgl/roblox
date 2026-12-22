# Rapport de validation — karst-mine

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 4339 (dont 524 non ancrées) |
| Lumières (dont avec ombres) | 75 (1) |
| Particules / s | 78 |
| Scripts | 65 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 1386 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 72 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
  - `Workspace.Monde.Habitants.Habitant_filon5.Part`
- ⚠️ **[Performance] TROP_DE_PIECES** — 4339 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 114 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.depart.Part (≈926 studs², Y=174.8)`
  - `Workspace.Monde.Lieux.depart.Part (≈855 studs², Y=175)`
  - `Workspace.Monde.Lieux.depart.Part (≈787 studs², Y=175)`
  - `Workspace.Monde.Lieux.depart.Part (≈772 studs², Y=192)`
  - `Workspace.Monde.Lieux.depart.Part (≈721 studs², Y=175)`
  - `Workspace.Monde.Lieux.depart.Part (≈721 studs², Y=175)`
  - `Workspace.Monde.Lieux.depart.Part (≈666 studs², Y=191.9)`
  - `Workspace.Monde.Lieux.depart.Part (≈666 studs², Y=191.9)`
  - `Workspace.Monde.Lieux.depart.Part (≈658 studs², Y=175.2)`
  - `Workspace.Monde.Lieux.depart.Part (≈630 studs², Y=175)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
