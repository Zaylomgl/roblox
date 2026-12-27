# Travail terminé

## 2026-12-27 — Première version complète du code (pas encore essayée dans Roblox Studio)
- Règles, catalogue, profil, sauvegarde, 43 tests et simulateur d'équilibrage : Astra (`src/Partage/Catalogue|Formules|Regles|Profil.luau`, `src/Serveur/Noyau/Sauvegarde.luau`, `tests/`, `outils/`). Contrôlé par Claude : tests relancés (43 sur 43), `selene` et `stylua` propres, rapport d'équilibrage régénéré à l'identique.
- Monde de 8 zones bâti au démarrage (4 632 pièces), 6 terrains, vol piloté avec anneaux, éclosion, enclos dessinés chez chaque client, interface (7 panneaux), guide des premières minutes, ambiance par zone : Claude (`src/Serveur/`, `src/Client/`, `src/Partage/Bestiaire|Hangar|Ambiances|Reseau|Textes.luau`).
- Les 50 créatures et les 12 avions sont faits de pièces simples, sans aucun fichier importé.
- `essais/demarrage.luau` : le serveur démarre dans le moteur simulé du dépôt, un joueur vole, s'entraîne, encaisse, part ; les demandes fausses sont refusées. Commandes : `rojo build avion-papier -o /tmp/avion-papier.rbxl` puis `lune run avion-papier/essais/demarrage /tmp/avion-papier.rbxl`.
- **Non vérifié** : tout ce qui demande le vrai moteur (physique du siège, caméra, interface, sons, téléphone). Les sons n'ont pas encore d'identifiant.

## 2026-12-27 — Étude de marché et conception
- `ETUDE-MARCHE.md` : photo des classements officiels (1 631 jeux, 26 classements, 5 appareils), parts par genre, jeux récents, votes, revenus, retours, signaux de recommandation de Roblox.
- `recherche/` : scripts pour refaire la photo (`collecte.py`) et les tableaux (`analyse*.py`), données du 27/12/2026.
- `CONCEPTION.md` : boucle, contenu, objectifs d'équilibrage, contrat des modules entre Claude et Astra.
