# Rapport de validation — ville

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 22192 (dont 1332 non ancrées) |
| Lumières (dont avec ombres) | 265 (1) |
| Particules / s | 106 |
| Scripts | 68 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 7536 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 60 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
  - `Workspace.Monde.Habitants.Habitant_phare.Part`
- ⚠️ **[Performance] TROP_DE_PIECES** — 22192 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 761 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
  - `Workspace.Monde.Ville.Rues.Part (≈20956 studs², Y=14.3)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
