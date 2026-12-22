# Rapport de validation — cerisiers-peche

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 6757 (dont 617 non ancrées) |
| Lumières (dont avec ombres) | 89 (1) |
| Particules / s | 66 |
| Scripts | 66 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 2686 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 60 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
  - `Workspace.Monde.Habitants.Habitant_eau5.Part`
- ⚠️ **[Performance] TROP_DE_PIECES** — 6757 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 505 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Lieux.depart.Part (≈862 studs², Y=11)`
  - `Workspace.Monde.Lieux.depart.Part (≈775 studs², Y=11)`
  - `Workspace.Monde.Lieux.depart.Part (≈659 studs², Y=11.2)`
  - `Workspace.Monde.Lieux.eau5.Part (≈654 studs², Y=11)`
  - `Workspace.Monde.Lieux.depart.Part (≈638 studs², Y=11)`
  - `Workspace.Monde.Lieux.eau4.Part (≈635 studs², Y=11)`
  - `Workspace.Monde.Lieux.depart.Part (≈624 studs², Y=11)`
  - `Workspace.Monde.Lieux.depart.Part (≈611 studs², Y=27.5)`
  - `Workspace.Monde.Lieux.depart.Part (≈611 studs², Y=27.5)`
  - `Workspace.Monde.Lieux.eau3.Part (≈596 studs², Y=11)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
