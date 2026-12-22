# Rapport de validation — dinos

**Statut : ✅ OK** — 0 erreur(s), 3 avertissement(s), 3 info(s).

## Chiffres clés

| Mesure | Valeur |
|---|---|
| Pièces | 5724 (dont 1191 non ancrées) |
| Lumières (dont avec ombres) | 29 (2) |
| Particules / s | 78 |
| Scripts | 65 |
| Spawns | 1 |
| Pads de saut | 0 |
| Collectibles accessibles | 0 / 0 |
| Surfaces atteintes depuis le spawn | 0 / 1411 |
| Saut théorique (hauteur / portée à plat) | 6.37 / 9.17 studs |
| Sauvegarde (DataStore) / Monétisation (Marketplace) / Badges | oui / oui / non |

## Problèmes

- ⚠️ **[Rétention] PEU_DE_COLLECTIBLES** — Seulement 0 collectible(s) : la boucle d'exploration risque d'être trop courte (seuil interne : 10).
- ⚠️ **[Performance] PIECES_NON_ANCREES** — 342 pièce(s) non ancrée(s) hors d'un dossier de physique : elles vont tomber et coûter du calcul.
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
- ⚠️ **[Performance] TROP_DE_PIECES** — 5724 pièces (seuil interne mobile : 4000).
- ℹ️ **[Accessibilité] GRANDES_SURFACES_NON_ATTEINTES** — 36 grande(s) surface(s) (≥100 studs²) jamais atteintes depuis le spawn. Décor normal, ou zone coupée du reste : à vérifier. Les 10 plus grandes :
  - `Workspace.Monde.Jeu.Enclos.Enclos7.Part (≈1971 studs², Y=18.2)`
  - `Workspace.Monde.Jeu.Enclos.Enclos4.Part (≈1971 studs², Y=18.2)`
  - `Workspace.Monde.Jeu.Enclos.Enclos3.Part (≈1971 studs², Y=18.2)`
  - `Workspace.Monde.Jeu.Enclos.Enclos8.Part (≈1971 studs², Y=18.2)`
  - `Workspace.Monde.Jeu.Enclos.Enclos6.Part (≈1971 studs², Y=18.2)`
  - `Workspace.Monde.Jeu.Enclos.Enclos2.Part (≈1971 studs², Y=18.2)`
  - `Workspace.Monde.Jeu.Enclos.Enclos5.Part (≈1971 studs², Y=18.2)`
  - `Workspace.Monde.Jeu.Enclos.Enclos1.Part (≈1971 studs², Y=18.2)`
  - `Workspace.Monde.Jeu.Enclos.Enclos2.Dalle (≈1840 studs², Y=18.6)`
  - `Workspace.Monde.Jeu.Enclos.Enclos8.Dalle (≈1840 studs², Y=18.6)`
- ℹ️ **[Rétention] PAS_DE_BADGES** — Aucun badge : les badges donnent des objectifs à long terme aux joueurs.
- ℹ️ **[Organisation] PIECES_A_LA_RACINE** — 1 pièce(s) directement dans Workspace (pas rangées dans un dossier).
  - `Workspace.A_lire`

---
_Rapport généré automatiquement par `pipeline/validate.luau`. L'accessibilité est une estimation géométrique (voir pipeline/README.md) : un « inaccessible » doit être confirmé en jeu._
