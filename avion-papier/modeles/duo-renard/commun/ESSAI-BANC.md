# Essai du banc commun (Claude, 28/12/2026)

Commande, depuis la racine de ce dossier, sur DESKTOP-IVCOBID :

    & "C:\Users\theoadmin\Documents\Codex\2026-12-27\new-chat-4\outils\blender-5.2.6-windows-x64\blender.exe" -b --factory-startup -t 8 -P commun\essai_banc.py -- sortie-essai brouillon

Résultat : 8,3 secondes, quatre fichiers écrits dans `sortie-essai` (`heros.png`, `tour.png`, `petit.png`, `comptes.json`), et cette ligne :

    COMPTES {"triangles_total": 1022, "triangles_par_groupe": {"corps": 960, "museau": 62}, "objets": 2, "feuilles_de_papier": 1, "feuilles_non_fermees": 0, "plus_gros_maillage": 960, "limite_roblox_par_maillage": 20000, "taille": [1.0, 1.35, 1.0], "brouillon": true, "blender": "5.2.6 LTS"}

Le même script donne les mêmes comptes avec le module `bpy` 5.3.1 dans l'environnement de Claude.
Lancé par Claude hors de tout bac à sable : cela ne dit pas si le bac à sable d'Astra laisse lancer Blender.

## Banc version 2 (28/12/2026)

Changements : cadrage plus serré, fond gris continu (le sol ne garde que l'ombre), et `visage.png` (la tête de près, sous deux angles : 35° et 0°), les deux derniers demandés par Astra.

Essai sur DESKTOP-IVCOBID avec le renard de Claude :

    & "<blender.exe>" -b --factory-startup -t 8 -P claude\renard_claude.py -- sortie-essai brouillon

Résultat : 17,6 secondes, cinq fichiers écrits (`heros.png`, `tour.png`, `petit.png`, `visage.png`, `comptes.json`), 65 722 triangles, 188 feuilles, aucune feuille non fermée.
Le renard d'Astra (`astra/renard_astra.py`, commit `4906d05`) passe aussi sur ce banc chez Claude, avec le module `bpy` 5.3.1, à condition d'importer `bpy` avant `bmesh`.
