# Travail accompli

## 2026-12-23 — Version 43 : falaises d'ocre au pays de la lavande
- **`lavande-jardin` et `lavande-oeufs`** : les montagnes, blanches et brûlées par la lumière, prennent les ocres de la
  Provence, en contraste avec le violet des champs. Les plaques de terre nue deviennent du blé.
- Changé dans le paysage de la fabrique : les prochains mondes de lavande en profitent.
- Vérifié : tous les tests des deux mondes. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 42 : la fosse des mines
- **Chevalement** au-dessus de chaque veine (`mine`, `karst-mine`) : tour de bois de 40 studs, échelle, treuil, benne
  pleine, grande roue qui tourne. Le fanion et la roue ont la couleur du minerai : on repère sa veine de loin.
- **Fosse de `mine`** : elle était brune et vide. Une couche de roche par gradin (basalte, ardoise, grès rouge) et des
  veines de lave qui rayonnent du fond. Première photo : le cœur de magma.
- **Rochers** : plus de mousse verte ni de lichen à côté de la lave (tous les mondes).
- **Neige**, deuxième remarque de Codex : un feuillage large pouvait encore déborder sur la neige en diagonale. Tout
  l'étalement de la plante est contrôlé (`automne` : de 278 plantes à 57 sur 247 000 ; `boreal-oeufs` : de 18 à 2).
- Vérifié : tous les tests des deux mines ; charge d'affichage de `dinos` et `volcan`. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 41 : des barques de pêche au mouillage
- **Barques à cabine** : coque peinte, filets, caisses, mât et lanterne. Six dans chaque monde de pêche, cinq dans
  `fjord`, trois ou quatre au plus dans `ville` et `jungle`. Elles se placent seules, à flot, loin des ponts et des pontons.
  Réglage d'un nouveau monde avec la mer : `bateaux = 4`.
- **`peche`** : la première photo montre une barque sous les palmiers, au lieu d'une plage vue de haut.
- **Relecture de Codex** : une remarque, juste. Dans `boreal-oeufs`, 281 plantes ordinaires touchaient la neige ; il n'y en
  a plus. Le test ne pouvait pas le voir : il lisait le même réglage que l'erreur. Il lit maintenant la couleur de la neige.
- Vérifié : tous les tests de `peche`, `cerisiers-peche`, `jungle` et `boreal-oeufs` ; charge d'affichage de `ville` et `fjord`.
  **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 40 : sentiers dégagés au bord de la mer et dans la neige
- Remarque de l'agent dans Roblox, confirmée par la mesure : 129 plantes de mer poussaient sur les sentiers de
  `volcan` et 8 sur ceux de `peche` ; dans `boreal-oeufs`, 13 plantes de neige. Il n'y en a plus aucune.
- Le monde donne maintenant ces sentiers au semis des plantes, comme il lui donne déjà les maisons.
- Vérifié : le nouveau test échoue sans la correction ; tous les tests de cinq mondes. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 39 : l'église en bois debout belle de tous les côtés
- **Église** (fjord, landes-nuits) : son arrière était un mur nu. Il porte maintenant une abside ronde à trois
  fenêtres et toit d'écailles pointu, dans l'esprit des églises norvégiennes en bois debout.
- **Avant/après** : l'outil ignorait un changement plus petit que 2 % de la vue, donc un monument entier. Seuil à 0,3 %.
- Vérifié : tous les tests des deux mondes. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — L'aventure de la visite réunie avec les versions 17 à 38
- Le travail de l'autre session, arrêté en cours, est repris ici : aucune des deux versions n'est perdue.
- Adapté aux huit mondes de la fabrique (leur récit et leurs plantes viennent de leur définition).
- Vérifié : règles comparées dans les 18 mondes, robots joueurs sans erreur dans huit mondes. Ce qui restait à essayer
  à la main (voir plus bas, « En cours ») l'est toujours. La page privée n'est pas mise à jour.

## 2026-12-23 — Version 38 : avant/après automatique, et une neige habillée
- **Avant/après** : chaque aperçu refait est comparé à l'ancien (`comparer.mjs`) ; une planche montre ce qui a bougé, et
  une vue devenue plus vide, plus terne ou plus plate est signalée.
- **Où regarder d'abord** : les 72 vues des mondes rangées de la plus vide à la plus fournie. C'est ce classement qui a
  désigné les deux points suivants. Ce n'est pas une note de beauté.
- **Neige** (boreal-oeufs, fjord, mine, île de `peche`) : congères, cornouillers aux tiges rouges et jeunes sapins, au
  lieu d'étendues nues. Une ligne pour un nouveau monde : `nature.hiver = true`.
- **Plage de `ville`** : oubliée en version 37, elle a maintenant sa laisse de mer.
- Vérifié : tous les tests des cinq mondes, avec un nouveau contrôle de la neige. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 37 : de vraies plages
- **Bord de mer** (jungle, pêche, dinos, fjord, volcan) : des roseaux et des nénuphars, plantes d'étang, poussaient
  dans l'eau salée, parfois posés sur le sable. À leur place : varech, coquillages, étoiles de mer et galets au ras
  de l'eau ; oyats par bouquets et bois flotté plus haut. Les lacs gardent leurs plantes d'eau douce.
- Une ligne suffit pour un nouveau monde de la fabrique : `nature.rivage = "Sand"` (matière de sa grève).
- Images des cinq mondes refaites.
- Vérifié : tous les tests des cinq mondes, avec un nouveau contrôle du rivage. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 36 : bois fendu, terrasse servie, nid de paille
- **Billot** : de vrais quartiers de bûche (faces claires, cernes, écorce) et des éclats, au lieu de briques de bois.
- **Terrasse** : tasses, carafe, baleines du parasol ; les chaises ne perdent plus leurs pieds vues de loin.
- **Nid géant** : coussin de paille avec des brins, au lieu d'une matière qui sort tachée de noir dans Roblox.
- **Plus léger** : la pire vue d'`automne` passe à 167 794 triangles (plafond : 175 000).
- Vérifié : formes et charge dans les 18 mondes. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 35 : un kiosque au belvédère
- **Belvédère** (onze mondes) : il n'y avait qu'un plancher et un banc. Il a maintenant un kiosque de charpente
  (dés de pierre, aisseliers courbes, frise ajourée, pignons en éventail, lanterne pendue) et deux marches. Son toit
  est celui du pays : tuiles, planches ou chaume.
- Images de `automne` et `jungle` refaites.
- Vérifié : tous les tests des onze mondes concernés. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 34 : de vraies chouettes, une tente cousue
- **Hibou et harfang des neiges** : tête ronde, visage à deux disques, petit bec crochu, sourcils clairs, poitrail
  moucheté. Ils avaient un corps et une tête de merle.
- **Tente** : lés cousus, bordure claire, haubans, lanterne au mât.
- Vérifié : formes et charge dans huit mondes. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 33 : rochers moussus et objets refaits
- **Rochers** : mousse et lichen aux couleurs de chaque monde, couches de roche visibles, touffes d'herbe au pied
  quand le sol est vert. La mousse était prévue dans la forme, mais aucun monde ne la demandait.
- **Objets** : vraies chaînes (balançoire, ancre), filet de pêche à mailles, bois coupé avec écorce et cernes,
  borne à incendie, longue-vue, foin avec des brins qui dépassent.
- **Plus léger** : `cerisiers-peche` dépassait le plafond de 175 000 triangles par vue (181 593 mesurés avant ces
  changements). Étal, tonneau, corail, puits et petits anneaux sont allégés ; le plafond n'a pas bougé.
- Vérifié : formes et charge dans les 18 mondes, puis de nouveau dans 8 après les dernières retouches ; tous les
  tests d'automne. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 32 : des compagnons qui donnent envie
- **Dragonnet** : le compagnon le plus cher était un oiseau à plumes. C'est maintenant un bébé dragon : ailes à
  membrane, cornes, crête, oreilles en éventail, queue en fer de lance, quatre pattes.
- **Chat, renard, loup** : tête plus grosse, grands yeux, oreilles en triangle, longue queue touffue, gorge lisse
  au lieu d'éclats blancs. Les renards et loups sauvages profitent aussi des oreilles, de la queue et de la gorge.
- **Hibou** : ailes en vraies plumes, sur deux rangs. **Poissons** : nageoires à rayons, queue fourchue, ouïes, bouche.
- **Félin tacheté** : les taches ne cachent plus ses yeux.
- Vérifié : planche de toutes les créatures, formes et charge dans quatre mondes. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 31 : la pyramide de la jungle, le moulin, des motifs nets
- **Pyramide** : chaque étage est bâti en pierres taillées, avec niches, masques, frises de grecques, dallage et mousse.
  Escalier maçonné entre deux rampes en corps de serpent, petit temple à piliers sculptés et crête ajourée au sommet.
  Pas de mousse dans les mondes de désert. Corrigé : un vide de 3 studs entre la dernière marche et le sommet.
- **Moulin** : toit de bardeaux posés un par un, porte sous un encadrement de pierre (le mur la traversait),
  fenêtres avec carreaux et volets.
- **Motifs nets** : ballon, bâches d'étal, voile, parasol, nappe, hamac, jarres et chemise de l'épouvantail
  ont des carreaux et des rayures francs, au lieu de taches floues.
- **Haies** en vraies feuilles, **coraux** en branches fines à bouts clairs.
- Vérifié : formes et charge d'affichage, images. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 30 : des maisons à regarder de près
- **Façades** : volets à lamelles, jardinières de bois sur consoles, touffes de vraies feuilles et corolles ;
  croisillons et volets aussi à l'étage. Le massif de pierre et la jardinière de place ont les mêmes fleurs.
- **Toits** : tuiles vraiment rondes (lumière lissée), bout en croissant au lieu de dents noires.
- **Lanterne** de fer au-dessus de chaque porte, à la place du cube jaune.
- Corrigé : poteaux d'angle qui perçaient le toit, auvent de la porte qui coupait la gouttière, descente d'eau
  à côté de la gouttière. Allégé de loin : la ville et `automne` restent sous la limite d'affichage.
- Vérifié : quatre mondes en image, formes et charge d'affichage. **Pas encore vu dans le vrai Roblox.**

## 2026-12-23 — Version 29 : aquarium du port, étals de métier, et des pavés qui n'avaient rien à faire là
- **Rives et falaises** : dans le vrai Roblox, la matière `Pavement` a l'aspect de pavés posés. Elle servait à des rives et à des parois dans quatre mondes, et à des zones de futurs mondes de la fabrique. Remplacée, avec un test dans chaque monde.
- **Vus par l'agent dans le vrai Roblox (version 27), corrigés** : une habitante apparaissait sur un toit ; l'herbe traversait le plancher des porches (terre battue sous les maisons) ; l'étal du taxi vendait des fruits.
- **Étals de la ville** : maquette de taxi, pneus et plots ; colis, lettres et sac postal ; plantes en pot et arrosoir. Les poteaux ne traversent plus la toile.
- **Aquarium du port** : socle mouluré, algues en rubans, arche de roche, galets, sable ondulé.
- **Feuillages** (serres, bacs, arbustes) : la matière `Grass` les tachetait de noir dans le vrai Roblox ; elle est retirée. Tournesols verts de dos.
- Confirmé dans le vrai Roblox (version 27) : 60 images par seconde dans `ville` et `fjord`, échelle de la tour de guet, serre, fontaine, toits d'ardoise et de tuiles.
- Non vérifié dans Roblox : les changements de cette version.

## 2026-12-23 — Version 28 : ce que l'essai dans le vrai Roblox a montré, corrigé
- **Vus par l'agent dans le vrai Roblox (version 25), corrigés** : la queue de l'avion était montée sur son nez ; l'eau se voyait au fond des barques (plancher fermé, au-dessus de l'eau) ; la crinière du lion de la pagode ressemblait à des cristaux (resculptée dans Blender) ; les vitraux ronds de l'église sont devenus des pétales.
- **Enclos à œufs** : vrais nids de paille tressée sur les socles, bacs de fleurs à corolles et feuillage ; tournesols à deux rangs de pétales pointus ; petites fleurs des prés sur des tiges visibles (elles semblaient flotter).
- **Source chaude** : dégradé bleu, turquoise, or et rouille, gradins de calcaire, contour irrégulier.
- Non vérifié dans Roblox : ces corrections.

## 2026-12-23 — Version 27 : tours de guet, fontaine aux dauphins, serres anciennes
- **Tour de guet** : rondins croisés et cordés, plancher, garde-corps, toit de bardeaux, girouette ; en pierres taillées dans les mondes de lavande. L'échelle passait sous le plancher : elle longe maintenant son bord.
- **Fontaine de la ville** : trois dauphins sculptés dans Blender portent une vasque en coquillage, avec filets d'eau et fond bleu.
- **Bug corrigé** : une surface parasite bouchait les bassins, les jarres et les paniers. Un test vérifie qu'ils restent creux.
- **Serres des mondes jardin** : fonte cintrée, vitres cassées, murets de brique, faîtage ouvragé, lierre.
- **Arbustes et buissons cultivés** : de vraies feuilles qui se chevauchent au lieu de boules lisses, sans coûter plus cher à l'affichage.
- Non vérifié dans Roblox : tout ce qui précède.

## 2026-12-23 — Version 26 : de vrais toits, et des villages plus légers
- **Toits** posés pièce par pièce dans tous les villages : tuiles creuses, ardoises, planches ou chaume selon le monde, lucarnes et auvents compris. Quelques tuiles manquent dans les villages abandonnés ; vraie couche de neige sur les planches du monde de glace.
- La poutre qui perçait le bas de chaque toit est descendue dessous.
- **Neige** : plus d'herbe ni de mousse à moins de 3,5 studs, sauf dans le monde de glace, qui a ses plantes à lui.
- **Bug de vitesse corrigé** : vus de loin, les rochers sculptés gardaient leur version complète (660 triangles au lieu de 210), dans tous les mondes.
- Petits objets (tonneaux, bancs, paniers…) en version légère un peu plus tôt. Les distances sont maintenant au même endroit pour le jeu et pour le test, qui en avait une copie incomplète.
- **Classement** : la prochaine place libre invite le joueur au lieu d'une ardoise vide.
- Non vérifié dans Roblox : tout ce qui précède.

## 2026-12-23 — Version 25 : églises, drakkar et avion
- **Église** : toits couverts d'écailles une par une, flèche évasée à croix dorée, rosaces de verre coloré, poteaux d'angle et croix de Saint-André. Les murs perçaient le bas du toit : corrigé.
- **Drakkar échoué** : la proue finit en crosse sculptée au lieu d'une boule rouge.
- **Avion tombé** : rouille en petites taches autour des tôles, mousse sous le ventre, vitres du poste de pilotage (elles étaient cachées dans la carlingue).
- **Tombes** : le cercle gravé était couché à plat dans la pierre, il est maintenant face au visiteur.
- Les paysages de la fabrique qui ont une église en profitent aussi.
- Non vérifié dans Roblox : tout ce qui précède.

## 2026-12-23 — Version 24 : à chaque paysage ses plantes
- Les 18 mondes partageaient les mêmes herbes et buissons. Chacun a maintenant sa flore, en volume : bananiers, agaves, aloès, tulipes et iris, coquelicots, tournesols et marguerites, blé, mousses, termitières.
- **Deux nouveaux arbres** : le bambou, en massifs (`jungle`, cerisiers, karst), et l'arbre mort (landes, savane, mine, volcan, canyon, forêt des nuits, forêt boréale).
- **Roseaux** : de vraies massettes à épi brun, au bord de l'eau.
- **Camp des nuits** : l'abri du feu avait un trou dans le toit. C'est maintenant une charpente de rondins couverte de bardeaux ; la tour a un toit pointu, les boules lumineuses de la palissade deviennent des lanternes.
- La fabrique en profite : les huit paysages ont leur flore, donc chaque nouveau monde aussi. Un test limite le poids du sous-bois autour du joueur.
- Non vérifié dans Roblox : tout ce qui précède, et les images par seconde avec ces plantes.

## 2026-12-23 — Version 23 : monuments, pierres et statues sculptés dans Blender
- **Pierres levées gravées** : signes lumineux (spirale, soleil, vagues, lune) au creux de la roche, linteaux posés sur leurs deux pierres (l'un d'eux flottait), cristaux au centre du cercle.
- **Rochers, blocs et linteaux** : vraies cassures et arêtes vives, dans tous les mondes.
- **Statues** : deux lions gardiens à la pagode et au sanctuaire, deux têtes de serpent à plumes au pied du temple, un visage géant couvert de mousse derrière les ruines.
- **Toits japonais** : pans courbes, rangs de tuiles, coins relevés, chevrons visibles d'en dessous.
- **Couleurs mesurées dans le vrai Roblox** (nuancier) : le tissu des fanions, tentes et bannières sortait presque noir ; il change de matière partout. Herbe éclaircie, terres et lavande moins criardes.
- La fabrique y gagne d'un coup : chaque nouveau monde utilise ces pierres, statues et toits.
- Non vérifié dans Roblox : tout ce qui précède, sauf la mesure du nuancier.

## 2026-12-23 — Version 22 : sept mondes essayés dans le vrai Roblox, et ce qu'on y a vu
- **Confirmé dans Studio sur la version 21** : jambes du cavalier visibles sur le cheval, l'oie et le pingouin (la cause était bien `AnimationConstraint`), selles, animaux lisses, herbe courte au départ, aile refusée en barque. Essai automatique : 48 réussites, 1 échec.
- **Caméra collée à la tête après un voyage** (`volcan`) : on arrivait le dos à 2,5 studs d'un mur. Le même défaut existait au départ de `mine`, `karst-mine`, `jungle`, `automne`, `canyon`, `fjord` et dans trois hameaux. Chaque arrivée cherche maintenant une place dégagée, et un test le contrôle partout.
- **Sapin devant l'écran** (`nuits`) : le feuillage où passe la caméra s'efface, le tronc reste.
- **Barque** : on est assis sur le banc du milieu, et non plus debout au-dessus.
- **Départ des courses** : une cloche sous un petit toit remplace le bloc uni. **Enclos à œufs** : des nids de paille cerclés de couleur remplacent les disques rouge vif.
- **Ville** : le métier s'affiche en français et en anglais au-dessus du joueur.
- **Échec « de travers de 40° »** : sur la capture, le personnage touche le mât de l'arche ; il glissait sans doute le long. L'essai le reconnaît et nomme l'obstacle.
- **Nuancier** (`mondes/studio/nuancier.luau`) : pour mesurer ce que chaque matière fait d'une couleur dans Roblox (fanions presque noirs, herbe trop foncée).
- Non vérifié dans Roblox : les corrections ci-dessus ; panneaux au téléphone ; jeu à deux.

## 2026-12-23 — Version 21 : ce que l'essai du cheval dans Roblox a montré
- **Confirmé dans Studio** : le cheval est net et regarde où il va ; les onze émojis essayés s'affichent ; un œuf volé, ramené et éclos dans les deux mondes essayés.
- **Jambes du cavalier cachées dans la monture** : Roblox remplace les articulations des personnages (`Motor6D` devient [`AnimationConstraint`](https://devforum.roblox.com/t/avatar-joint-upgrade-aju-phase-2-rollout-updated-migration-recommendations/4656414)), et le jeu ne pliait que les anciennes. Il plie les deux. Cause très probable, pas encore confirmée dans Studio.
- **Selle des bêtes à œufs** : c'était une caisse. C'est maintenant un tapis brodé et un siège de cuir tendus sur le dos de chaque bête, avec les jambes posées de chaque côté du cou.
- **Animaux tricotés** : la matière « Fabric » leur donnait des mailles de laine. Poils et plumes sont lisses, comme les feuilles et les fleurs des potagers.
- **Herbe rase au départ** dans tous les mondes, comme la lavande.
- **Essai automatique** : il marche avec `MoveTo`, va à pied jusqu'aux boutons d'action, et contrôle les jambes du cavalier et le sens du cheval.
- Non vérifié dans Roblox : les corrections ci-dessus.

## 2026-12-23 — Version 20 : un vrai cheval, et un joueur qui fait n'importe quoi
- **Cheval sculpté dans Blender** (`mondes/sculpture/`) : muscles, crinière, selle, bride et étriers. La forme est écrite dans le code (122 ko) : rien à envoyer chez Roblox.
- **Cheval de travers** : dans la visite, il avançait de côté. Corrigé. D'après le code, le vrai jeu n'avait pas ce défaut.
- **Cavalier enfoncé** : il était assis dans sa monture, dans la visite et dans le vrai jeu. Chaque monture dit maintenant où est sa selle ; le pingouin, qui se tient debout, a la sienne derrière les épaules. Les jambes passent de chaque côté.
- **Joueur imprévisible** : deux robots font 260 gestes dans le désordre dans chaque monde, un autre 400 dans la visite. Défaut trouvé : on pouvait être en barque sous l'aile du planeur. En relisant le code autour, deux autres cas ont été fermés : la barque emmenée à terre par la carte, et la monture appelée sur la tyrolienne. Liste de tout ce qu'un joueur peut faire : `mondes/ESSAIS-JOUEUR.md`.
- **Émojis invisibles dans Roblox** : l'oie sortait en carré vide, et la pièce du compteur d'argent en blanc. Neuf émojis trop récents remplacés partout, avec un test qui interdit les suivants.
- **Essai pour le vrai Roblox** : `mondes/studio/essai-joueur.luau` refait ces gestes dans Studio, avec la vraie physique.
- Enclos et potagers libres : « Libre · Open » au lieu de « … ». Lavande plus basse au village. Plus de « +0 par seconde » pendant que l'œuf éclot.
- Non vérifié dans Roblox : tout ce qui précède, sauf le constat des émojis.

## 2026-12-23 — Version 19 : ce que le deuxième essai dans Roblox a montré
- **Correction confirmée dans Studio** : plus d'erreur `Faune:262` en quatre lancements, 17 onglets dans le carnet, enseigne lisible.
- **Sol trop haut** : sur les captures, la dalle et les socles de l'enclos n'apparaissent pas, l'herbe les recouvre. D'après la taille des poteaux à l'image, le sol dépasse d'un stud environ (estimation, pas une mesure). `mondes/moteur/Systemes/Sol.luau` mesure au lancement comment Roblox dessine un cube de sol à moitié plein, et corrige le relief. La fiche 📋 affiche l'écart restant.
- **Premier œuf** : un débutant qui hésitait un peu plus d'une seconde le perdait à coup sûr. Le premier nid laisse maintenant 4 secondes, et la gardienne court moins vite que lui tant qu'il n'a rien rapporté. Un test joue la scène avec hésitation et arrêt, pour les trois œufs. Que ce soit la cause des œufs perdus dans Studio est probable, pas prouvé : la console de Studio dit maintenant quand et où chaque œuf est perdu.
- **Première image** : dans les mondes à enclos et à potagers, le joueur apparaissait sous son enseigne. Il apparaît maintenant dans l'allée, face à l'arche ou à son potager, à une place vérifiée pour chacun des huit terrains.
- **Lisibilité** : onglets du carnet sur deux rangées, croix de fermeture visible, trois messages à la fois au plus, titre au-dessus de la tête montré aux autres joueurs seulement, herbe du terrain plus courte.
- Un vieux défaut trouvé en route : un changement de corps sans mort signalée livrait l'œuf tout seul à l'enclos.
- Non vérifié dans Roblox : toutes ces corrections.

## 2026-12-23 — Version 18 : la PR 9 réunie avec la fabrique, et premier essai dans Roblox
- **Visite dans le navigateur ouverte aux mondes de la fabrique** (`./mondes/visite/visite.sh <nom>`) : créatures animées, jeux courts, météo et prénoms compris. Un monde neuf se juge sur un téléphone, sans Roblox.
- Défaut trouvé en visitant : le joueur apparaissait dans un étal (mine), une tente (nuits), un banc (ville) ou un lampadaire (cerisiers). `mondes/lib/depart.luau` choisit la place libre la plus proche ; un contrôle le vérifie dans chaque monde.
- Premier nid : la gardienne va un peu moins vite (17,5 au lieu de 19). Il ne restait qu'environ 4 studs d'avance à un débutant ; un test en garde 12.
- Défaut de la visite corrigé : chaque touffe de lavande y arrêtait le joueur comme un arbre. On ne pouvait pas atteindre le « Mas des Oies », et l'œuf se perdait en route. Le vrai jeu n'avait pas ce défaut.
- **Premier essai dans le vrai Roblox** (`oasis-oeufs`, par l'agent relié à Studio) : le monde se charge, l'interface s'affiche. Une erreur trouvée et corrigée : Roblox démarre les scripts d'écran dans un ordre libre, et cinq d'entre eux pouvaient ajouter leur onglet avant que le carnet existe. Un test démarre maintenant chaque monde dans sept ordres différents et compare les écrans.
- Vu sur la même capture : le nom sur l'enseigne de l'enclos était minuscule (une vraie taille est maintenant écrite sur chaque panneau, `mondes/lib/textes.luau`) et l'enseigne bouchait la première image du monde (le joueur apparaît face à une vue dégagée).
- Non vérifié dans Roblox : ces trois corrections, les déplacements, le vol d'œuf, les autres mondes.

## 2026-12-23 — Version 17 : les jardins, un contrôle de types, et tout réuni
- **Mode Jardin** (`mondes/moteur/Modes/jardin.luau`) : huit potagers autour d'un marché, dix plantes qui poussent même en l'absence du joueur, quatre serres oubliées où trouver les graines rares, entraide entre voisins, marché qui réclame une plante, sept mutations selon le temps qu'il fait.
- **Plantes en peau lisse** (`mondes/moteur/Cultures.luau`) : sept silhouettes ; pièces simples gardées en secours (`mondes/lib/potager.luau`).
- **Fabrique** : sixième mode, 33 mélanges. Deux mondes gardés : `lavande-jardin` et `pastel-jardin`, avec images et page Roblox. Première renaissance vers 34 minutes de jeu parfait, d'après le robot de rythme.
- **Visite dans le navigateur** : les deux jardins y sont jouables, et les plantes y poussent aussi page fermée.
- **Contrôle de types** (`pipeline/types/controler.sh`, étape 6 du pipeline) : tous les scripts confrontés à l'API officielle. Aucune faute trouvée dans le jeu ; une page de fautes volontaires vérifie l'outil à chaque lancement.
- **PR 7 et 8 réunies** : chacune passait seule, ensemble quatre mondes échouaient à leurs contrôles. Dans deux d'entre eux, un nom de forme servait deux fois (« dragon ») : la tête sculptée d'une église effaçait le dragon de la fabrique. Corrigé, avec un test qui interdit ce doublon. Dans les deux autres, un test attendait une maison ou un phare que ces mondes n'ont pas.
- **Essai dans Studio plus court** : le bilan 📋 dit quoi essayer ensuite, et son bouton ⏩ montre la suite sans attendre (plantes mûres, monnaie). Studio seulement, avec un test qui le vérifie. Les fichiers à ouvrir se téléchargent à part sur GitHub (« jeux »).
- **Visite réparée** : la réunion des PR avait laissé des gestes de côté : trois mondes ne s'y préparaient plus, et les œufs de `dinos` ne se prenaient plus. Le pipeline compare maintenant la visite au jeu, pour tous les mondes (`mondes/visite/gestes.sh`), et un robot y joue sur GitHub à chaque pull request qui touche aux mondes. Dès son premier passage, il a trouvé que la musique, absente pour les deux jardins, y arrêtait la partie : corrigé.
- **Fuite dégagée** : dans les mondes à œufs, un rocher simple du sentier pouvait barrer la route tout droit entre un nid et les enclos. Plus aucun, avec un test. Cela touchait la visite et les appareils où Roblox refuse les modèles 3D.
- **Terrains des joueurs dégagés** : dans les cinq mondes à terrains (œufs, dinosaures, jardins), le classement, le moulin ou un feu de camp pouvaient tomber dans l'enclos ou le potager d'un joueur. Corrigé, avec un test. Plantes mûres moitié plus grandes : elles se perdaient dans leur carré.
- Non vérifié : tout cela dans le vrai moteur Roblox.

## 2026-12-22 — Version 15 : des mondes en continu, avec leur boutique
- **Fabrique de mondes** (`mondes/fabrique/`, `mondes/nouveau-monde.sh`) : 8 paysages, 5 modes de jeu, 29 mélanges. Elle choisit d'après les classements, compose, garde la plus belle graine, teste, dessine et écrit la page Roblox en français et en anglais.
- **Six premiers mondes fabriqués** : `boreal-oeufs`, `cerisiers-peche`, `karst-mine`, `landes-nuits`, `lavande-oeufs`, `savane-nuits`. Chacun passe les mêmes contrôles qu'un monde écrit à la main.
- **Agent GitHub du jeudi** (`.github/workflows/mondes.yml`) : un monde par semaine dans une pull request, pause quand trois attendent un avis.
- **Boutique dans chaque monde** (`mondes/moteur/Boutique.luau`) : passes, bonus d'un quart d'heure, fête pour tout le serveur, et monnaie là où elle n'améliore aucune chance. Cachée, bouton compris, tant que les articles n'existent pas sur Roblox. Rien n'est tiré au sort ; en survie, on ne vend que du style.
- **Une page Roblox par monde** : `opencloud.py` refuse de publier un monde sans la sienne ; `mondes/lancement/<nom>.md` contient tout ce qu'il faut recopier.
- **Beauté mesurée** : cadres choisis sur le relief (sujet entier, pas de câble ni de panneau devant l'objectif), puis images contrôlées (clarté, contraste, couleur, aplats).
- **Quinze créatures en peau lisse** (`mondes/moteur/Bestiaire.luau`) : pingouin, oie, autruche, phénix, dragon, licorne, griffon, quatre bêtes de la nuit, quatre monstres marins. Même squelette que les animaux de la version 13 : elles clignent des yeux, ouvrent la gueule, galopent ou se dandinent, et s'allègent de loin. Planche : `mondes/apercus/bestiaire.jpg`.
- **Villages et coins de vie** des versions 12 et 13 dans les huit paysages de la fabrique : places pavées à leurs couleurs, neige ou sable entre les maisons, objets choisis pour chaque paysage.
- Museau du cheval refait : il ressemblait à un fourmilier sur les affiches.
- **De vrais œufs** dans le mode « Vole un œuf » : coquille lisse à pois, zigzag ou étoiles selon la rareté, qui frémit de temps en temps ; l'œuf doré se voit au nid et dans les mains.
- Défaut trouvé dans les mondes déjà écrits : les yeux brillants du dinosaure et du cerf de nuit restaient sur place quand la tête tournait. Corrigé.
- Défaut trouvé par l'essai à blanc sur GitHub : l'agent ne trouvait pas Playwright et n'aurait livré aucun monde. Corrigé ; les outils d'image sont vérifiés avant de composer.
- **Relecture indépendante** (agent `relecteur`), défauts trouvés et corrigés : refaire un monde par son nom pouvait en changer l'idée ; les chances affichées à la forge ignoraient le marteau porté ; la monnaie vendue améliorait des chances à la pêche et à la mine ; le bouton de la boutique restait visible quand rien n'était en vente ; une page promettait de cuisiner ses poissons ; le travail du jeudi finissait en vert même si GitHub refusait la pull request.
- Défaut plus ancien, dans le noyau commun : un achat dont le reçu revenait pendant la sauvegarde était accordé avant d'être enregistré. Corrigé, avec un test (`src/ServerScriptService/Noyau/Achats.luau`).
- Un test relance la commande écrite en tête de chaque monde fabriqué et compare : le même monde, à la lettre près.
- Les montagnes, maisons, prix, créatures et objets des versions 8 à 16 servent aussi aux mondes fabriqués. Le robot de rythme et le contrôle des écrans, boutique pleine, les couvrent.
- Faits de vente vérifiés sur extraits de la documentation Roblox (`recherche/rapport-revenus-et-decors.md`).
- Non vérifié : tout cela dans le vrai moteur Roblox, un achat réel, et l'agent du jeudi sur la branche par défaut.

## 2026-12-23 — En cours, arrêté à la demande du propriétaire : l'aventure dans la visite
- Boucle automatique arrêtée. La douzième liste (551 à 600) n'est ni écrite ni cochée.
- Code écrit (`mondes/visite/aventure.luau`, `aventure.js`) : histoire, courses, trésors, compagnons, cuisine, missions du jour, merveilles. Lu dans le vrai jeu.
- Vérifié : lint ; les deux anciens essais de la visite (`essai.mjs`, `essai-jeux.mjs`) passent encore ; au fjord seulement, un essai à la main de l'histoire, d'une grotte, d'un sommet, d'un trésor, d'une tyrolienne, des pierres, d'une course et d'un compagnon.
- Reste à faire : essayer les perles, les esprits, la cuisine, les photos, les commandes de la mine, les chantiers et l'œuf doré ; écrire un essai automatique de l'aventure ; regarder les écrans ; mesurer le rythme des jeux.
- La page privée n'a pas été mise à jour avec ce travail. Les mondes Roblox n'ont pas changé pour les joueurs.

## 2026-12-22 — Version 16 : la visite devient jouable
- `AMELIORATIONS.md`, 501 à 550 : faits et cochés.
- Visite (`mondes/visite/`) : une version courte de chaque jeu, dans le navigateur (`jouer.js`, `modes.js`), avec sons fabriqués sur place (`sons.js`) et météo (`effets.js`). Bourse, améliorations, défis et partie gardée.
- Les règles viennent du code du vrai jeu (`regles.luau`) : `verifier.mjs` compare tirages, qualités, prix et chances, et échoue s'ils diffèrent.
- `essai-jeux.mjs` : un robot joue à chaque sorte de jeu et doit réussir. À lancer à la main, il ne tourne pas sur GitHub.
- Simplifié par rapport au jeu : on y est seul, sans histoire en chapitres, sans courses, sans compagnons ni événements partagés.
- Les mondes Roblox n'ont pas changé : les fichiers `.rbxl` de la version 15 restent valables.
- Non vérifié : le vrai moteur Roblox ; la visite sur un vrai téléphone (fluidité et sons).

## 2026-12-22 — Version 15 : des matières qui tiennent de près
- `AMELIORATIONS.md`, 451 à 500 : faits et cochés.
- Visite : douze matières calculées par `mondes/visite/matieres.py` (aucune photo, aucun droit), lues par `mondes/visite/matieres.js`. Brins d'herbe dressés, ombres douces, pied des murs assombri, mots des panneaux.
- Mondes : `mondes/moteur/Monuments.luau`, huit ouvrages (colonne, pierre usée, stèle, phare, moulin, dragon, longue-vue, panneau solaire). Pagode, cabines et classement refaits.
- Défauts trouvés en se promenant puis par les nouveaux contrôles : mots blancs sur bois blanc, poteaux devant les mots, rochers dans les maisons (volcan, fjord, pêche, automne). Corrigés, chacun avec un contrôle qui échoue sur l'ancien code.
- La ville dépassait la limite de triangles avec le phare : étals et voitures lointaines allégés, limite inchangée.
- Non vérifié : tout cela dans le vrai moteur Roblox ; la fluidité de la visite sur un vrai téléphone, alors que ces matières lui demandent plus de travail.

## 2026-12-22 — Version 14 : se promener dans les mondes sans Roblox
- `AMELIORATIONS.md`, 401 à 450 : faits et cochés.
- Visite en 3D des dix mondes dans un navigateur (`mondes/visite/`), pensée pour un téléphone : marcher, voler, visite guidée, carte, habitants, jour et nuit, avis à copier. Mise en ligne dans une page privée.
- La promenade a montré des défauts invisibles sur les images d'aperçu : bornes, départs de course, haies, lierre, station du volcan, fontaine, temple, rochers accrochés aux parois, sols noirs trop sombres. Corrigés.
- Défaut trouvé par les contrôles : fabriqué deux fois de suite, un même monde n'avait pas tout à fait les mêmes lierres ni les mêmes rochers. Corrigé (`B.graine` remet les compteurs à zéro), avec un test.
- Les nouveaux objets dépassaient la limite de triangles dans cinq mondes : allégés, limite inchangée.
- Un test de plus dans les dix mondes, et un essai automatique de la page (`mondes/visite/essai.mjs`), à lancer à la main : il ne tourne pas sur GitHub.
- Non vérifié : les mondes dans le vrai moteur Roblox ; la visite sur un vrai téléphone (fluidité comprise).

## 2026-12-22 — Version 13 : ceux qui habitent les mondes
- `AMELIORATIONS.md`, 351 à 400 : faits et cochés.
- Personnages refaits (`mondes/moteur/Gens.luau`) : visage sculpté, dix coiffures, cinq tenues, mains, coudes et genoux. Une garde-robe par monde (`mondes/lib/decor.luau`), sans jumeaux.
- Animaux refaits (`mondes/moteur/Pelages.luau`) : pattes à plusieurs segments, encolure, mâchoire, paupières, lapin et félins à part.
- Attitudes (`Chair.pose`, `Betes.client.luau`) : saluer, parler, brouter, s'asseoir, rugir, picorer. Deux passants qui se croisent s'arrêtent discuter (`Faune.client.luau`).
- Plafonds inchangés : personnages et bancs allégés, forêt un peu plus claire autour du village abandonné de « nuits ».
- Deux tests de plus : articulations et attitudes (dix mondes), passants qui discutent (« ville » et « automne »).
- Non vérifié : tout cela dans le vrai moteur Roblox. Les attitudes n'ont été vues qu'en images fixes, dessinées hors de Roblox.

## 2026-12-22 — Version 12 : plus léger, et des villages habités
- `AMELIORATIONS.md`, 301 à 350 : faits et cochés.
- Deux versions de chaque créature et objet selon la distance (`Betes.client.luau`), retrait hors de portée. Vue la plus chargée, finesse « Belle » : ville de 439 000 à 172 000 triangles d'objets, malgré les ajouts ; les neuf autres mondes entre 65 000 et 163 000.
- Vingt-huit nouveaux objets (`mondes/moteur/Places.luau`), posés par `mondes/lib/places.luau` dans les endroits les plus vides.
- Sol des villages refait dans `Relief.luau` : place pavée, terre, herbe.
- Défaut trouvé par les nouveaux tests : de loin, un chapeau de fleurs disparaissait entièrement. Corrigé.
- Défaut trouvé pendant le travail : les bacs d'arbres empêchaient les événements de démarrer. Corrigé avant tout envoi.
- Trois tests de plus par monde : versions proche et lointaine, coins de vie et charge d'affichage, sol des villages.
- Non vérifié : tout cela dans le vrai moteur Roblox. Les triangles sont comptés, la fluidité ne l'est pas.

## 2026-12-22 — Version 11 : les objets quittent les cubes
- `AMELIORATIONS.md`, 251 à 300 : faits et cochés.
- Quarante-neuf sortes d'objets redessinés (`mondes/moteur/Objets.luau`) : voitures, bateaux, mobilier, trésors, chapeaux, jeux de jardin. Même principe que les créatures : posés chez le joueur, pièces simples gardées en secours.
- Un objet du décor est ancré et n'est plus visité à chaque image ; seuls ceux qui se déplacent le sont.
- Défaut trouvé : l'outil d'aperçu aplatissait les objets agrandis. Corrigé.
- Un test de plus par monde : objets posés ou mobiles, roues, taille vue égale à la taille touchée.
- « nuits » dépassait son plafond de quatre pièces : étals allégés, plafond inchangé.
- Non vérifié : tout cela dans le vrai moteur Roblox, en particulier la mémoire sur téléphone et le chargement d'un objet d'un seul bloc.

## 2026-12-22 — Version 10 : des créatures vivantes, un premier lancement plus sûr
- `AMELIORATIONS.md`, 201 à 250 : faits et cochés.
- Animaux, dinosaures, poissons et habitants en peau lisse (`mondes/moteur/Chair.luau`), posés et animés chez chaque joueur (`Betes.client.luau`). Les pièces simples restent en secours.
- Le premier lancement tient même si Roblox refuse un morceau de sol, un personnage ou les modèles 3D ; joué dans les dix mondes (« premier lancement »).
- Bilan d'essai dans Studio seulement (bouton 📋) : sol, arbres, animaux, fluidité, mémoire, erreurs.
- `pipeline/test conformite` : chaque méthode, propriété, événement et énumération existe chez Roblox. Il a trouvé deux méthodes abandonnées, remplacées : `LoadCharacter`, `GetProductInfo`.
- Quatre tests de plus par monde : créatures bien formées, créatures animées, premier lancement, bilan.
- Non vérifié : tout cela dans le vrai moteur Roblox, en particulier l'affichage des couleurs par sommet, la mémoire et la vue d'ouverture dans Studio.

## 2026-12-22 — Version 9 : le réalisme, de près et de loin
- `AMELIORATIONS.md`, 151 à 200 : faits et cochés.
- Maisons et monuments refaits (`mondes/lib/details.luau`) : toits en vraies tuiles, lucarnes, gouttières, colombages, lierre, jardins, flèche d'église, moulin, pagode.
- Ville refaite (`mondes/lib/rue.luau`) : façades en pierre, balcons, boutiques, toits-terrasses, mobilier, voitures.
- Montagnes refaites (`Relief.luau`) : arêtes érodées, ravins, vires, éboulis, trois roches, neige selon la pente et l'ombre, blocs tombés. Les parois ne sont plus en escalier.
- Lumière du matin et du soir, brume qui s'éclaircit en altitude, pollen, fenêtres qui s'allument une à une.
- Défaut trouvé : les barres verticales (poteaux d'étals, de puits, de ponts, de clôtures) avaient une orientation vide et disparaissaient. Corrigé.
- Défaut trouvé : à la pêche, une ligne lancée avant de changer de corps rapportait encore un poisson. Corrigé.
- Les tests ne tirent plus leur hasard de l'heure (`GRAINE=…` pour en essayer un autre) : 48 passages, huit ou quatre hasards par monde, tous réussis.
- Deux tests de plus par monde : relief sans aiguilles ni marches, chaque pièce bien orientée.
- Non vérifié : tout cela dans le vrai moteur Roblox. La lumière du matin et du soir, le pollen et les embruns n'apparaissent pas non plus dans les aperçus.

## 2026-12-22 — Version 8 : prêt pour de vrais joueurs
- `AMELIORATIONS.md`, 101 à 150 : faits et cochés.
- Interface refaite pour les téléphones, dessinée et contrôlée hors de Roblox (`pipeline/lib/miseEnPage.luau`, `visite.luau`) : dix mondes, quatre tailles, deux langues.
- Rythme mesuré par un robot (`mondes/lib/rythme.luau`) : la mine se finissait en 8 minutes, la ville avait un trou de 21 minutes. Corrigé.
- Une panne dans un système n'arrête plus le monde ; elle est comptée et montrée au seul propriétaire.
- Nouveaux systèmes : retour après une absence, week-end, mission de la semaine, éclats du jour, équipes de quatre, relever un ami.
- `build/tableau.html` : état des dix mondes et guide illustré du premier essai.
- Nouveaux tests par monde : écrans (fr, en), tricheurs et pannes, retour, équipes, mort au pire moment, serveur ouvert longtemps ; et deux fichiers communs, `rythme` et `textes`.
- Non vérifié : tout cela dans le vrai moteur Roblox. Les largeurs de texte, la barre du haut et les boutons tactiles sont des approximations.

## 2026-12-22 — Version 7 : cent améliorations des dix mondes
- `AMELIORATIONS.md` : les cent points, faits et cochés.
- Vingt-cinq systèmes communs (`mondes/moteur/Systemes/`) : carnet, amis, événements, courses, compagnons, trésors, marchand, objectif commun, mesures anonymes…
- Chaque jeu approfondi : monture dinosaure et fusion, apprentis, aquarium et monstre marin, rôles et torches, huit métiers et peinture.
- Affiches (`mondes/affiches/`) et fiches de lancement (`mondes/lancement/`), maquettes dessinées hors de Roblox.
- Budget de performance et parcours du débutant contrôlés à chaque test. Il a révélé, et fait corriger, 447 Ko de messages par minute dans `nuits` (8 Ko maintenant).
- Le moteur simulé envoie désormais chaque message au seul joueur visé.
- Non vérifié : tout cela dans le vrai moteur Roblox (aspect, sons, fluidité, physique des barques et tyroliennes, gestes, invitations, photos).

## 2026-12-22 — Version 6 : nature réaliste
- `mondes/moteur/Nature.luau` et `Foret.client.luau` : arbres (épicéa, érable, bouleau, géant de jungle, palmier, cactus), rochers et sous-bois en modèles 3D, trois niveaux de détail, vent, portée adaptée à l'appareil, deux secours.
- Les cinq paysages retouchés un par un : teintes, roche, herbes, heure de la lumière. Les cinq jeux populaires ont aussi ces arbres.
- Aperçus refaits, jusqu'à 3840x2160 (`--taille`), avec ombres portées.
- 30 tests ajoutés (trois par monde) : 80 pour les mondes.
- Non vérifié : tout cela dans le vrai moteur Roblox (aspect, mémoire, fluidité). Le relief garde les textures standard de Roblox.

## 2026-12-21 — Version 5 : dix mondes ouverts
- `mondes/` : moteur de relief, six modes de jeu, interface fr/en, dix définitions, aperçus.
- `recherche/rapport-revenus-et-decors.md` : jeux qui rapportent, monétisation, techniques de décor (extraits de recherche, estimations de tiers).
- 50 tests propres aux mondes (relief, sentiers, une partie jouée par monde), lancés par `./pipeline/run.sh` ; huit sabotages essayés, sept détectés, le huitième sans effet pour le joueur.
- Rythme rééquilibré après calcul : les dinosaures se finissaient en 10 minutes.
- Non vérifié : tout dans le vrai moteur Roblox (image, sons, vitesse de création du relief, téléphone).

## 2026-12-21 — Version 4 : un jeu en une journée
- Format « +1 / évolution » : `gabarits/evolution*.lua`, `formes.luau`, `lib/equilibrage.luau`. Premier jeu : `evolution-volcan` (8 zones, 2185 pièces, 253 objets atteignables, 0 erreur, 0 avertissement).
- `fabrique/qualite.luau` (grille de sortie), `JOUR-J.md`, commande `/jour-j`.
- `opencloud.py` : `relier`, `boutique --jeu`, refus de publier par-dessus un autre jeu.
- Interface en deux langues (`src/ReplicatedStorage/Partage/Textes.luau`).
- Chronomètre des parcours : une chute avant la première borne ne le remettait pas à zéro (signalé en commentaire sur la PR 6). Corrigé, test ajouté, six jeux régénérés.
- Aperçus : couleurs corrigées (elles étaient délavées), les sept planches refaites.
- Tests : 123 en Luau, 4 en Python.
- Non vérifié : le format évolution dans le vrai moteur Roblox et en jouant ; `relier` et `boutique --jeu` avec la vraie API (pas de clé ici).

## 2026-11-14 — Version 3 : reprise après le premier essai en jeu
- Parcours : vides de 4,6 à 6,9 studs, modules sans marche, deux modules de sauts purs par étape, 12 étapes au maximum.
- Script de jeu : retour à la borne après une chute (sans mourir) ou une mort, dalles de verre qui préviennent 3 secondes, chronomètre et record, cinq reliques secrètes, traînée des vainqueurs, modèles soudés.
- Modèles : `K.pyramide`, `K.joyau`, `K.coupe`, `K.relique` dans `gabarits/kit.lua` ; plateformes à cadre et gradins.
- Lumière plafonnée ; générateur de hasard maison (même jeu dans Studio et dans le pipeline).
- Tests : 90 au total (45 pour la Fabrique) ; 21 tests dans le vrai moteur, réussis sur `evasion-prison` et `tour-volcan`.
- Aperçu : formes en coin dessinées, mode `details` (gros plans).
- Non vérifié : tout ce qui demande un joueur (sauts, sons, rendu des lumières, retour à la borne après une mort).

## 2026-11-14 — Tests dans le vrai moteur Roblox pour les jeux générés
- `pipeline/reel/tests-parcours.luau` : 17 tests exécutés par Open Cloud « Luau Execution » (fichier relu à l'identique, vrai sol sous chaque borne, PivotTo, GetPartsInPart, vitesse d'un tapis ancré, script de jeu exécuté sans erreur, animations).
- `python3 pipeline/opencloud.py tester --map <nom>` choisit ce script pour tout jeu présent dans `jeux/catalogue.json`.
- Résultats : `evasion-prison` 17/17 et `tour-volcan` 17/17 (rapports dans `reports/*-moteur-reel.md`).
- Non couvert : sauts, contacts réels, tapis qui entraîne le joueur (la physique ne tourne pas dans cet environnement).

## 2026-11-14 — Agent GitHub « Fabrique — nouveau jeu »
- `.github/workflows/fabrique.yml` : chaque lundi et à la demande ; photo des classements, création, validation, aperçu, pull request brouillon.
- Jamais exécuté sur GitHub à ce jour : un workflow planifié ou manuel ne démarre qu'une fois présent sur la branche par défaut. Ses étapes ont été essayées en local (`./fabrique/nouveau-jeu.sh`).

## 2026-11-14 — Tests automatiques de la Fabrique
- `pipeline/tests/fabrique.test.luau` : 36 tests (81 au total avec ceux d'avant, tous réussis).
- Les 12 combinaisons format × thème sont construites et validées ; parcours joueur complet dans le moteur simulé ; trois sabotages volontaires.
- Le moteur simulé gère désormais `CharacterAdded`, la réapparition et les points de vie.
- Un test échoue si un fichier `maps/<jeu>.lua` n'est plus ce que produisent les gabarits : régénérer après tout changement de gabarit.

## 2026-11-14 — Six jeux créés
- `evasion-prison`, `tour-volcan`, `evasion-neon`, `evasion-jungle`, `tour-glace`, `evasion-bonbon` : 10 étapes, 40 gemmes chacun, 0 erreur et 0 avertissement au validateur.
- Fiches dans `jeux/`, aperçus dans `jeux/apercus/`, rapports dans `reports/`.

## 2026-11-14 — Aperçu en images
- `fabrique/apercu/` : export de la place en JSON, rendu three.js dans Chromium, une planche de quatre vues par jeu.
- Rendu approximatif : ne remplace pas un coup d'œil dans Roblox Studio.

## 2026-11-13 — La Fabrique (générateur de jeux)
- `fabrique/creer.luau` : lit `recherche/rapport-niche.json`, classe les formats, choisit format et thème, écrit `maps/<nom>.lua`, `jeux/<nom>.md`, `jeux/catalogue.json`.
- Gabarits : `kit.lua` (outils, ambiance, décors par thème), `parcours.lua` (tracés tour/évasion, 10 obstacles, bornes, arrivée), `scenes.lua` (décor de chaque format), `jeu.server.lua` (règles du jeu).
- 6 thèmes dans `themes.luau`, 7 formats dans `formats.luau` dont 2 constructibles.
- `./fabrique/nouveau-jeu.sh` enchaîne création, pipeline et aperçu.

## Avant le 2026-11-13 — Version 1 (voir l'historique git)
- Map « Les Îles Célestes d'Aurora », script « L'Île d'Auraciel », noyau commun (`src/`), pipeline de construction et de validation, Open Cloud (boutique, publication, tests dans le vrai moteur), recherche de niche.
