# Rapport de validation — canyon

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 7696 (dont 589 non ancrées) |
| Lumières (dont avec ombres) | 94 (3) |
| Particules / s | 224 |
| Scripts | 63 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 4058 |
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
- ⚠️ **[Performance] TROP_DE_PIECES** — 7696 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 242 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.cite.Part (≈3122 studs², Y=54.8)`
  - `Workspace.Monde.Lieux.cite.Part (≈2255 studs², Y=56.1)`
  - `Workspace.Monde.Lieux.depart.Part (≈782 studs², Y=15)`
  - `Workspace.Monde.Lieux.depart.Part (≈766 studs², Y=32)`
  - `Workspace.Monde.Lieux.depart.Part (≈700 studs², Y=15)`
  - `Workspace.Monde.Lieux.depart.Part (≈646 studs², Y=15)`
  - `Workspace.Monde.Lieux.depart.Part (≈635 studs², Y=38.9)`
  - `Workspace.Monde.Lieux.depart.Part (≈635 studs², Y=38.9)`
  - `Workspace.Monde.Lieux.depart.Part (≈634 studs², Y=32)`
  - `Workspace.Monde.Lieux.depart.Part (≈607 studs², Y=15)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
