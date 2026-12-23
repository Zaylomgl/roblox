# Ce qui rapporte, et ce qui est beau, sur Roblox (décembre 2026)

**Fiabilité.** Relues en entier le 23/12/2026 : les pages Roblox sur l'échange des Robux, le taux U.S. 18+, Creator
Rewards et les objets aléatoires payants. Le reste vient des **extraits affichés par le moteur de recherche**. Les revenus
par jeu sont des **estimations de sites tiers**, qui se contredisent parfois du simple au
quintuple. Roblox ne publie pas ces chiffres. À prendre comme des ordres de grandeur.

## Les jeux qui rapportent le plus

| Jeu | Estimation | Source |
|---|---|---|
| RIVALS (tir) | 8 à 18 M$ par mois | [myleafs](https://www.myleafs.com/app/roblox/charts/top-earning), [RoWatcher](https://rowatcher.com/news/the-10-highest-earning-roblox-games-in-2026-and-what-they-mean-for-the-platform) |
| Anime Pixel Legends | 2,8 à 13,9 M$ par mois | [Spawnradar](https://www.spawnradar.com/charts/highest-earning), [Bloxprices](https://www.bloxprices.com/roblox-top-earning-games/) |
| Brookhaven (vie en ville) | environ 634 M$ depuis sa sortie | [Statroblox](https://statroblox.com/tools/roblox-revenue-calculator) |
| Blox Fruits | environ 474 M$ depuis sa sortie | idem |
| Adopt Me! | environ 338 M$ depuis sa sortie | idem |

The Forge était premier en revenus en [décembre 2025](https://games.gg/news/roblox-top-games-and-trends-december-2025/).
Dans nos propres relevés, Steal An Egg est le plus joué, et « Simulation » réunit 41 % des
joueurs ([rapport de niche](rapport-niche.md)).

## Comment l'argent arrive

- Un créateur garde 70 % des Robux dépensés dans son jeu ([documentation](https://create.roblox.com/docs/monetize-experiences)),
  puis les échange à 0,0038 $ pièce, à partir de 30 000 Robux, soit 114 $
  ([documentation](https://create.roblox.com/docs/production/monetization/developer-exchange)).
- **0,0054 $ au lieu de 0,0038 $** pour ce que dépensent les joueurs des États-Unis dont l'âge vérifié
  est de 18 ans ou plus, depuis le 8 juin 2026. Condition : aucun joueur ne doit pouvoir jouer avec
  un avatar R6 ([documentation](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate),
  [annonce](https://about.roblox.com/newsroom/2026/04/roblox-fuels-high-fidelity-games-over-18-players-increases-qualifying-devex-rate-42)).
  D'où la ligne « Avatar : R15 Only » de chaque page de lancement.
- Roblox a versé 1,5 milliard de dollars aux créateurs en 2025, mais très concentrés sur les mille premiers
  ([Statroblox](https://statroblox.com/guides/roblox-2026-year-in-review)).
- Ce qui se vend : avantages permanents (pass), achats répétables (relancer un tirage,
  accélérer), cosmétiques, serveurs privés ([documentation Roblox](https://create.roblox.com/docs/production/monetization)).
- Le nombre de joueurs ne suffit pas : à audience égale, certains jeux gagnent bien plus que
  d'autres ([Games.gg](https://games.gg/news/roblox-top-earning-games-in-june-2025/)).
- Les succès retombent vite : Grow a Garden est sorti du top 10 en quelques mois. D'où l'idée
  d'une [fabrique](../mondes/fabrique/README.md) qui propose un monde neuf chaque semaine.

### Sans rien vendre

| Source de revenus | Ce que Roblox verse | Conditions relevées |
|---|---|---|
| [Creator Rewards](https://create.roblox.com/docs/creator-rewards), présence | 5 Robux par jour et par joueur « Active Spender » | Il a dépensé au moins 9,99 $ sur Roblox en 60 jours, joue au moins 10 minutes, et le jeu est l'un de ses trois premiers de la journée. Versé après 60 jours |
| [Creator Rewards](https://create.roblox.com/docs/creator-rewards), nouveaux joueurs | 35 % des 100 premiers dollars dépensés par un joueur nouveau ou revenu | Créateur à l'identité vérifiée. Le joueur arrive par le lien ou le nom du jeu, y joue 10 minutes le jour même, et le jeu garde en moyenne **100 joueurs par jour** pendant 60 jours |
| [Vidéos récompensées](https://create.roblox.com/docs/production/promotion/rewarded-video-ads) | Par vidéo vue, montant non trouvé | Identité vérifiée, 13 ans et plus, 2 000 visiteurs différents par mois |

Conséquence pour nos mondes : un joueur qui reste **dix minutes** peut rapporter même s'il n'achète
rien. C'est le rôle des premiers pas guidés, des missions du jour et des cadeaux de présence.

## Ce que ces jeux ont en commun, et où on le retrouve ici

| Principe | Dans nos jeux |
|---|---|
| On comprend le but en dix secondes | Un objectif écrit en haut de l'écran, un repère lumineux |
| Une action courte, répétée, qui paie tout de suite | Voler un œuf, donner un coup de pioche, lancer la ligne |
| Une part de hasard | Qualité forgée, rareté des poissons, œufs dorés |
| Un prochain palier toujours visible | Nid, mine ou île juste hors de portée |
| Jouer à plusieurs | Feu commun, filons partagés, maisons voisines |
| Une raison de revenir | Gains en absence, collection, record, récompense du jour |

Aucun tirage au sort ne se paie, ni en Robux ni avec la monnaie du jeu : vendre du hasard impose des
règles particulières, à étudier avant d'y toucher.

## Ce qui n'est pas repris

Le tir (RIVALS) et les personnages d'anime : les premiers demandent des combats très réactifs,
impossibles à vérifier sans joueurs ; les seconds appartiennent à d'autres.

## La boutique des mondes

Elle est écrite et testée dans **tous** les mondes, y compris ceux de la fabrique
([`mondes/moteur/Boutique.luau`](../mondes/moteur/Boutique.luau)). Elle reste cachée, bouton compris, tant
que ses articles n'existent pas sur Roblox. Prix proposés par Claude, à valider par le propriétaire.

| Article | Où | Prix proposé |
|---|---|---|
| Monnaie ×2, pour toujours | Partout, sauf `nuits` | 149 R$ |
| Confort : selle plus rapide, couveuse, sac, panier ou salaire ×2 | Selon le mode, sauf `nuits` | 99 ou 149 R$ |
| Ami du monde : traînée, cape et cœur doré | Partout | 49 R$ |
| Bourse, sacoche, coffre de monnaie | Exploration, œufs et ville | 25, 99, 299 R$ |
| Élan : gains ×2 pendant 15 minutes de jeu | Partout, sauf `nuits` | 39 R$ |
| Fête : gains ×2 pour tout le serveur, 10 minutes | Partout, sauf `nuits` | 79 R$ |
| Grand feu d'artifice | `nuits` | 49 R$ |

Règles tenues par des tests : rien de payant n'est tiré au sort ni n'augmente une chance ; aucun pack ne
paie à lui seul un cycle entier du jeu (le coffre en vaut 40 %, mais il peut s'acheter plusieurs fois) ;
dans un jeu de survie, l'argent n'achète que du style.

À la pêche et à la mine, la monnaie du jeu améliore les chances (canne, marteau). La vendre contre des
Robux ferait de ces améliorations des « objets aléatoires payants » : effet à chiffrer, à déclarer au
questionnaire, et à cacher aux joueurs dont le pays ou l'âge les interdit
([règle](https://create.roblox.com/docs/production/monetization/paid-random-items), [annonce](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622), lues en entier le 23/12/2026). Elle ne s'y vend donc pas.

Dans les mondes « œufs », elle se vend : l'œuf se prend en jouant, jamais contre de la monnaie, et la monnaie ne change pas
les chances de mutation. **Ne jamais y ajouter d'œuf à acheter** : la règle cite « faire éclore un œuf » parmi ses exemples.

Idées écartées pour l'instant : chance ×2 à la pêche (vendre une chance obéit à la règle des
[objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items)),
grandes maisons et voitures de collection dans `ville` (demandent de nouveaux modèles).

## Ce qui rend un monde beau

Jeux souvent cités : Livetopia, Frontlines, Beyond the Dark, Creatures of Sonaria
([Pocket Gamer](https://www.pocketgamer.com/roblox/best-looking-games/)), Ecos: La Brea
([Roblox](https://about.roblox.com/newsroom/2026/07/roblox-studio-fidelity-creator-interviews-twin-atlas-fluorlite-maximillian-ecos)).

| Technique | Source | Ici |
|---|---|---|
| Éclairage réaliste, air légèrement teinté | [Tutoriel Roblox](https://create.roblox.com/docs/tutorials/3D-art/enhancing-outdoor-environments-with-future-lighting) | Oui, réglé par monde |
| Vrai Terrain, falaises érodées, plusieurs matériaux mêlés | [Medium Roblox](https://medium.com/roblox-developer/tips-for-building-beautiful-terrain-6a13fd1ba314), [DevForum](https://devforum.roblox.com/t/tips-for-terraining-in-roblox-studio/258795) | Oui |
| Couleurs sourdes, sentiers courbes, un repère au loin | [DevForum](https://devforum.roblox.com/t/creating-real-realism-forest-path/1332152), [Construct your world](https://create.roblox.com/docs/tutorials/curriculums/environmental-art/construct-your-world) | Oui |
| Charger seulement ce qui est proche | Tutoriels ci-dessus | Oui |
| Modèles 3D et textures sur mesure | Interviews ci-dessus | Arbres, rochers, herbes, habitants, animaux et objets calculés par le jeu ; maisons en pièces simples. Emplacement prévu pour de vrais modèles, voir [`mondes/`](../mondes/README.md) |

La dernière ligne fait la différence entre un beau monde et un monde **hyper réaliste** : elle
demande un artiste 3D ou des modèles du Creator Store.

La fabrique mesure en plus ce qui fait une belle image (sujet, eau, horizon, profondeur, lumière) et
refuse un monde qui n'en offre aucune : [comment la beauté est jugée](../mondes/fabrique/README.md#comment-la-beauté-est-jugée).

## Jeux étudiés

[Steal An Egg](https://games.gg/roblox/guides/steal-an-egg-beginner-guide/) ·
[Fisch](https://devforum.roblox.com/t/creator-spotlight-woozynate-makes-a-splash-with-fisch/3269481) ·
[Brookhaven](https://rowatcher.com/news/brookhaven-rp-at-80-billion-visits-inside-roblox-s-unstoppable-digital-dollhouse) ·
[99 Nights](https://www.pcgamer.com/games/roblox/99-nights-in-the-forest-tips) ·
[The Forge](https://www.pcgamer.com/roblox/the-forge-tips/)

Aucun de ces chiffres ne promet des joueurs ou des revenus à un nouveau jeu.
