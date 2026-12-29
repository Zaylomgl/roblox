# Essai dans Roblox Studio — marche à suivre

> Procédure à jour, ligne par ligne, avec un résultat à remplir : `PROCEDURE-STUDIO.md` (28/12/2026). Ce fichier reste pour les étapes de mise en ligne (images, modèles, sons), qui demandent l'accord de Théo.

À faire sur « ofc » par la session qui a le MCP Roblox Studio, quand le PC est libre. Chaque étape nourrit une ligne de `../GRILLE-CRITIQUE.md`.

1. Mettre le dépôt à jour puis ouvrir `avion-papier/place/PaperPlaneForAnimals.rbxl` (outil `open_place`, chemin du fichier).
2. Lancer le jeu (`start_stop_play`), lire la console (`get_console_output`) : aucune erreur attendue (A2). Le message « DataStore indisponible, profils gardés en mémoire » est normal dans une place non publiée.
3. Chronométrer trois fois, profil neuf : de l'apparition à la première créature (A1, cible 60 s). Capturer chaque consigne du guide (A3).
4. Jouer la boucle : pas de tir, THROW, jauge, vol (clavier puis manette), anneaux, éclosion, retour, encaissement, achat d'un emplacement, soufflerie, achat du deuxième avion (B1 à B5). Chronométrer un lancer complet (B2).
5. Ouvrir chaque panneau du menu et capturer (F3). Refaire à 390 px de large avec le simulateur d'appareils (A4).
6. `essais/planche.luau` en mode Édition : capture des 53 créatures, des 7 finitions, des 4 tailles et des 12 avions (F2, C3).
7. Survoler chaque zone avec la caméra d'édition : une capture par zone (F1).
8. Mesures : nombre de pièces, images par seconde, mémoire après dix minutes (E4).
9. Images : envoyer `images/*.jpg` (guide `rbx-open-cloud-usage` ou `upload_image`), reporter les identifiants dans `Ambiances.luau` (sols) et `Hangar.luau` (papiers).
10. Modèles : importer `modeles/glb/*.glb` (guide `rbx-import-asset`), remplacer les avions en pièces par les maillages.
11. Sons : chercher des sons gratuits dans la boutique de créateurs (`search_asset`), reporter les identifiants dans `src/Client/Sons.luau` (F5).
12. Noter la grille, corriger, refaire.

Ce qui a déjà été vérifié hors Studio : `PROGRESS.md`.
