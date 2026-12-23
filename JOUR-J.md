# Jour J : sortir un jeu de qualité en une journée

L'idée : la machine fait en quelques secondes ce qui se construit et se vérifie tout
seul ; la journée sert à ce qu'elle ne sait pas faire, **jouer, juger et corriger**.

Pour le propriétaire, tout commence par une phrase à Claude : « on fait un jour J »
(ou la commande `/jour-j` dans ce dépôt).

## Le déroulé

Les durées humaines sont des objectifs, pas des mesures.

| Moment | Qui | Quoi | On passe à la suite quand… |
|---|---|---|---|
| 1. Matin, 15 min | Vous + Claude | Choisir le format et le thème parmi ce qui monte | un seul jeu est choisi |
| 2. Quelques secondes | Claude | Créer, tester, dessiner l'aperçu, remplir la grille de qualité | le verdict est « À ESSAYER » |
| 3. 30 min | Vous | Jouer 10 minutes dans Roblox Studio, noter ce qui ne va pas | vous avez une liste de remarques, même courte |
| 4. 2 à 3 h | Claude, puis vous | Corriger, régénérer, rejouer. **Trois allers-retours au plus** | plus rien de bloquant |
| 5. Après-midi, 30 min | Vous | Créer la page Roblox du jeu (privée), icône et images | Claude a le lien de la page |
| 6. 1 h | Vous | Faire jouer 2 ou 3 personnes, **sans rien leur expliquer** | elles ont compris seules et ont envie de continuer |
| 7. Fin de journée | Vous | Décider : on ouvre au public, ou pas | toutes les cases de `jeux/<nom>-sortie.md` sont cochées |

**Règle d'arrêt.** Si à 17 h les joueurs du point 6 s'ennuient ou ne comprennent pas,
on ne sort pas : on garde la page privée et on reprend un autre jour. Un jeu sorti trop
tôt se fait juger sur sa première impression.

## 1. Choisir

Voir ce qui monte dans les classements :

```bash
lune run fabrique/creer -- --tendances
```

| Format | Pour qui | Durée d'une partie | Ce qui fait revenir |
|---|---|---|---|
| `evolution` | Ceux qui aiment progresser et devenir énormes | Trophée en 30 à 50 min (simulé, 8 zones) | Renaissances, améliorations, trophées, récompense du jour |
| `evasion`, `tour` | Ceux qui aiment les parcours | 20 min environ (premier essai du propriétaire, avant les corrections) | Record de temps, reliques cachées |

D'après nos relevés, « Simulation » (famille du format `evolution`) réunit 41 % des
joueurs relevés, contre 4 % pour les parcours. C'est donc le choix conseillé, sans garantie.

## 2. Créer

```bash
./fabrique/nouveau-jeu.sh --format evolution --theme volcan
```

Résultat : `maps/<nom>.lua` (le jeu), `jeux/<nom>.md` (sa fiche, avec titre et
description pour Roblox), `jeux/apercus/<nom>.jpg`, `jeux/<nom>-sortie.md` (la grille) et
`build/<nom>.rbxl` (à ouvrir dans Roblox Studio).

**Un monde ouvert plutôt qu'un petit jeu ?** Même journée, autre commande :

```bash
./mondes/nouveau-monde.sh
```

Compter quelques minutes au lieu de quelques secondes. La page à recopier est
`mondes/lancement/<nom>.md` (nom, description, réglages, boutique), les images sont dans
`mondes/affiches/`. Dans Studio, le sol n'apparaît qu'après **Play** : c'est normal.

## 3. Jouer dans Roblox Studio

1. Enregistrer sur l'ordinateur le fichier `<nom>.rbxl` donné par Claude.
2. Double-cliquer dessus : Roblox Studio s'ouvre.
3. Cliquer sur **Play** (pas « Play Here »).
4. Jouer 10 minutes comme un joueur normal.
5. Ouvrir la fenêtre **Output** (menu View ou Window selon la version) : une ligne rouge
   est une erreur, la copier à Claude.
6. Dire à Claude ce qui ne va pas, avec une capture d'écran si possible.

Dans un fichier ouvert ainsi, la progression n'est pas sauvegardée : c'est normal.

## 4. Corriger

| Remarque | Où Claude le règle |
|---|---|
| Trop long, trop court, trop cher | `fabrique/gabarits/evolution.regles.lua` : le simulateur redonne aussitôt la durée de la partie |
| Taille, vitesse, sauvegarde, portails | `fabrique/gabarits/evolution.server.lua` |
| Textes, boutons, sons | `fabrique/gabarits/evolution.client.lua`, `src/ReplicatedStorage/Partage/Textes.luau` |
| Décor vide, couleurs | `fabrique/gabarits/evolution.lua`, `fabrique/themes.luau` |
| Le tracé ne plaît pas | Une autre graine : `--graine 52` |

Une correction dans un gabarit profite à tous les jeux suivants. Régénérer ensuite avec la
commande écrite en tête de `maps/<nom>.lua`, puis `./pipeline/run.sh`.

## 5. Créer la page

Chaque jeu a **sa** page Roblox : ses joueurs, ses sauvegardes, sa boutique. Publier un
jeu sans page à lui est refusé par l'outil, car il remplacerait Les Îles Célestes.

1. Dans Studio, le jeu ouvert : menu **File**, puis **Publish**.
2. Choisir de créer un **nouveau** jeu, surtout pas d'en remplacer un existant.
3. Recopier le nom, le genre et la description de la fiche `jeux/<nom>.md`.
4. Cliquer sur **Save**. Le jeu est en ligne mais **privé** : vous seul y avez accès.
5. Donner à Claude le lien de la page (`https://www.roblox.com/games/…`).

Claude relie alors le jeu à sa page :

```bash
python3 pipeline/opencloud.py relier <nom> <lien>
```

La boutique (passes et produits payants pour les joueurs) reste masquée tant qu'elle n'est
pas créée pour ce jeu avec `opencloud.py boutique --jeu <nom>`. Elle peut attendre : un
premier jour sans boutique est très bien.

Pour un monde ouvert, les cinq **badges** se créent au même moment : noms, textes et images dans
`mondes/lancement/<nom>.md`, partie « Badges ». Gratuit jusqu'à cinq par jour.

Avant d'ouvrir, acheter chaque article une fois dans Studio, **en commençant par le moins cher**.
Roblox [annonçait des achats simulés](https://devforum.roblox.com/t/mock-purchases-in-studio/26974) dans Studio, mais un
[bug a déjà débité un vrai compte](https://devforum.roblox.com/t/bought-gamepass-in-studio-and-still-got-charged-on-roblox/4749186) : vérifier le
solde après le premier essai.

**Icône et images** : des captures faites dans Studio, pas les aperçus du dépôt, qui ne
sont pas le vrai rendu.

**Faire essayer sans ouvrir au public.** Roblox permet d'inviter jusqu'à **10 amis** Roblox sur un jeu encore privé :
menu **File**, puis **Invite early testers**, choisir les amis, **Invite**. Roblox demande une vérification
d'âge si elle n'est pas faite ([documentation](https://create.roblox.com/docs/production/publishing/publish-games-and-places)).

## 6 et 7. Ouvrir au public

1. Sur le [Creator Hub](https://create.roblox.com/), ouvrir le jeu.
2. Remplir le **questionnaire de contenu** (obligatoire) : répondre d'après ce que le jeu
   contient vraiment. Une barre tournante peut faire « mourir » le personnage, sans sang.
3. Choisir l'audience : **Publish settings**, **Manage Audience**, puis **Manage access**.

**À savoir avant de compter sur un afflux de joueurs.** D'après la documentation et les
annonces de Roblox, un nouveau jeu n'est d'abord proposé qu'aux comptes de **16 ans et
plus dont l'âge est vérifié**. C'est gratuit. L'ouvrir aux plus jeunes demande une vérification
d'identité, la double authentification, le questionnaire entier, une évaluation du jeu, et soit un
abonnement Plus ou Premium depuis deux mois de suite, soit un dépôt remboursable de 1 000 Robux
par jeu, perdu si le jeu est retiré pour infraction aux règles. C'est une **dépense** : à décider
par le propriétaire, jamais par Claude. L'évaluation demande **100 parties de joueurs « très engagés »** en 60 jours,
c'est-à-dire des joueurs qui ont aussi dépensé sur Roblox pendant cette période, dans n'importe quel jeu
([documentation](https://create.roblox.com/docs/production/publishing/kids-and-select), page du 18/12/2026 ; l'annonce de juin disait 500).

## Ce que cette méthode ne garantit pas

- Des joueurs : aucun outil d'ici ne peut le promettre.
- Le rendu, les sons, la fluidité sur téléphone et le plaisir : seul le point 3 les vérifie.
- Pour le format `evolution`, rien n'a encore tourné dans le vrai moteur Roblox : ni
  l'agrandissement du personnage, ni les portails. Le premier essai dans Studio est
  indispensable.

## Sources

Les deux premières lignes ont été lues en entier le 23/12/2026 ; les deux suivantes, le 21/12/2026, par **extraits de
recherche**. Les noms de menus peuvent changer.

- [Créer et publier un jeu](https://create.roblox.com/docs/production/publishing/publish-games-and-places) (privé par défaut, questionnaire, audience)
- [Roblox Kids et Select](https://create.roblox.com/docs/production/publishing/kids-and-select), [conditions de publication](https://devforum.roblox.com/t/alternate-publishing-requirements-for-roblox-kids-and-select/4630944), [annonce du lancement](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717)
- [Accueil des nouveaux joueurs](https://create.roblox.com/docs/production/game-design/onboarding) (« s'amuser en 5 minutes ou moins »)
- [Changer la taille d'un personnage](https://devforum.roblox.com/t/introducing-an-engine-level-model-scale-api-beta/2205722)
- Parts de joueurs : [`recherche/rapport-niche.md`](recherche/rapport-niche.md), relevés du 31/10 au 13/11/2026
