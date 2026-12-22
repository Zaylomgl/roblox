# Rapport de validation — ville

**Statut : ✅ OK** — 0 erreur(s), 2 avertissement(s), 2 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 10415 (dont 119 non ancrées) |
| Lumières (dont avec ombres) | 183 (1) |
| Particules / s | 106 |
| Scripts | 17 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 6557 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] TROP_DE_PIECES** — 10415 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 733 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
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

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
