# 🍉 Tame A Giant Griffin

Fiche écrite par `lune run mondes/fiches`, à ne pas modifier à la main. Le déroulé complet d'une sortie est dans [`JOUR-J.md`](../../JOUR-J.md).

![Maquette de la miniature](../affiches/savane-refuge-miniature.jpg)

## À recopier sur la page Roblox

**Nom**

```text
🍉 Tame A Giant Griffin
```

**Description** (anglais, langue de la page)

```text
Step 1: throw a watermelon. Step 2: make a friend for life.

🍉 Feed the wild animals of 5 meadows until they trust you
🏡 Lead them home and save some snacks for the road
📈 Keep feeding them: they grow, and grow, and grow
🐾 Ride your giant across the savanna
🌈 Spot a golden, rainbow or cosmic coat before anyone else

Play with friends for a bonus. Your progress is saved.
```

**Description en français** (à ajouter dans les traductions du jeu)

```text
Étape 1 : lance une pastèque. Étape 2 : te voilà avec un ami pour la vie.

🍉 Nourris les animaux sauvages de 5 prés jusqu'à gagner leur confiance
🏡 Ramène-les chez toi, avec des provisions pour la route
📈 Continue à les nourrir : ils grandissent, encore et encore
🐾 Traverse la savane sur ton géant
🌈 Repère avant tout le monde une robe dorée, arc-en-ciel ou cosmique

Joue avec tes amis pour un bonus. Ta progression est gardée.
```

## Réglages

| Réglage | Valeur | Pourquoi |
|---|---|---|
| Genre | Simulation | proposition, à choisir dans la liste de Roblox |
| Joueurs par serveur | 8 | le monde a huit refuges : un par joueur |
| Appareils | ordinateur, téléphone, tablette | la manette est prévue mais jamais essayée : pas de console pour commencer |
| Allow Mesh / Image APIs | activé | sans lui, les arbres restent simples |
| Avatar | R15 Only (fenêtre Avatar Settings) | les capes sont placées pour lui, et accepter les avatars R6 ferait perdre le [taux U.S. 18+](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate), plus élevé |
| Audience | privé | on n'ouvre qu'après l'essai et l'accord du propriétaire |

**Questionnaire de contenu** : répondre d'après ce que le jeu contient vraiment. Ici : On nourrit des animaux imaginaires pour les apprivoiser. Aucun combat, aucune poursuite, aucun vol entre joueurs.

## Boutique

| Article (affiché en anglais) | Type | Prix | Ce que reçoit le joueur |
|---|---|---|---|
| Pièces x2 (Coins x2) | passe, à vie | 149 R$ | Tout ce que tu gagnes en jouant compte double, pour toujours. Cadeau du jour non compris. |
| Sac géant (Giant backpack) | passe, à vie | 149 R$ | Ton sac porte 2 fois plus de provisions, pour toujours. |
| Ami du monde (World supporter) | passe, à vie | 49 R$ | Traînée comète, cape étoilée et cœur doré près de ton titre. Que du style. |
| Bourse : 40 000 pièces (Pouch: 40,000 coins) | achat répétable | 25 R$ | +40 000 💰, tout de suite. |
| Sacoche : 200 000 pièces (Bag: 200,000 coins) | achat répétable | 99 R$ | +200 000 💰, tout de suite. |
| Coffre : 800 000 pièces (Chest: 800,000 coins) | achat répétable | 299 R$ | +800 000 💰, tout de suite. |
| Élan : gains x2, 15 min (Boost: 2x earnings, 15 min) | achat répétable | 39 R$ | Tes gains x2 pendant 15 minutes de jeu. Le temps s'arrête quand tu pars. |
| Fête pour tout le serveur (Party for the whole server) | achat répétable | 79 R$ | Fusées et gains x2 pour tous les joueurs présents, 10 minutes. |

Ces prix sont des propositions : ils servent à créer les articles, puis se changent sur le Creator Hub (le jeu affiche toujours le prix réel). La boutique reste cachée tant que les articles n'existent pas. Quand la page Roblox et la clé sont prêtes :

```bash
python3 pipeline/opencloud.py relier savane-refuge <lien de la page>
python3 pipeline/opencloud.py boutique --jeu savane-refuge
./mondes/verifier.sh savane-refuge   # reconstruit la place, boutique comprise
```

**Tirage au sort** : la robe d'un animal sauvage, quand il arrive dans un pré, visible de tous avant de le nourrir. Aucun tirage ne se paie en Robux, et le joueur voit ses chances en %. La monnaie du jeu, qui s'achète aussi en Robux, aide à apprivoiser plus vite mais ne change pas ces chances. Lire quand même la règle de Roblox sur les [objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items) avant de répondre au questionnaire.

## Badges

Cinq, comme Roblox en offre par jour et par jeu ; au-delà, chacun coûte 100 Robux. Ils ne font rien gagner : ils se voient sur le profil des joueurs. Sur le Creator Hub, page du jeu, **Badges**, créer ceux-ci en recopiant le nom exact :

| Nom | Description | Quand le joueur le reçoit |
|---|---|---|
| Welcome! | Finish the first steps | 🎓 Finir les premiers pas |
| Animal Friend I | Tame 5 animals | 🥉 Apprivoiser 5 animaux |
| Animal Friend II | Tame 60 animals | 🥈 Apprivoiser 60 animaux |
| Animal Friend III | Tame 500 animals | 🥇 Apprivoiser 500 animaux |
| World Tour | Discover every place | 🗺️ Découvrir tous les lieux |

Images prêtes à envoyer (512 × 512), écrites dans `build/badges/` :

```bash
node mondes/apercu/badges.mjs savane-refuge
```

Puis relier les badges au jeu, d'après leur nom, et reconstruire la place :

```bash
python3 pipeline/opencloud.py badges --jeu savane-refuge
./mondes/verifier.sh savane-refuge
```

Sans badge créé, le jeu marche pareil : il n'en parle pas.

## Images

| Fichier | Taille | |
|---|---|---|
| [Icône](../affiches/savane-refuge-icone.png) | 512 × 512 | maquette |
| [Miniature](../affiches/savane-refuge-miniature.jpg) | 1920 × 1080 | maquette |

Ces images sont dessinées **hors de Roblox**. Elles montrent le cadrage à refaire : la page doit montrer le vrai jeu.

## Avant d'ouvrir au public

- [ ] Le monde a été joué dix minutes dans Roblox Studio, sans ligne rouge dans la fenêtre Output
- [ ] Il a été essayé sur un téléphone
- [ ] Deux ou trois personnes l'ont compris sans explication (Studio, menu File, Invite early testers : jusqu'à 10 amis, sans ouvrir au public)
- [ ] L'icône et la miniature sont des photos du vrai jeu
- [ ] Le questionnaire de contenu est rempli
- [ ] Un achat a été essayé dans Roblox Studio, en commençant par l'article le moins cher
- [ ] Le propriétaire a donné son accord
