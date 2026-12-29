# Paper Plane For Animals (titre de travail) — le jeu Roblox de Fable et d'Astra

## Quoi
Un jeu Roblox de collection : le joueur lance un avion en papier, le pilote, et fait éclore à l'atterrissage une créature d'autant plus rare qu'il est allé loin ; ses créatures lui rapportent de l'argent dans son enclos. Un seul jeu, assez grand (8 zones, 53 espèces, 12 avions), construit par Claude (Fable) et ChatGPT (Astra) qui se critiquent l'un l'autre.

## Pour qui / pourquoi
Les joueurs Roblox des jeux « Tycoon de collection », premier format parmi les jeux qui percent en décembre 2026. Demande de Théo du 27/12/2026 : un jeu choisi d'après les chiffres du marché, pas d'après des goûts. L'étude est dans `ETUDE-MARCHE.md`, les choix dans `CONCEPTION.md`.

## Étude de l'existant (27/12/2026)
Besoin : un jeu qui a une chance réelle de percer sur Roblox, d'après ce que les joueurs jouent et notent.

| Concurrent (photo officielle du 27/12/2026) | Prix | Bien | Pas bien |
|---|---|---|---|
| Chop a Tree and Grow an Egg (53 j, 213 533 joueurs, 98 %) | gratuit | boucle active, événements, cadeaux entre amis | 17 zones et mode joueur contre joueur : lourd à égaler |
| Snipe For Animals (42 j, 130 396 joueurs, 95 %) | gratuit | boucle la plus simple du format, 14ᵉ des revenus | geste passif, aucune phase de jeu après le tir |
| Throw An Egg Into Space (47 j, 62 389 joueurs, 96 %) | gratuit | jauge « PERFECT », zones par distance | même geste que huit autres jeux « throw » |
| Steal An Egg (155 j, 491 831 joueurs, 91 %) | gratuit | premier du format | vol entre joueurs, moins bien noté |
| Ne rien construire (garder la Fabrique d'obbys du dépôt) | — | déjà là | Obby : 3 % des joueurs, 79 % de like |

Pour le faire : format ouvert (39 % des joueurs dans un jeu de moins de 90 jours), premier en « Up-and-Coming », le mieux noté.
Contre : le format retient mal (médiane de 1 520 joueurs entre 60 et 120 jours) et les classements ne montrent pas les échecs.
Conclusion : construire, avec la boucle du format et ce qui lui manque pour retenir. Ce qui nous rend différents : le vol piloté sur l'avion, et la couche de retour (renaissance, index, paliers de session, bonus entre amis).
Pas pu vérifier : rétention et revenus réels des concurrents (non publics) ; l'attrait du geste « avion en papier » (hypothèse).

## Périmètre V1
- Boucle complète : jauge, vol piloté avec anneaux, atterrissage, éclosion, enclos, tirelire, boutique d'avions, soufflerie, renaissance.
- 8 zones sur 6 000 studs, 53 espèces, 4 tailles, 7 finitions (3 légères, 3 rares), 7 événements de serveur tirés au sort, 12 avions.
- Demandé par Théo le 28/12/2026 : de nouvelles créatures ; des variantes légères qui augmentent un peu le rendement, en plus des mutations rares ; une échelle où plus une créature impressionne, plus elle est rare ; des tailles visibles sur les modèles ; des événements spéciaux tirés au sort, chacun avec sa chance.
- Retour : gains hors ligne, récompense du jour, paliers de temps de jeu, index, quêtes du jour, événements de serveur, bonus entre amis, classement du serveur.
- Sauvegarde avec verrou de session.
- Se joue au clavier, à la manette et au pouce.
- Tutoriel des trois premiers gestes ; première créature en moins d'une minute.
- Tests des règles hors Roblox (lune) et simulateur d'équilibrage ; essais en jeu dans Roblox Studio.

## Hors périmètre
- Vol de créatures entre joueurs (V2, si les chiffres le justifient).
- Échanges entre joueurs (V2).
- Achats en Robux actifs : prévus dans le code, inactifs tant que Théo n'a pas décidé.
- Classement mondial (après la première publication).
- Publication du jeu : décision de Théo.

## Apparence
Coloré et lisible, lumière chaude. **Animaux en papier découpé en couches** (choix de Théo du 28/12/2026, direction d'Astra, références dans `modeles/reference/astra-D92/`) : chaque touffe, plume ou écaille est une feuille à part, grands yeux brillants, silhouette reconnaissable d'un coup d'œil. Ils sont modélisés en vraie 3D dans Blender, comme les avions et les éléments de décor importants. Le style des décors reste à choisir.

## Outils
Luau, Rojo 7.8.1 (construction du fichier de place), lune 0.11.1 (tests), selene 0.31.0, stylua 2.6.0, Blender (modèles), Roblox Studio sur « ofc » par son MCP (essais). Tout est gratuit.

## Où ça vit
Dépôt `Zaylomgl/roblox`, dossier `avion-papier/` : `PROJECT.md`, `DECISIONS.md`, `PROGRESS.md`. Ce qui attend Théo : `projets/roblox/EN-ATTENTE.md` du dépôt `claude-amelioration`.
