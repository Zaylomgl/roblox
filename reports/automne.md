# Rapport de validation — automne

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 7638 (dont 589 non ancrées) |
| Lumières (dont avec ombres) | 107 (2) |
| Particules / s | 555 |
| Scripts | 63 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 2752 |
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
- ⚠️ **[Performance] TROP_DE_PIECES** — 7638 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 214 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.pagode.Part (≈1157 studs², Y=27.5)`
  - `Workspace.Monde.Lieux.pagode.Part (≈1069 studs², Y=35.6)`
  - `Workspace.Monde.Lieux.pagode.Part (≈945 studs², Y=35.2)`
  - `Workspace.Monde.Lieux.pagode.Part (≈866 studs², Y=44.4)`
  - `Workspace.Monde.Lieux.depart.Part (≈819 studs², Y=19)`
  - `Workspace.Monde.Lieux.depart.Part (≈795 studs², Y=19)`
  - `Workspace.Monde.Lieux.depart.Part (≈781 studs², Y=36)`
  - `Workspace.Monde.Lieux.depart.Part (≈780 studs², Y=19)`
  - `Workspace.Monde.Lieux.pagode.Part (≈765 studs², Y=44)`
  - `Workspace.Monde.Lieux.depart.Part (≈706 studs², Y=19)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
