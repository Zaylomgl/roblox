# Modèles 3D (Blender)

`avions.py` fabrique dans Blender (5.3, utilisé comme module Python `bpy`) les douze avions en papier, l'anneau et l'œuf, et les exporte en `glb/*.glb`. `planche.jpg` est le rendu de contrôle.

- Un avion est une feuille pliée : 14 à 62 triangles, épaisseur donnée par un modificateur, UV à plat vus du dessus pour y poser les papiers d'Astra (`../images/papier-*.jpg`).
- Les paramètres de chaque avion (longueur, envergure, quille, dièdre, ailettes, second pli, empennage) sont en tête du script ; les dimensions sont celles de `src/Partage/Hangar.luau`.

Régénérer : `pip install bpy` puis `python3 avion-papier/modeles/avions.py --rendu`.

**Pas encore fait** : l'import dans Roblox (il faut Roblox Studio, guide `rbx-import-asset`). En attendant, le jeu dessine les avions avec des pièces simples (`Hangar.luau`) ; il fonctionne sans aucun fichier importé.
