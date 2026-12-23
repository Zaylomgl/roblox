# 🏔️ Fjords Of The North

Fiche écrite par `lune run mondes/fiches`, à ne pas modifier à la main. Le déroulé complet d'une sortie est dans [`JOUR-J.md`](../../JOUR-J.md).

![Maquette de la miniature](../affiches/fjord-miniature.jpg)

## À recopier sur la page Roblox

**Nom**

```text
🏔️ Fjords Of The North
```

**Description** (anglais, langue de la page)

```text
Snowy peaks, deep water and a wooden church in the mist. The North is yours to explore.

🗺️ Discover 10 places
💎 Find 30 hidden shards
🐎 Ride a horse, glide, sail and take zip lines
🏁 Race your friends
📸 Take photos at sunrise, in the fog or under the stars

Play with friends for a bonus. Your progress is saved.
```

**Description en français** (à ajouter dans les traductions du jeu)

```text
Des sommets enneigés, une eau profonde, une église en bois dans la brume. Le Nord est à toi.

🗺️ Découvre 10 lieux
💎 Trouve 30 éclats cachés
🐎 Monte à cheval, plane, navigue, prends les tyroliennes
🏁 Fais la course avec tes amis
📸 Prends des photos à l'aube, dans la brume ou sous les étoiles

Joue avec tes amis pour un bonus. Ta progression est gardée.
```

## Réglages

| Réglage | Valeur | Pourquoi |
|---|---|---|
| Genre | Adventure | proposition, à choisir dans la liste de Roblox |
| Joueurs par serveur | 12 | le monde est immense : assez de monde pour se croiser, assez peu pour rester fluide |
| Appareils | ordinateur, téléphone, tablette | la manette est prévue mais jamais essayée : pas de console pour commencer |
| Allow Mesh / Image APIs | activé | sans lui, les arbres restent simples |
| Avatar | R15 Only (fenêtre Avatar Settings) | les capes sont placées pour lui, et accepter les avatars R6 ferait perdre le [taux U.S. 18+](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate), plus élevé |
| Audience | privé | on n'ouvre qu'après l'essai et l'accord du propriétaire |

**Questionnaire de contenu** : répondre d'après ce que le jeu contient vraiment. Ici : Exploration paisible, animaux, courses amicales. Aucun combat.

## Boutique

| Article (affiché en anglais) | Type | Prix | Ce que reçoit le joueur |
|---|---|---|---|
| Éclats x2 (Shards x2) | passe, à vie | 149 R$ | Tout ce que tu gagnes en jouant compte double, pour toujours. Cadeau du jour non compris. |
| Selle de course (Racing saddle) | passe, à vie | 99 R$ | Ta monture galope 25 % plus vite, pour toujours. |
| Ami du monde (World supporter) | passe, à vie | 49 R$ | Traînée comète, cape étoilée et cœur doré près de ton titre. Que du style. |
| Bourse : 200 éclats (Pouch: 200 shards) | achat répétable | 25 R$ | +200 💠, tout de suite. |
| Sacoche : 1 000 éclats (Bag: 1,000 shards) | achat répétable | 99 R$ | +1 000 💠, tout de suite. |
| Coffre : 4 000 éclats (Chest: 4,000 shards) | achat répétable | 299 R$ | +4 000 💠, tout de suite. |
| Élan : gains x2, 15 min (Boost: 2x earnings, 15 min) | achat répétable | 39 R$ | Tes gains x2 pendant 15 minutes de jeu. Le temps s'arrête quand tu pars. |
| Fête pour tout le serveur (Party for the whole server) | achat répétable | 79 R$ | Fusées et gains x2 pour tous les joueurs présents, 10 minutes. |

Ces prix sont des propositions : ils servent à créer les articles, puis se changent sur le Creator Hub (le jeu affiche toujours le prix réel). La boutique reste cachée tant que les articles n'existent pas. Quand la page Roblox et la clé sont prêtes :

```bash
python3 pipeline/opencloud.py relier fjord <lien de la page>
python3 pipeline/opencloud.py boutique --jeu fjord
./mondes/verifier.sh fjord   # reconstruit la place, boutique comprise
```

**Tirage au sort** : aucun. Tout ce que le joueur reçoit est annoncé d'avance.

## Badges

Cinq, comme Roblox en offre par jour et par jeu ; au-delà, chacun coûte 100 Robux. Ils ne font rien gagner : ils se voient sur le profil des joueurs. Sur le Creator Hub, page du jeu, **Badges**, créer ceux-ci en recopiant le nom exact :

| Nom | Description | Quand le joueur le reçoit |
|---|---|---|
| Welcome! | Finish the first steps | 🎓 Finir les premiers pas |
| Like a Bird I | Glide 60 seconds | 🥉 Planer 60 secondes |
| Like a Bird II | Glide 600 seconds | 🥈 Planer 600 secondes |
| Like a Bird III | Glide 3600 seconds | 🥇 Planer 3600 secondes |
| World Tour | Discover every place | 🗺️ Découvrir tous les lieux |

Images prêtes à envoyer (512 × 512), écrites dans `build/badges/` :

```bash
node mondes/apercu/badges.mjs fjord
```

Puis relier les badges au jeu, d'après leur nom, et reconstruire la place :

```bash
python3 pipeline/opencloud.py badges --jeu fjord
./mondes/verifier.sh fjord
```

Sans badge créé, le jeu marche pareil : il n'en parle pas.

## Images

| Fichier | Taille | |
|---|---|---|
| [Icône](../affiches/fjord-icone.png) | 512 × 512 | maquette |
| [Miniature](../affiches/fjord-miniature.jpg) | 1920 × 1080 | maquette |

Ces images sont dessinées **hors de Roblox**. Elles montrent le cadrage à refaire : la page doit montrer le vrai jeu.

## Avant d'ouvrir au public

- [ ] Le monde a été joué dix minutes dans Roblox Studio, sans ligne rouge dans la fenêtre Output
- [ ] Il a été essayé sur un téléphone
- [ ] Deux ou trois personnes l'ont compris sans explication (Studio, menu File, Invite early testers : jusqu'à 10 amis, sans ouvrir au public)
- [ ] L'icône et la miniature sont des photos du vrai jeu
- [ ] Le questionnaire de contenu est rempli
- [ ] Un achat a été essayé dans Roblox Studio, en commençant par l'article le moins cher
- [ ] Le propriétaire a donné son accord
