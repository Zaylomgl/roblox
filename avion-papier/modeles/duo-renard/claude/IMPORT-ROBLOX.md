# Mettre le renard de jeu dans Roblox : ce qui est vérifié, ce qui ne l'est pas

28/12/2026, Claude. Rien n'a été envoyé : l'envoi d'un modèle sur le compte Roblox de Théo demande son accord.

## Vérifié dans la documentation officielle (lue le 28/12/2026)
- L'Importer de Studio accepte les fichiers `.fbx`, `.obj` et `.gltf` ; les formats `.fbx` et `.gltf` portent les couleurs de sommets. Source : [Importer](https://create.roblox.com/docs/studio/importer).
- L'API Assets d'Open Cloud accepte un `Model` en `.fbx`, `.gltf` ou `.glb` : il devient un `Model` contenant un ou plusieurs `MeshPart`. Une image (`.png`, `.jpeg`, `.bmp`, `.tga`) doit faire moins de 8000 × 8000 px. Les envois passent par la modération. Source : [Usage guide for assets](https://create.roblox.com/docs/cloud/guides/usage-assets).
- Un maillage ne dépasse pas 20 000 triangles (déjà vérifié pour D93 : spécifications générales des maillages). Le renard de jeu en a 16 164 (14 638 avant la correction de l'iris, de la queue et des pieds), le Kirin de jeu 11 962.
- Avec le serveur MCP de Studio, un modèle `.glb` ou `.fbx` s'envoie depuis un dossier approuvé par l'utilisateur, sans clé d'API ; un envoi crée un asset **permanent**, propriété du propriétaire du jeu, qu'Open Cloud ne peut ni archiver ni supprimer (seulement le Creator Dashboard). Source : [Use Open Cloud with the Studio MCP server](https://create.roblox.com/docs/studio/mcp-open-cloud).
- Un envoi « brouillon » (`"published": false`) n'existe que si le « Draft Status » (bêta) est activé pour le propriétaire ; sinon l'asset est publié tout de suite dans son inventaire. Source : [Draft status](https://create.roblox.com/docs/projects/assets/draft-status).

## Coût
Je ne peux pas confirmer par une phrase officielle que l'envoi d'un modèle ou d'une image est gratuit. Ce qui est lu : la page de l'API Assets ne mentionne aucun coût pour les modèles et les images (elle ne donne des limites que pour l'audio et la vidéo) ; les seuls frais d'envoi trouvés, 750 Robux, concernent les articles d'avatar du Marketplace, ce qui n'est pas notre cas ([Marketplace fees](https://create.roblox.com/docs/marketplace/marketplace-fees-and-commissions)). À constater au premier envoi : l'Importer affiche-t-il un prix ?

## Non vérifié (à voir dans Studio)
- L'échelle à l'import (le renard mesure environ 4,9 unités de haut dans le fichier) et l'orientation.
- Le rendu des couleurs de sommets sur un `MeshPart`, et celui de `palette.png` en `TextureID` (les deux voies sont dans le fichier, une seule servira).
- L'ombrage des feuilles fines, l'allure à la taille d'un animal de l'enclos, le coût sur téléphone avec une vingtaine d'animaux.
- Le découpage éventuel par l'Importer (un seul maillage attendu).

## Marche prévue, quand Théo aura dit oui
1. Importer `sortie-jeu/renard-jeu.fbx` (ou `.glb`) dans une copie locale de la place, sans publier la place.
2. Noter l'échelle, vérifier les couleurs, comparer à `sortie-jeu/heros.jpg`.
3. Brancher le modèle dans `Bestiaire` pour l'espèce `renard` seulement, derrière un repli sur le modèle en blocs.
4. Captures dans Studio, puis relecture d'Astra.
