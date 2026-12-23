# Avancement (RPG Givrecendre)

- 2026-12-23 : textures photo CC0 ajoutées (`rpg/textures/polyhaven/`, pas encore sur Roblox) ; massue réaliste (`rpg/blender/massue_realiste.py`, 16 088 triangles, à valider sur image) ; deux essais d'ogre avec `generate_mesh`, jugés trop « dessin animé » (`rpg/apercus/ogre-essais.jpg`), non intégrés.

## 2026-12-23 — Essai de rendu sur l'arène de Grimmulf
- Trois matières (pierre de mur, dallage, bois) générées par code, envoyées sur le compte Roblox (9 images) et posées sur l'arène : `studio/textures-arene.lua`. Retrait : `studio/retirer-rendu-arene.lua`.
- Éclairage de la place passé de `Soft` à `Realistic`.
- Massue modélisée dans Blender (`blender/massue.py`, 5 050 triangles, 25 studs, textures couleur, métal et rugosité) : **aperçu à valider**, pas placée dans le jeu.
- Critique de ChatGPT traitée (détail dans la PR) ; retrait puis repose vérifiés dans Studio.
- Captures : `apercus/arene-avant.jpg`, `apercus/arene-apres.jpg`, `apercus/massue-blender.png`.
- En attente de Théo : enregistrer ou non la place ; valider ou non la massue.
