# Rapport de validation — lavande-jardin

**Statut : ✅ OK** — 0 erreur(s), 1 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 2982 (dont 581 non ancrées) |
| Lumières (dont avec ombres) | 32 (2) |
| Particules / s | 78 |
| Scripts | 71 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 1373 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 68 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Jeu.Potagers.Potager1.Part (≈2066 studs², Y=26.2)`
  - `Workspace.Monde.Jeu.Potagers.Potager6.Part (≈2066 studs², Y=26.2)`
  - `Workspace.Monde.Jeu.Potagers.Potager4.Part (≈2066 studs², Y=26.2)`
  - `Workspace.Monde.Jeu.Potagers.Potager5.Part (≈2066 studs², Y=26.2)`
  - `Workspace.Monde.Jeu.Potagers.Potager3.Part (≈2066 studs², Y=26.2)`
  - `Workspace.Monde.Jeu.Potagers.Potager7.Part (≈2066 studs², Y=26.2)`
  - `Workspace.Monde.Jeu.Potagers.Potager2.Part (≈2066 studs², Y=26.2)`
  - `Workspace.Monde.Jeu.Potagers.Potager8.Part (≈2066 studs², Y=26.2)`
  - `Workspace.Monde.Jeu.Potagers.Potager8.Dalle (≈1932 studs², Y=26.6)`
  - `Workspace.Monde.Jeu.Potagers.Potager7.Dalle (≈1932 studs², Y=26.6)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
