# Étude de marché Roblox — 27/12/2026

Demande de Théo : un audit de ce que les joueurs aiment, fondé sur les chiffres, sans avis personnel, avec des sources critiquées.

## 1. Méthode et limites

- **Source principale** : les classements officiels de roblox.com (page Charts), lus par l'API que le site utilise lui-même (`apis.roblox.com/explore-api/v1/get-sorts`), plus la fiche de chaque jeu (`games.roblox.com/v1/games` : date de création, visites, joueurs ; `/v1/games/votes` : votes).
- **Photo du 27/12/2026 à 19 h 01 UTC** : 26 classements × 5 appareils (ordinateur, téléphone haut et bas de gamme, tablette, console), **1 631 jeux uniques**, 16,18 millions de joueurs connectés (somme des jeux classés).
- Tout est rejouable : `recherche/collecte.py` (nouvelle photo) puis `recherche/analyse.py`, `analyse2.py`, `analyse3.py`. La photo est dans `recherche/donnees/`.
- **« Like »** = votes positifs ÷ votes totaux. C'est le seul avis de joueurs que Roblox publie (il n'y a pas d'avis écrits).
- **CCU** = joueurs connectés au moment de la photo.

Limites à garder en tête :

1. **Une seule photo**, un dimanche soir de vacances de Noël : les volumes sont gonflés et les jeux à thème de Noël favorisés. Les parts relatives sont plus fiables que les volumes. Recoupement : le relevé du 31/10/2026 du dépôt (`recherche/rapport-niche.md`) plaçait déjà Simulation en tête (39 %) et « steal » et « egg » parmi les mots qui montaient.
2. **Biais du survivant** : les classements ne montrent que les jeux qui ont percé. On ne voit pas les milliers de jeux du même format qui ont échoué. Un format « qui marche » dans les classements n'est donc pas une probabilité de succès.
3. Les genres (`genre_l1`, `genre_l2`) sont ceux que Roblox attribue. 16 % des jeux n'ont pas de sous-genre (« ? »).
4. Rétention, temps de jeu et revenus par jeu ne sont pas publics. On ne les approche que par les classements « Top Revisited » et « Top Earning » (rang seulement, pas de montant).

## 2. Ce que les joueurs jouent : parts par genre

| Genre | Jeux classés | CCU | Part | Part du n° 1 dans le genre | Like médian | Jeux de moins de 180 j | dont ≥ 5 000 CCU |
|---|---|---|---|---|---|---|---|
| Simulation | 453 | 4 356 533 | 27 % | 11 % | 90 % | 266 | 125 |
| RPG | 80 | 2 715 664 | 17 % | 45 % | 93 % | 20 | 7 |
| Survival | 146 | 2 494 979 | 15 % | 28 % | 86 % | 76 | 42 |
| Roleplay & Avatar Sim | 110 | 1 982 866 | 12 % | 29 % | 87 % | 26 | 12 |
| Action | 146 | 1 143 053 | 7 % | 10 % | 85 % | 61 | 26 |
| Shooter | 73 | 674 164 | 4 % | 33 % | 88 % | 37 | 14 |
| Sports & Racing | 80 | 568 168 | 4 % | 26 % | 85 % | 45 | 11 |
| Party & Casual | 94 | 490 367 | 3 % | 9 % | 80 % | 57 | 22 |
| Obby & Platformer | 117 | 434 593 | 3 % | 7 % | 79 % | 50 | 9 |
| Adventure | 67 | 423 039 | 3 % | 17 % | 86 % | 26 | 12 |
| Strategy | 69 | 401 333 | 2 % | 16 % | 92 % | 30 | 8 |

Lecture :

- **Simulation** est le premier genre, le moins concentré (le n° 1 n'y pèse que 11 %) et celui où le plus de jeux récents percent (125 jeux de moins de 180 jours à 5 000 joueurs ou plus).
- **RPG** pèse lourd mais deux jeux font presque tout (Anime Pixel Legends 1,23 M, Blox Fruits 1,15 M) : marché fermé.
- **Obby** (le format de la Fabrique actuelle du dépôt) : 3 % des joueurs, like médian 79 %, 9 jeux récents seulement au-dessus de 5 000. C'est le genre le moins bien noté des grands.

### Sous-genres

| Sous-genre | Jeux | CCU | Part | Like médian | < 180 j | dont ≥ 5 000 | Dans Top Earning | Dans Top Revisited |
|---|---|---|---|---|---|---|---|---|
| Simulation / Tycoon | 110 | 1 655 880 | 10 % | **95 %** | 67 | 30 | 17 | 9 |
| RPG / Action RPG | 60 | 1 395 988 | 9 % | 94 % | 11 | 2 | 11 | 16 |
| Roleplay / Life | 44 | 1 105 854 | 7 % | 87 % | 11 | 5 | 12 | 7 |
| Survival / 1 vs All | 30 | 1 093 834 | 7 % | 85 % | 11 | 6 | 5 | 15 |
| Simulation / Incremental Simulator | 119 | 1 017 666 | 6 % | 93 % | 67 | **33** | 15 | 16 |
| Action / Battlegrounds & Fighting | 93 | 897 974 | 6 % | 85 % | 35 | 17 | 23 | 39 |
| Survival (sans sous-genre) | 75 | 879 814 | 5 % | 86 % | 38 | 25 | 12 | 11 |
| Sports | 69 | 552 179 | 3 % | 85 % | 38 | 11 | 9 | 19 |
| Survival / Escape | 41 | 521 331 | 3 % | 87 % | 27 | 11 | 5 | 4 |
| Simulation / Vehicle Sim | 100 | 495 998 | 3 % | 89 % | 44 | 18 | 17 | 13 |
| Simulation / Physics Sim | 38 | 389 948 | 2 % | 78 % | 34 | 15 | 2 | 3 |
| Strategy / Tower Defense | 35 | 256 381 | 2 % | 95 % | 8 | 3 | 10 | 18 |

## 3. Le marché est-il ouvert aux nouveaux jeux ?

| Âge du jeu | Jeux | CCU | Part | ≥ 10 000 CCU | ≥ 50 000 CCU |
|---|---|---|---|---|---|
| 0 à 30 jours | 224 | 1 912 581 | 12 % | 51 | 5 |
| 30 à 90 jours | 389 | 4 400 616 | 27 % | 74 | 9 |
| 90 à 180 jours | 151 | 1 176 030 | 7 % | 17 | 2 |
| 180 à 365 jours | 197 | 798 198 | 5 % | 18 | 1 |
| 1 à 3 ans | 315 | 2 546 304 | 16 % | 36 | 11 |
| plus de 3 ans | 355 | 5 344 671 | 33 % | 53 | 14 |

- **39 % des joueurs connectés sont dans un jeu créé il y a moins de 90 jours.** Le marché est ouvert.
- La contrepartie : la tranche 90 à 365 jours ne pèse que 12 %. **La plupart des succès récents retombent en trois mois.**
- Aucun créateur n'a deux jeux récents au-dessus de 10 000 joueurs dans la photo : les succès viennent de studios différents.

## 4. Ce qui perce en ce moment

Classements « Up-and-Coming » (215 jeux, âge médian 20 jours) et « Top Trending » (245 jeux, âge médian 36 jours) : Tycoon est premier dans les deux (26 et 27 jeux), Incremental Simulator second (23 et 24).

Jeux Tycoon créés depuis moins de 200 jours, les premiers :

| Jeu | CCU | Âge | Like | Visites | Joueurs par serveur |
|---|---|---|---|---|---|
| Steal An Egg | 491 831 | 155 j | 91 % | 14 160 M | 7 |
| Chop a Tree and Grow an Egg | 213 533 | 53 j | 98 % | 152 M | 8 |
| Snipe For Animals | 130 396 | 42 j | 95 % | 337 M | 6 |
| Steal an Anime Pack | 98 668 | 135 j | 96 % | 73 M | 5 |
| Throw An Egg Into Space | 62 389 | 47 j | 96 % | 168 M | 6 |
| Build an Army! | 17 269 | 40 j | 98 % | 12 M | 6 |
| Roll for Cars | 16 966 | 79 j | 99 % | 23 M | 6 |
| Knife For Animals | 13 678 | 21 j | 96 % | 10 M | 5 |
| Race An Egg | 13 273 | 15 j | 97 % | 3,5 M | 5 |
| Throw Powers for Superheroes | 12 792 | 16 j | 98 % | 3,6 M | 5 |
| Throw Food For Animals | 11 384 | 99 j | 94 % | 675 M | 5 |
| Throw Magnet For Treasure | 7 362 | 39 j | 95 % | 6,3 M | 6 |

Recoupement par des sources extérieures (classements tiers, lus le 27/12/2026) : GEEIQ (photo du 8/12), Endgame Tools (22/12), Trendoday (16 au 24/12, 48 relevés par jour) et Livecounts placent les mêmes jeux aux mêmes rangs. Ces sites relaient le classement officiel, ils ne sont pas une mesure indépendante, mais ils montrent que la photo du 27/12 n'est pas un accident : Snipe For Animals est entre le 6ᵉ et le 11ᵉ rang depuis le 16/12, Chop a Tree est passé du 21ᵉ au 5ᵉ rang entre le 16 et le 24/12.

### La boucle commune (lue dans les descriptions officielles des jeux)

Les douze jeux du tableau décrivent la même boucle, avec un geste différent :

1. **Un geste simple avec une jauge de précision** (lancer, tirer, courir) : « tap the meter for a PERFECT throw », « hit 100 % for a flying start ».
2. **La distance atteinte décide de la zone**, et la zone décide de la rareté de ce qu'on obtient (animal, œuf).
3. **Ce qu'on obtient se pose dans son enclos et rapporte de l'argent chaque seconde**, parfois hors ligne (Roll for Cars, Race An Egg, Throw Magnet).
4. **L'argent achète un meilleur outil ; un poste d'entraînement augmente la statistique du geste** ; on atteint des zones plus lointaines.
5. Par-dessus : raretés (de Common à Secret), **tailles** (géant) et **mutations**, un **index** à compléter, des codes, des serveurs de 5 à 8 joueurs.

Les mots des titres des jeux Simulation de moins de 120 jours confirment : « egg » (5 jeux, 292 000 CCU, like médian 96 %), « animals » (9 jeux, 177 000, 92 %), « snipe » (4, 147 000, 96 %), « throw » (8, 116 000, 94 %), « roll » (3, 30 000, 94 %). À l'inverse « ragdoll » (20 jeux, 254 000 CCU) n'a que 72 % de like et « realistic » 73 %.

## 5. Ce qui est aimé (votes)

- Classement officiel « Top Rated » (97 jeux) : **60 sont des Simulation** (31 Incremental, 29 Tycoon), dont 37 créés depuis moins d'un an.
- Like médian par sous-genre : Tycoon 95 %, Tower Defense 95 %, Action RPG 94 %, Incremental 93 %. Les moins aimés : Physics Sim 78 %, Obby 77 à 79 %, Party 80 %.
- Chez les jeux de moins de 120 jours, un meilleur like va avec plus de jeux au-dessus de 20 000 joueurs : 3 jeux sur 167 sous 75 % de like, 17 sur 157 au-dessus de 92 %. C'est une corrélation, pas une preuve de cause.
- « Steal » (voler les autres joueurs) : 10 jeux récents, like médian 93 %, mais les deux géants du format sont moins bien notés que les jeux sans vol (Steal a Brainrot 85 %, Steal An Egg 91 %, contre 95 à 98 % pour Snipe, Chop, Throw).

## 6. Ce qui rapporte et ce qui retient

- **Top Earning** (126 jeux sur ordinateur et téléphone) : Battlegrounds 14, Action RPG 11, **Tycoon 11 dont 8 de moins d'un an**, Tower Defense 9, Vehicle Sim 9, Incremental 8. Tycoon est le sous-genre où des jeux jeunes arrivent le plus vite parmi ceux qui rapportent (Snipe For Animals 14ᵉ à 42 jours, Chop a Tree 22ᵉ à 53 jours).
- **Top Revisited** (129 jeux) : Battlegrounds 18, Tower Defense 15, Incremental 11, Sports 11, Action RPG 10. **Tycoon n'y a presque personne** (9 jeux sur 110 classés).
- Tycoon par âge : médiane de 6 225 CCU entre 30 et 60 jours, **1 520 entre 60 et 120 jours**.

Conclusion chiffrée : le Tycoon de collection attire, plaît et rapporte vite, **mais retient mal**. Sa faiblesse est la durée de vie.

## 7. Ce que Roblox récompense (documentation officielle)

Page « Discovery » de create.roblox.com (mise à jour le 07/10/2026) et FAQ : l'algorithme « Recommended for You » de la page d'accueil, d'où vient la grande majorité des joueurs, regarde par joueur :

- **Le plus important** : taux de passage au jeu après l'affichage (vignette et titre), **taux de départ pendant la première session** (moins de 60 secondes, et 61 à 180 secondes), **jours de jeu** (jour 1, jours 2 à 7, jours 8 à 28), **temps de jeu** (plafonné à 60 minutes par jour).
- **Important** : jours de jeu avec des amis, sessions qualifiées, jours de dépense, Robux dépensés.
- Depuis juin 2026, Roblox mesure sur 28 jours au lieu de 7 pour favoriser les jeux qui retiennent (annonce officielle du 18/06/2026).

Repères de rétention (rapport GameAnalytics 2025, jeux de plus d'un million de joueurs par mois, environ 47 % de l'engagement Roblox ; source sérieuse mais limitée aux jeux qui utilisent leur outil) :

| Durée moyenne de session | Rétention J1 médiane | J7 médiane | Sessions par jour |
|---|---|---|---|
| 0 à 3 min | 4,3 % | 0,4 % | 1 |
| 7 à 12 min | 7,9 % | 0,9 % | 1 |
| 13 à 18 min | 10,2 % | 1,2 % | 1 |
| 19 à 24 min | 11,5 % | 1,6 % | 1,8 |
| 25 min et plus | 10,8 % | 1,8 % | 2,2 |

Le palier se situe à **19 minutes de session** : au-dessus, les joueurs reviennent presque deux fois par jour.

Appareils : même rapport, 48 % des joueurs jouent sur ordinateur et téléphone, 38 % sur ordinateur seul, 7 à 10 % sur téléphone seul. Un jeu doit donc se jouer au pouce comme au clavier. (Le chiffre « 80 % des sessions sur mobile » qu'on lit sur des sites de statistiques n'a pas pu être rattaché à une source officielle : non retenu.)

Contexte de la plateforme (lettres aux actionnaires de Roblox) : 132 millions d'utilisateurs par jour au 1ᵉʳ trimestre 2026, 123 millions au 2ᵉ (en baisse trois trimestres de suite, mais + 10 % sur un an).

Règle à respecter : tout objet aléatoire payé en Robux, même indirectement, impose d'afficher les probabilités et de respecter `PolicyService` (page officielle « Paid random items », mise à jour le 19/08/2026).

## 8. Ce que l'étude conclut

| Critère | Ce que disent les chiffres |
|---|---|
| Genre à viser | Simulation / Tycoon de collection : premier en « Up-and-Coming » et « Top Trending », like médian le plus haut (95 %), 30 jeux récents au-dessus de 5 000 joueurs |
| Boucle | Geste à jauge → distance → zone → créature rare → enclos qui rapporte → meilleur outil et entraînement |
| Ce qu'on collectionne | Animaux et œufs (mots les mieux notés), créatures originales : pas de licence, pas de personnage connu |
| Taille des serveurs | 5 à 8 joueurs, un terrain par joueur |
| Défaut du format à corriger | La durée de vie : ajouter ce qui fait revenir (renaissance, index, gains hors ligne, récompense du jour, objectifs de session de 20 minutes, bonus entre amis) |
| À éviter | Obby (79 % de like), ragdoll et « realistic » (72 à 73 %), vol entre joueurs en première version (moins bien noté, et source de frustration) |
| Première minute | Un premier lancer et une première créature en moins de 60 secondes (signal « départ pendant la première session ») |

**Ce que les chiffres ne disent pas** : quel geste choisir. Douze gestes différents marchent ; le geste retenu pour notre jeu (lancer un avion en papier et le piloter) est un choix de conception, vérifié seulement par l'absence de jeu identique dans la recherche Roblox du 27/12 (`recherche/recherche_noms.py`). C'est une hypothèse, pas un résultat.

## Sources

- Classements et fiches : roblox.com, API publiques citées plus haut, photo du 27/12/2026 19 h 01 UTC.
- https://create.roblox.com/docs/discovery et https://create.roblox.com/docs/discovery-faq (signaux de recommandation).
- https://devforum.roblox.com/t/recommended-for-you-algorithm-improvements-that-better-value-long-term-retention/4684575 (passage à 28 jours).
- https://www.gameanalytics.com/cn/reports/2025-roblox-report (repères de rétention et appareils).
- https://create.roblox.com/docs/production/monetization/paid-random-items (objets aléatoires payants).
- Lettres aux actionnaires Roblox T1 et T2 2026 (s27.q4cdn.com), relayées par Benzinga et Shacknews.
- Recoupement des rangs : geeiq.com/top-roblox-games, endgametools.com/en/roblox/charts, trendoday.com/roblox/playing-now, livecounts.nl/roblox-charts.
