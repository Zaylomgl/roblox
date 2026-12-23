# Ce dont le projet a besoin de vous

Document unique. Tout ce qui suit est **facultatif pour utiliser le projet**
(il fonctionne tel quel), mais chaque point débloque quelque chose de précis.
Classé du plus utile au moins utile.

Rien de payant n'a été utilisé. Outils employés, tous gratuits : Lune, selene,
StyLua, three.js, Playwright/Chromium, l'API Open Cloud de Roblox, GitHub Actions.

## 0. Essayer les mondes ouverts

**Pourquoi.** Ils passent tous les tests hors de Roblox, mais aucun n'a encore été vu dans
le vrai Roblox. Votre œil dira lesquels valent la peine d'être poursuivis. **Tant que ce
premier essai n'est pas fait, fabriquer d'autres mondes multiplie peut-être le même défaut.**

**Comment.** Suivre « Essayer un monde » dans [`mondes/README.md`](mondes/README.md) (où télécharger
les fichiers y est écrit), cinq minutes par monde : d'abord `lavande-jardin`, le jeu le plus récent, puis `lavande-oeufs` (les jeux d'œufs sont
les plus demandés dans nos relevés), puis `dinos` et `automne`, écrits à la main. Me dire lesquels vous plaisent,
avec une photo du bilan (bouton 📋 dans le jeu).

**Avant de publier un monde** : autoriser les modèles 3D fabriqués par le jeu (« Allow Mesh /
Image APIs »), sinon les arbres restent simples. Marche à suivre dans `mondes/README.md`.

**Sans ordinateur** : la page privée « Visite des mondes » contient une version courte de chaque jeu, à ouvrir
sur un téléphone. Elle dit si l'idée plaît, pas si le jeu marche dans Roblox.

## 0 bis. Essayer dix minutes le premier jeu « évolution »

**Pourquoi.** C'est le nouveau format, celui de la famille la plus jouée dans nos relevés.
Tout passe hors de Roblox, mais rien n'a encore tourné dans le vrai moteur : ni
l'agrandissement du personnage, ni les portails, ni l'interface sur un téléphone.

**Comment.** Suivre l'étape 3 de [`JOUR-J.md`](JOUR-J.md) avec le fichier
`evolution-volcan.rbxl`, puis remplir [`jeux/evolution-volcan-sortie.md`](jeux/evolution-volcan-sortie.md)
ou me dicter vos remarques.

## 1. Rejouer dix minutes aux deux jeux corrigés

Votre premier essai a tout changé : merci. Voici ce que j'en ai fait, et ce que
je ne peux toujours pas vérifier sans vous (l'environnement de test de Roblox
n'a ni physique, ni joueur, ni son, ni image).

**Comment.** Dans Studio : View → Command Bar, coller tout le contenu de
`maps/tour-volcan.lua`, Entrée, puis le bouton **Play** (pas « Play Here », qui
fait apparaître à l'endroit de la caméra). Même chose avec `maps/evasion-prison.lua`.

| Votre retour | Ce que j'ai fait | À me confirmer |
|---|---|---|
| Trop de lumière, un flou, on ne voit rien | Brume, éblouissement et halo plafonnés ; lumières deux fois moins fortes ; rayons de soleil retirés ; dessous des plateformes du volcan en lave craquelée au lieu de néon | Est-ce net maintenant ? Trop terne ? Une capture d'écran m'aiderait beaucoup |
| Gemmes et coupe : de simples cubes jaunes | Gemmes taillées à huit facettes, coupe avec pied, vasque et anses, plateformes à cadre et gradins | Est-ce au niveau ? Quel élément reste trop pauvre ? |
| Apparition dans le vide sur l'évasion | Je n'ai pas pu le reproduire : dans le vrai moteur, le point d'apparition a bien un sol dessous. Hypothèse non vérifiée : le bouton « Play Here ». Dans tous les cas, un filet de sécurité ramène au départ tout joueur apparu ou tombé hors de la map | Apparaissez-vous bien dans la cour ? |
| Après une chute, retour au début au lieu du checkpoint | Une chute ramène à la dernière arche franchie, sans mourir. Après une mort (barre, braise), le personnage est remis sur son arche | Les deux cas marchent-ils ? |
| Des cases partout, on pourrait tout faire en marchant | Vides de 4,6 à 6,9 studs (au lieu de 3,4 à 6,5), dalles plus petites, plus aucun obstacle franchissable en marchant | Trop facile, bien, ou trop dur ? À partir de quelle étape ? |
| Dalles de verre qui disparaissent trop vite | Elles rougissent au premier pas, pâlissent, et ne disparaissent qu'au bout de 3 secondes | Est-ce le bon délai ? |
| Bruit horrible (gemmes, checkpoint) | Je ne peux pas écouter : j'ai gardé le son mais beaucoup plus bas et plus aigu, donc plus bref | Supportable ? Sinon, voir le point « son » ci-dessous |
| Fini en 20 minutes, rien pour revenir | Chronomètre et record au classement ; cinq reliques secrètes par jeu, cachées sous des paliers ; traînée derrière le joueur à 1, 3, 5 et 10 victoires | Trouvez-vous une relique ? Le record s'affiche-t-il à l'arrivée ? |

**Pas encore testé par vous** (votre premier essai s'est arrêté avant) : barres
tournantes (tuent-elles même si vous ne bougez pas ?), tapis roulant (vous
pousse-t-il vers l'arrière ?), victoire en haut, fluidité sur téléphone.

**Le son.** Le plus simple : dans Studio, ouvrir la Toolbox → Audio, choisir un
son de ramassage et un son de checkpoint qui vous plaisent, et me donner leurs
deux numéros (asset ID). Je les brancherai dans tous les jeux.

**Variante qui me rend autonome.** Brancher Claude Code à Roblox Studio sur
votre ordinateur, comme décrit dans `rpg/GUIDE-CLAUDE-CODE-STUDIO.md` (pull
request « RPG Givrecendre »). Je pourrais alors voir le vrai rendu et tester en
jouant moi-même. Je n'ai pas vérifié ce guide dans cette session.

## 2. Une place Roblox réservée aux tests

**Pourquoi.** Une seule expérience est configurée (`pipeline/experience.json`) :
celle des Îles Célestes. Pour tester deux jeux dans le vrai moteur, j'ai dû les
envoyer en **brouillon** sur cette place (versions 9, 10, 12 et 13, invisibles
des joueurs), puis y remettre à chaque fois Les Îles Célestes (versions 11 et
14, re-testées). La version publiée, celle que voient les joueurs, n'a pas été touchée.

**Ce qu'il me faut.** Une expérience vide créée sur le Creator Hub, et ses deux
numéros : `universeId` et `placeId`. Si la clé API est limitée à une
expérience, lui ajouter celle-ci avec les mêmes quatre droits.

## 3. Une expérience Roblox par jeu à publier

**Pourquoi.** Chaque jeu publié a besoin de sa propre expérience (ses joueurs,
ses sauvegardes, sa boutique). L'outil refuse désormais de publier
un jeu qui n'a pas la sienne : il remplacerait Les Îles Célestes.

**Ce qu'il me faut.** Me dire **quel jeu publier en premier**, et me donner
le lien de la page Roblox créée pour lui (étape 5 de [`JOUR-J.md`](JOUR-J.md)). Je ne
publierai jamais une version visible des joueurs sans votre accord.

Pour un monde ouvert, tout ce qu'il faut recopier (nom, description, réglages, boutique)
est déjà écrit dans `mondes/lancement/<nom>.md`.

## 4. Quatre réglages sur GitHub

| Réglage | Où | Ce que ça débloque |
|---|---|---|
| Fusionner les pull requests dans l'ordre : la 6 (la Fabrique), la 7 (les dix mondes ouverts), puis la 8 (la fabrique de mondes), en suivant les étapes ci-dessous | Les pull requests | Les deux agents, « Fabrique — nouveau jeu » (lundi) et « Mondes — nouveau monde » (jeudi), ne démarrent qu'une fois sur la branche par défaut. Ni l'un ni l'autre n'a donc encore tourné tout seul |
| Autoriser « Allow GitHub Actions to create and approve pull requests » | Settings → Actions → General | Sans lui, les agents poussent bien leur branche, mais vous devrez ouvrir la pull request à la main. Celui du jeudi finit alors en rouge, pour que cela se voie, et s'arrête au troisième monde en attente |
| Dans chaque pull request ouverte par un agent : bouton « Approve workflows to run » | En bas de la pull request | GitHub ne lance pas seul les contrôles d'une pull request ouverte par un robot ([documentation](https://docs.github.com/en/actions/concepts/security/github_token)). L'agent des mondes a déjà fait les mêmes avant de l'ouvrir |
| Fermer la pull request 5, « Photos des classements » | La pull request | Ses relevés sont déjà inclus dans la 6 |
| Fermer la pull request 9, « jardins » | La pull request | Tout son contenu est réuni dans la 8 |

**Fusionner sans rien perdre.** La 7 vise la branche de la 6, et la 8 celle de la 7. Fusionnées telles
quelles, elles n'arriveraient jamais sur la branche par défaut, `claude/roblox-fable5-map-prompt-d7gma9`.

1. Pull request 6 : « Ready for review », puis « Merge pull request » et « Confirm merge ».
2. Pull request 7 : bouton « Edit » à côté du titre, choisir la branche par défaut comme branche de base,
   « Change base » ([documentation](https://docs.github.com/en/pull-requests/how-tos/create-pull-requests/changing-the-base-branch-of-a-pull-request)),
   puis fusionner.
3. Pull request 8 : « Ready for review », même changement de base, puis fusionner.
4. Onglet **Actions** : « Mondes — nouveau monde » apparaît dans la liste, avec un bouton « Run workflow ».

Ou demander à Claude de le faire : un « oui, fusionne » suffit.

## 4 bis. Laisser Claude lire la documentation de Roblox

**Pourquoi.** L'environnement de travail en ligne bloque `create.roblox.com` et `devforum.roblox.com` : les règles
citées dans ce dépôt viennent d'extraits de recherche, jamais des pages entières.

**Comment.** Dans les réglages de l'environnement Claude Code en ligne, partie réseau : autoriser ces deux
adresses ([documentation](https://code.claude.com/docs/en/claude-code-on-the-web)). Gratuit.

## 5. Des décisions

| Décision | Mon avis (étiqueté comme tel) |
|---|---|
| Ouvrir les jeux aux moins de 16 ans ? | Sans cela, un nouveau jeu n'est proposé qu'aux comptes de 16 ans et plus vérifiés. L'ouverture demande une vérification d'identité et une **dépense** (abonnement ou dépôt remboursable) : détails et sources dans [`JOUR-J.md`](JOUR-J.md). Opinion : attendre qu'un jeu ait plu à de vrais joueurs |
| Quel format rendre constructible ensuite ? | Opinion : aucun avant d'avoir essayé l'évolution en vrai ; ensuite œufs/collection (score 35), qui peut reprendre ses îles |
| Que faire de la pull request « RPG Givrecendre » ? | Sans avis : elle est indépendante de la Fabrique |
| Rythme des agents GitHub (un petit jeu le lundi, un monde le jeudi) | Opinion : suffisant tant que personne n'a joué aux premiers. L'agent des mondes s'arrête de lui-même quand trois attendent votre avis |
| Les prix des boutiques des mondes (25 à 299 Robux) | Ce sont mes propositions, écrites dans chaque page de `mondes/lancement/`. Opinion : garder ces prix pour le premier monde, puis les changer sur le Creator Hub d'après les ventes |
| Des mondes séparés, ou réunis dans une seule expérience ? | Opinion : séparés, comme aujourd'hui. Chaque monde a son nom, son image et ses joueurs ; on garde ceux qui marchent |

## 6. Ce qui se crée sur le Creator Hub, pour plus tard

| Besoin | À quoi ça sert | Remarque |
|---|---|---|
| Icône et miniatures de chaque jeu | Page Roblox du jeu | À capturer dans Studio : les maquettes de `mondes/affiches/` montrent le cadrage, pas le vrai rendu. Textes à recopier : `mondes/lancement/` |
| Badges | Objectifs à long terme (le validateur signale leur absence) | Je ne peux pas confirmer le coût actuel d'un badge : à vérifier sur le Creator Hub |
| Produit « passer l'étape » et passes, par expérience | Revenus | Les identifiants actuels de la boutique appartiennent à l'expérience des Îles Célestes |
| Boutique d'un monde | Revenus | Une seule commande, `opencloud.py boutique --jeu <nom>`, une fois la page créée et la clé en place. Avant, la boutique et son bouton restent cachés, et le jeu marche sans elle |
| Avatars « R15 Only » | Taux de reversement plus élevé pour les joueurs américains majeurs | Dans Studio, fenêtre Avatar Settings. Détails et source dans [`recherche/rapport-revenus-et-decors.md`](recherche/rapport-revenus-et-decors.md) |

## 7. Pour information : limite d'usage

Deux agents que j'avais lancés en parallèle (tests, relecture) ont été coupés
par la limite d'usage de cinq heures avant d'avoir rien produit. J'ai fait leur
travail moi-même. Rien à faire de votre côté ; cela explique seulement le délai.
