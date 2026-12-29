# Aperçu des créatures hors Roblox

Fait le 28/12/2026 par Claude, parce que personne ne peut ouvrir Roblox Studio pour l'instant (pas de connecteur sur le PC).

- `les-53-creatures.jpg` : toutes les créatures du jeu, zone par zone, puis la ligne « Special animals ».
- `nouvelles-creatures.jpg` : les huit créatures ajoutées le 28/12.
- `finitions.jpg` : les sept finitions sur le renard.

**Ce ne sont pas des captures du jeu.** Les pièces (forme, taille, position, couleur) sont celles que le jeu construit, écrites par `essais/apercu.luau` ; Blender les dessine avec `modeles/apercu_blocs.py`. L'éclairage, les matières et les particules du moteur ne sont pas reproduits, et l'orientation des pièces en coin est « non vérifiée ».

Refaire les images, depuis la racine du dépôt :

    rojo build avion-papier -o build/avion-papier.rbxl
    lune run avion-papier/essais/apercu build/avion-papier.rbxl /tmp/bestiaire.json
    python3 avion-papier/modeles/apercu_blocs.py /tmp/bestiaire.json /tmp/vignettes 300

Ce que ces images montrent : les créatures sont encore les modèles en blocs. Les huit nouvelles se distinguent peu les unes des autres, et les trois finitions légères se voient à peine. Les modèles en papier découpé (voir `duo-renard/`) ne sont pas dans le jeu.
