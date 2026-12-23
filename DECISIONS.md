# Journal des décisions

## 2026-12-23 — Cinq badges par monde, créés à la main
Roblox en offre cinq par jour et par jeu, puis les fait payer ; son interface automatique demande d'ailleurs une clé autorisée à dépenser des Robux. L'outil ne fait donc que relier les badges déjà créés. Choix de Claude.

## 2026-12-23 — Un mode « refuge » : nourrir, apprivoiser, faire grandir
« Throw Food For Animals » est la nouveauté la plus jouée de nos relevés (280 000 joueurs le 13/11/2026), et aucun de nos modes n'y répondait, alors que les animaux sont notre point fort. Choix de Claude, à valider. Rien ne s'y bat et rien ne s'y vole : c'est le pendant paisible des jeux d'œufs. L'idée générale seulement est reprise.

## 2026-12-23 — De nouveaux mondes, malgré la pause demandée la nuit dernière
**Ce qu'on pensait** : ne plus fabriquer de monde tant qu'aucun n'avait été vu dans le vrai Roblox.
**Pourquoi on a tourné** : l'agent relié à Studio en a essayé plusieurs dans la journée ; ils se chargent, se jouent et tiennent 53 à 60 images par seconde.
**Ce qui a changé** : deux mondes de plus, seulement parce que leur mode est nouveau. Pas de monde de plus pour un mode déjà servi. Choix de Claude, à valider.

## 2026-12-23 — Les essais se font dans le vrai Roblox, par l'agent relié à Studio
Demande du propriétaire : plutôt que de montrer chaque changement dans la visite du navigateur, le faire essayer par l'autre agent. La visite reste dans le dépôt et ses robots tournent sur GitHub, mais la page n'est plus refaite à chaque version. Raison : elle n'avait montré ni les jambes cachées du cavalier, ni les animaux d'aspect tricoté.

## 2026-12-23 — Sculpter les belles créatures dans Blender
Demande du propriétaire. Blender sert à fabriquer la forme, qui est ensuite écrite dans le code du jeu : aucun modèle à envoyer chez Roblox, rien à faire valider, et la visite montre exactement la même. Le cheval est le premier.

## 2026-12-23 — Tout essayer, même ce qui n'a pas de sens
Demande du propriétaire : prévoir tout ce qu'un joueur peut faire et l'essayer en vrai. Des robots jouent dans le désordre à chaque contrôle, et `mondes/ESSAIS-JOUEUR.md` dit, geste par geste, ce qui a été essayé et où. Une case « vrai Roblox » ne se coche qu'après un essai dans Studio.

## 2026-12-23 — Mesurer la hauteur du sol au lancement
**Ce qu'on pensait** : un cube de terrain à moitié plein donne un sol à mi-hauteur.
**Pourquoi on a tourné** : sur les captures de Studio, les dalles des enclos sont sous l'herbe. Aucune page trouvée ne donne la formule de Roblox.
**Ce qui a changé** : le serveur la mesure sur quelques carrés de sol, loin du monde, puis les efface. Si la mesure échoue, le relief reste comme avant.

## 2026-12-23 — Le premier nid pardonne
Quatre secondes d'avance au lieu de 1,3, et une gardienne plus lente que le joueur jusqu'à son premier œuf rapporté. La première minute doit réussir ; les autres nids n'ont pas changé. Choix de Claude, à valider par le propriétaire.

## 2026-12-23 — Un mode « jardin » dans la fabrique de mondes
Semer, arroser, récolter, revenir le lendemain. Choix de Claude, d'après nos relevés du 31/10 au 13/11/2026 : « Grow a Garden » (45 000 joueurs) et « Durian Garden » (33 000) sont parmi les plus joués, et six jeux de ce genre étaient « en pleine ascension ». Ajouté comme mode de la fabrique, pas comme une map seule : quatre paysages peuvent déjà en recevoir un. Les noms, plantes, textes et règles sont à nous.

## 2026-12-23 — Pas de monnaie vendue dans les jardins
La monnaie du jeu achète des graines, et une plante peut muter au hasard : vendre cette monnaie reviendrait à vendre un tirage au sort. Même règle qu'à la pêche et à la mine. Choix de Claude, à valider par le propriétaire.

## 2026-12-23 — Un contrôle de types avec l'API officielle, faute d'essai réel
**Ce qu'on faisait** : vérifier qu'un nom (propriété, méthode) existe quelque part chez Roblox.
**Pourquoi on a tourné** : cela ne disait pas s'il existe sur l'objet utilisé, ni si la valeur a le bon type.
**Ce qui a changé** : `pipeline/types/` donne tous les scripts au vérificateur du langage de Roblox, avec la description complète du moteur. Deux dépendances d'outillage, gratuites et à version fixée : `luau-analyze` (MIT) et `@rbxts/types` (MIT). Il ne remplace pas l'essai dans Studio : ni la physique, ni l'image, ni les droits du compte ne se vérifient ainsi.

## 2026-12-22 — Pas de monnaie vendue à la pêche ni à la mine
**Ce qu'on pensait** : vendre des packs de monnaie partout, sauf en survie.
**Pourquoi on a tourné** : dans ces deux modes, la monnaie améliore la canne ou le marteau, donc les chances. Roblox range une « canne magique » payée de cette façon parmi les [objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items) ([annonce](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622), lues en extraits) : à déclarer au questionnaire, et à cacher à une partie des joueurs selon leur pays et leur âge.
**Ce qui a changé** : les trois packs sont retirés de `peche`, `mine`, `cerisiers-peche` et `karst-mine`. Les passes, l'élan et la fête restent. Choix de Claude, à valider par le propriétaire.

## 2026-12-22 — Une fabrique de mondes plutôt qu'une liste de mondes
Demande du propriétaire : « construire des maps en continu qui font de l'argent et qui son belle ».
**Ce qu'on faisait** : dix mondes ouverts, écrits à la main un par un.
**Pourquoi on a tourné** : chaque monde de plus demandait une session entière ; ce n'est pas « en continu ».
**Ce qui a changé** : un outil compose un monde, en garde la plus belle version, le teste, le dessine et écrit sa page (`mondes/nouveau-monde.sh`). Un travail GitHub le fait chaque jeudi et ouvre une pull request. Publier reste une décision du propriétaire.

## 2026-12-22 — Le prochain monde suit ce que les joueurs réclament
Chaque mode reçoit une part de la série selon le nombre de jeux du même genre « En pleine ascension » : 8 % au moins, 40 % au plus, pour ne pas faire que des jeux d'œufs. Choix de Claude, à valider par le propriétaire.

## 2026-12-22 — Trois mondes en attente au plus
Le travail du jeudi s'arrête quand trois pull requests de mondes attendent un avis : mieux vaut en essayer un que d'en empiler dix. Choix de Claude, à valider par le propriétaire.

## 2026-12-22 — Une boutique dans chaque monde, sans hasard payant
**Ce qu'on pensait** : laisser la boutique des mondes pour plus tard.
**Pourquoi on a tourné** : le but est de gagner de l'argent ; sans boutique, il ne resterait que ce que Roblox verse selon le temps de jeu ([Creator Rewards](https://create.roblox.com/docs/creator-rewards)) et la publicité.
**Ce qui a changé** : passes, monnaie et bonus, écrits en toutes lettres, en français et en anglais. Rien n'est tiré au sort ; dans les jeux de survie, on ne vend que du style. Les prix sont des propositions de Claude, à valider avant de créer les articles.

## 2026-12-22 — Un monde sans belle image est refusé
La beauté est contrôlée deux fois : sur le relief (la fabrique cherche quatre vues et refuse un monde qui n'en offre aucune de vraiment belle), puis sur les images dessinées (ni sombres, ni ternes, ni bouchées). Ces notes écartent le raté ; le choix final reste un regard humain.

## 2026-12-22 — Avatars R15 seulement
Accepter les anciens avatars R6 rend un jeu inéligible au taux de reversement plus élevé des joueurs américains majeurs (0,0054 $ par Robux au lieu de 0,0038 $), d'après des extraits de la [documentation Roblox](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate). Réglage indiqué sur chaque page de monde.

## 2026-12-22 — Onzième liste : jouer dans la visite
On pouvait se promener dans les mondes, mais pas savoir si les jeux sont amusants. Choix de Claude : une version courte et jouable dans le navigateur, avec les prix, les gains et les vitesses du vrai jeu, plutôt que d'ajouter encore des décors. Les sons sont calculés par le navigateur : aucun fichier à télécharger, aucun droit à vérifier. Un avis donné ici porte sur l'idée du jeu, pas sur son comportement dans Roblox.

## 2026-12-22 — Dixième liste : des matières calculées, pas des photos
En marchant dans la visite, le sol et les murs devenaient flous dès qu'on s'en approchait. Choix de Claude : calculer les matières plutôt que prendre des photos sur internet. Rien à acheter, aucun droit d'auteur à vérifier, et un seul fichier de 1,8 Mo pour les dix mondes. Dans Roblox, ces matières ne servent pas : le jeu utilise celles du moteur, qui n'ont pas été vues d'ici. Les monuments, eux, sont refaits dans le jeu lui-même.

## 2026-12-22 — Neuvième liste : une visite dans le navigateur
Le propriétaire n'a pas d'ordinateur sous la main, donc personne n'avait encore pu juger ces mondes. Choix de Claude : une page à ouvrir sur un téléphone, faite avec les mêmes calculs que le jeu, plutôt que cinquante ajouts de plus sans avis. Elle ne remplace pas l'essai dans Roblox Studio : ni la lumière, ni les règles du jeu, ni les sons n'y sont.

## 2026-12-22 — Une dépendance de plus : meshoptimizer
Sert seulement à préparer et à lire les fichiers de la visite (licence MIT, gratuit, version fixée). Sans lui, les dix mondes ne tiendraient pas dans une page raisonnable à télécharger. Rien n'en dépend dans les jeux.

## 2026-12-22 — Huitième liste : les habitants et les animaux
Après les décors et les objets, les personnages étaient ce qui faisait le plus « jouet » de près. Choix de Claude : visages, tenues et gestes, sans nouvelle règle de jeu. Les détails fins ne s'affichent que de près (55 % de la distance des objets), car un personnage demande jusqu'à 16 000 triangles.

## 2026-12-22 — Septième liste : alléger avant d'ajouter
Les objets redessinés à la sixième liste demandaient jusqu'à 439 000 triangles dans une seule vue de la ville. Choix de Claude : deux versions selon la distance et un plafond testé, puis seulement ensuite remplir les places de village, trop vides sur les images. Aucune nouvelle règle de jeu.

## 2026-12-22 — Sixième liste : les objets, sans nouvelle règle de jeu
Des animaux en peau lisse marchaient à côté de voitures et de rochers en blocs. Choix de Claude : finir ce qui se voit de près, et ne rien ajouter aux règles tant que le jeu n'a pas été essayé.

## 2026-12-22 — Cinquième liste : les créatures, puis le premier lancement
Sur les images, les paysages étaient passés devant les animaux et les habitants, encore en cubes. Et comme rien n'a tourné dans le vrai Roblox, l'autre moitié de la liste vise ce qui peut casser ce jour-là. Choix de Claude.

## 2026-12-22 — Peau calculée chez le joueur, pièces simples gardées
Le serveur ne connaît que les pièces simples : ses règles et ses tests n'ont pas changé. La peau est une décoration locale. Si Roblox la refuse, rien ne disparaît.

## 2026-12-22 — Quatrième liste : revenir au réalisme demandé
Le propriétaire voulait des paysages « hyper réalistes » ; c'était le point le plus loin du compte. Choix de Claude : cinquante points sur ce qui se voit (maisons, ville, montagnes, eau, lumière), sans nouvelle règle de jeu.

## 2026-12-22 — Remplir le terrain selon la distance à la surface
**Ce qu'on faisait** : remplir chaque colonne selon sa seule hauteur.
**Pourquoi on a tourné** : dans les pentes raides, presque toutes les colonnes sautaient d'un coup (181 sur 181 mesurées dans le fjord), d'où des parois rayées. Il en reste environ une sur trois.

## 2026-12-22 — Garder les plafonds, alléger les décors
La ville refaite dépassait le budget (24 247 pièces pour 21 500). Les plafonds n'ont pas bougé : façades arrière simplifiées, village abandonné de la forêt vidé de ses meubles.

## 2026-12-22 — Troisième liste : des contrôles avant des idées
La boucle du propriétaire redemandait cinquante améliorations. Choix de Claude : partir de défauts mesurés (écran de téléphone, rythme, pannes) plutôt que d'ajouter des gadgets à des jeux jamais essayés.

## 2026-12-22 — Mine et dinosaures : on ne saute plus d'étapes
**Ce qu'on faisait** : un débutant pouvait miner le minerai le plus riche dès la première minute.
**Pourquoi on a tourné** : le robot finissait la mine en 8 minutes. Chaque minerai demande maintenant une pioche assez forte ; les dinosaures rapportent moins ; les renaissances coûtent trois fois plus à chaque fois, au lieu de cinq.

## 2026-12-22 — Un jour manqué ne casse plus la série de cadeaux
Concerne aussi les autres jeux du dépôt (`RecompenseQuotidienne.JOURS_PARDONNES = 1`). Deux jours manqués la remettent à zéro.

## 2026-12-22 — Deux fois cinquante améliorations des mondes
Demande du propriétaire : « liste 50 grosses amelioration et fait les et quand tu as finis tu en refais 50 autre ». Liste et état : `AMELIORATIONS.md`. Choix des améliorations fait par Claude ; aucune ne vend quoi que ce soit.

## 2026-12-22 — N'envoyer à l'écran que ce qui change
**Ce qu'on faisait** : renvoyer tout l'état du joueur dès qu'une valeur bougeait.
**Pourquoi on a tourné** : le nouveau contrôle de budget a mesuré 447 Ko par minute et par joueur dans `nuits`. Avec les seuls champs changés : 8 Ko.

## 2026-12-22 — Des plafonds de performance à nous
Les limites du budget (pièces, lampes, ombres, messages) sont posées juste au-dessus de ce que les mondes demandent aujourd'hui. Ce ne sont pas des limites de Roblox : à recaler avec la mesure « FramesPerSecond » des vrais joueurs.

## 2026-12-22 — Arbres et rochers en modèles 3D, fabriqués par le jeu lui-même
Demande du propriétaire : « améliore les un par un […] comme si c'était une photo en 4k ».
**Ce qu'on pensait** : le réalisme demandait des modèles pris dans le Creator Store, donc Roblox Studio.
**Pourquoi on a tourné** : Roblox permet à un jeu de créer ses maillages et ses textures (`EditableMesh`, `EditableImage`). Tout se calcule, se teste et se voit sans Studio.
**Limites** : une fois publié, le jeu doit avoir « Allow Mesh / Image APIs », réservé aux comptes vérifiés de 13 ans et plus ; sinon il garde les arbres simples. Sources, lues en extraits seulement : [AssetService](https://create.roblox.com/docs/reference/engine/classes/AssetService), [EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh), [annonce](https://devforum.roblox.com/t/client-beta-in-experience-mesh-image-apis-now-available-in-published-experiences/3267293), [contenu figé](https://devforum.roblox.com/t/full-release-introducing-createdatamodelcontent-convert-editable-mesh-and-image-data-into-static-content/4541898). Jamais essayé dans le vrai moteur.

## 2026-12-21 — Dix mondes ouverts : cinq pour plaire, cinq pour la beauté
Demande du propriétaire : « 5 map qui devrait être hyper populaire et 5 map hyper réaliste et belles ». Les cinq premiers reprennent l'idée de jeux qui rapportent (`recherche/rapport-revenus-et-decors.md`), avec des noms, des règles et des décors à nous. Choix des thèmes fait par Claude.

## 2026-12-21 — Relief calculé au lancement plutôt qu'enregistré dans le fichier
**Ce qu'on pensait** : une map se construit entièrement avant et s'enregistre dans le `.rbxl`.
**Pourquoi on a tourné** : l'outil de construction ne sait pas écrire le Terrain de Roblox.
**Ce qui a changé** : le serveur dessine le relief au démarrage, avec le même code que nos tests. Conséquence : dans Studio, le sol n'apparaît qu'après « Play ».

## 2026-12-21 — Pas de hasard payant, pas de jeu de tir, pas d'anime
Le tirage au sort ne coûte que la monnaie du jeu. Le tir demande des combats impossibles à vérifier sans joueurs, et les personnages d'anime appartiennent à d'autres.

## 2026-12-21 — Sortir un jeu en une journée : la machine construit, l'humain juge
Demande du propriétaire : « qu'on puisse sortir un jeu qualitatif en un jour ». Créer un jeu prend déjà quelques secondes ; ce qui manquait, c'était un format plus porteur, une définition de « qualitatif » et un chemin jusqu'à la page Roblox. D'où `JOUR-J.md`, une grille par jeu et une règle d'arrêt : si les premiers joueurs s'ennuient, on ne sort pas.

## 2026-12-21 — Nouveau format : « +1 / évolution » plutôt que œufs/collection
Les parcours pèsent 4 % des joueurs relevés, « Simulation » 41 % (`recherche/rapport-niche.md`). L'évolution se joue sans physique ni affrontement : toute la partie se teste hors de Roblox. Les œufs, un peu mieux placés dans les tendances, demandent inventaire et modèles d'animaux ; ils pourront reprendre les mêmes îles. Choix proposé et fait par Claude, à confirmer par le propriétaire après essai.

## 2026-12-21 — De 6 à 8 zones, prix multipliés par 7
48 réglages comparés avec le simulateur : les premiers finissaient le jeu en 6 minutes. À 8 zones, le trophée arrive entre 29 et 49 minutes ; à 10, l'attente entre deux récompenses dépasse 10 minutes.

## 2026-12-21 — Une expérience Roblox par jeu, publication refusée sinon
Publier un jeu de la Fabrique remplaçait Les Îles Célestes. `opencloud.py relier` associe chaque jeu à sa page ; sans elle, `publier` refuse. La boutique suit : identifiants propres à chaque jeu, masqués tant qu'ils n'existent pas.

## 2026-12-21 — Interface en français ou en anglais selon le joueur
**Ce qu'on pensait** : interface en français, traduction plus tard (2026-11-13).
**Pourquoi on a tourné** : les titres sont en anglais ; un joueur attiré par un titre anglais tombait sur des boutons en français.
**Ce qui a changé** : la langue suit celle du compte Roblox, anglais par défaut. Le mot « Cristaux » du classement et les noms enregistrés sur Roblox (pass, produits) restent en français.

## 2026-11-14 — Rejouabilité : record, reliques secrètes, traînée des vainqueurs
Retour du propriétaire : « en 20 minutes c'est fait, il faudrait que les gens reviennent, des easter eggs ». Chaque jeu reçoit un chronomètre avec record sauvegardé, cinq reliques cachées sous des paliers (comptées une fois par joueur, pour toujours) et une traînée derrière le joueur selon ses victoires. Idée écartée pour l'instant : une boutique de cosmétiques payés en gemmes (demande une interface côté client).

## 2026-11-14 — Une chute ramène à la dernière borne, sans mourir
Retour du propriétaire : après une chute il se retrouvait au début, pas au checkpoint. Quatre fois par seconde, tout joueur tombé sous sa dernière borne y est ramené ; cela couvre aussi une apparition hors de la map. Après une mort, le personnage est remis sur sa borne pendant trois secondes, car Roblox le repose au point de départ un peu après sa création (comportement non vérifié dans le vrai moteur : il faut un joueur).

## 2026-11-14 — De vrais sauts, moins de dalles
Retour du propriétaire : « des cases de partout, on pourrait presque tout faire en marchant ». Les vides passent de 3,4–6,5 à 4,6–6,9 studs, les dalles rétrécissent, et les deux modules qui se traversaient en marchant (poutre avec paliers, zigzag jointif) demandent maintenant de sauter.

## 2026-11-14 — La netteté passe avant l'effet lumineux
Retour du propriétaire : « trop de lumière, ça fait un flou, on ne voit rien ». Brume, éblouissement et halo sont plafonnés pour tous les thèmes, les lumières ponctuelles sont deux fois moins fortes, les rayons de soleil sont retirés, et le dessous néon des plateformes du volcan devient de la lave craquelée. Rendu non vérifié par moi : à confirmer en jeu.

## 2026-11-14 — Modèles à facettes, soudés à une pièce invisible
Retour du propriétaire : gemmes et coupe n'étaient « que des cubes jaunes ». Les gemmes sont maintenant taillées (huit pièces en coin), la coupe a un pied, une vasque et des anses. Chaque modèle est soudé par le script de jeu à une pièce invisible, seule à être animée : vérifié dans le vrai moteur (les facettes suivent, dérive nulle).

## 2026-11-14 — Sons : discrets en attendant mieux
Retour du propriétaire : « le bruit est horrible ». Faute de pouvoir écouter, le son d'origine est gardé mais beaucoup plus bas et plus aigu (donc plus bref). Un vrai choix de son reste à faire par le propriétaire (voir BESOINS.md).

## 2026-11-14 — Le hasard du jeu ne dépend plus du Random de Roblox
**Ce qu'on pensait** : hors de Roblox, seuls des détails de décor différaient (position d'une fleur).
**Pourquoi on a tourné** : mesuré dans le vrai moteur, le même script donnait 133 plateformes et 2668 pièces dans Roblox contre 141 et 2724 dans le pipeline. Le propriétaire jouait donc un parcours qui n'était pas celui validé.
**Ce qui a changé** : le script embarque son propre générateur. Vérifié dans le vrai moteur : 2997 pièces des deux côtés pour l'évasion, 2283 pour la tour.

## 2026-11-14 — 12 étapes au maximum (au lieu de 14)
Les modèles plus détaillés coûtent des pièces. Mesuré : le format « evasion » atteint 3582 pièces à 12 étapes et 4171 à 14, au-dessus du seuil de 4000 du validateur.

## 2026-11-14 — Tests dans le vrai moteur sur le brouillon de la place existante
Une seule expérience Roblox est configurée. Pour tester deux jeux générés dans le vrai moteur, ils ont été envoyés en version « Saved » (brouillon, invisible des joueurs) sur la place des Îles Célestes (versions 9 et 10), puis Les Îles Célestes ont été remises en brouillon (version 11, re-testée : 33 réussis, 2 non vérifiables, comme avant). Une place de test dédiée éviterait ce va-et-vient (voir BESOINS.md).

## 2026-11-14 — 14 étapes au maximum par jeu
Mesuré : le format « evasion » atteint 3598 pièces à 14 étapes et 4070 à 16, au-dessus du seuil d'avertissement du validateur (4000). `fabrique/creer` borne donc le nombre d'étapes à 14.

## 2026-11-14 — StyLua compilé avec la syntaxe Luau, en CI comme en local
**Ce qu'on pensait** : la CI vérifiait le formatage de tout `pipeline/` et `src/`.
**Pourquoi on a tourné** : StyLua installé sans `--features luau` plante sur les chaînes entre accents graves et ignore le fichier en silence ; huit fichiers n'étaient jamais vérifiés.
**Ce qui a changé** : installation avec `--features luau`, garde-fou dans `pipeline/run.sh`, les huit fichiers reformatés.

## 2026-11-14 — Un thème ne revient que lorsque tous ont servi
Le premier réglage reprenait « prison » pour deux jeux de suite, parce que c'est le seul thème dont le nom figure dans les tendances. La variété passe avant : les six premiers jeux ont six thèmes différents.

## 2026-11-14 — Les barres tournantes détectent elles-mêmes les joueurs
Par précaution, les barres mortelles interrogent `GetPartsInPart` dix fois par seconde au lieu de compter seulement sur `Touched`, car une pièce ancrée déplacée par script peut ne pas déclencher `Touched` sur un personnage immobile (non vérifié en jeu : la physique ne tourne pas dans l'environnement de test).

## 2026-11-13 — Le chemin obligatoire n'utilise que des plateformes fixes
Les pièges (barres, braises, tapis, dalles fragiles) ne font qu'ajouter du danger. Le validateur, qui ne voit que la géométrie fixe, prouve ainsi que chaque étape est franchissable. Idée écartée pour cette raison : les pads de saut obligatoires, dont le comportement réel n'a jamais été vérifié en jeu.

## 2026-11-13 — Deux formats d'abord : tour à grimper et évasion
Ce sont les deux formats présents dans les tendances (« escape » 14, « prison » 9, « run » 9, « tower » 15, « obby » 6 jeux en ascension, 21 relevés du 31/10 au 13/11) que le pipeline sait prouver jouables. Limite connue, d'après les mêmes relevés : le genre « Obby & Platformer » a la plus faible médiane de votes positifs (80 %) et peu de jeux parmi les plus revisités (8), loin derrière « Simulation » (41 % des joueurs relevés). Les autres formats restent listés comme non constructibles.

## 2026-11-13 — Jeux construits en pièces, sans Terrain voxel
Le Terrain ne peut pas être rempli hors de Roblox et complique la validation. Les jeux de la Fabrique n'utilisent que des pièces et des matériaux intégrés ; le Terrain reste propre aux Îles Célestes.

## 2026-11-13 — Titres en anglais, interface en français
Les mots qui montent dans les classements sont anglais : les titres et descriptions proposés le sont aussi. L'interface du noyau commun reste en français pour l'instant (traduction hors périmètre V2).

## 2026-11-13 — Les photos de classements de la PR 5 sont fusionnées dans cette branche
Les tendances reposent ainsi sur 21 relevés (du 31/10 au 13/11) au lieu de 3.

## 2026-11-13 — Le projet devient une fabrique de jeux
**Ce qu'on pensait** : améliorer les maps existantes (badges, Île d'Auraciel dans le pipeline, quêtes).
**Pourquoi on a tourné** : le propriétaire veut un outil qui crée des jeux variés à partir des tendances, pour viser le plus de joueurs possible, et confie la direction du projet à Claude.
**Ce qui a changé** : nouveau dossier `fabrique/`, nouveau périmètre dans PROJECT.md ; les pistes précédentes passent hors périmètre.

## 2026-11-13 — Projet démarré
Périmètre et direction initiaux enregistrés dans PROJECT.md.
