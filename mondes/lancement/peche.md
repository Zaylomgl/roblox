# 🎣 Lagoon Fishing Tales

Fiche écrite par `lune run mondes/fiches`, à ne pas modifier à la main. Le déroulé complet d'une sortie est dans [`JOUR-J.md`](../../JOUR-J.md).

![Maquette de la miniature](../affiches/peche-miniature.jpg)

## À recopier sur la page Roblox

**Nom**

```text
🎣 Lagoon Fishing Tales
```

**Description** (anglais, langue de la page)

```text
Cast your line. Wait for the bite. Pull!

🎣 Catch 25 species in 5 different waters
🐳 Chase the legendary ones: Coral King, Crystal Whale, Leviathan
🐠 Show off your catches in the aquarium
🐙 Face the sea monster together
⛵ Sail from island to island

Play with friends for a bonus. Your progress is saved.
```

**Description en français** (à ajouter dans les traductions du jeu)

```text
Lance ta ligne. Attends la touche. Ferre !

🎣 Attrape 25 espèces dans 5 eaux différentes
🐳 Traque les légendaires : Roi Corail, Baleine de cristal, Léviathan
🐠 Expose tes plus belles prises dans l'aquarium
🐙 Affrontez ensemble le monstre marin
⛵ Navigue d'île en île

Joue avec tes amis pour un bonus. Ta progression est gardée.
```

## Réglages

| Réglage | Valeur | Pourquoi |
|---|---|---|
| Genre | Simulation | proposition, à choisir dans la liste de Roblox |
| Joueurs par serveur | 12 | les pontons et le monstre marin se partagent bien à une dizaine |
| Appareils | ordinateur, téléphone, tablette | la manette est prévue mais jamais essayée : pas de console pour commencer |
| Allow Mesh / Image APIs | activé | sans lui, les arbres restent simples |
| Avatar | R15 Only (fenêtre Avatar Settings) | les capes sont placées pour lui, et accepter les avatars R6 ferait perdre le [taux U.S. 18+](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate), plus élevé |
| Audience | privé | on n'ouvre qu'après l'essai et l'accord du propriétaire |

**Questionnaire de contenu** : répondre d'après ce que le jeu contient vraiment. Ici : Pêche et navigation. Un monstre marin de dessin animé se combat à plusieurs, sans sang.

## Boutique

| Article (affiché en anglais) | Type | Prix | Ce que reçoit le joueur |
|---|---|---|---|
| Perles x2 (Pearls x2) | passe, à vie | 149 R$ | Tout ce que tu gagnes en jouant compte double, pour toujours. Cadeau du jour non compris. |
| Panier géant (Giant basket) | passe, à vie | 149 R$ | Ton panier porte 2 fois plus de poissons, pour toujours. |
| Ami du monde (World supporter) | passe, à vie | 49 R$ | Traînée comète, cape étoilée et cœur doré près de ton titre. Que du style. |
| Élan : gains x2, 15 min (Boost: 2x earnings, 15 min) | achat répétable | 39 R$ | Tes gains x2 pendant 15 minutes de jeu. Le temps s'arrête quand tu pars. |
| Fête pour tout le serveur (Party for the whole server) | achat répétable | 79 R$ | Fusées et gains x2 pour tous les joueurs présents, 10 minutes. |

Ces prix sont des propositions : ils servent à créer les articles, puis se changent sur le Creator Hub (le jeu affiche toujours le prix réel). La boutique reste cachée tant que les articles n'existent pas. Quand la page Roblox et la clé sont prêtes :

```bash
python3 pipeline/opencloud.py relier peche <lien de la page>
python3 pipeline/opencloud.py boutique --jeu peche
./mondes/verifier.sh peche   # reconstruit la place, boutique comprise
```

**Tirage au sort** : l'espèce et la rareté de chaque prise. Aucun tirage ne se paie en Robux, et le joueur voit ses chances en %. La monnaie du jeu améliore ces chances (niveau de la canne) : dans ce monde, elle ne s'achète donc pas en Robux. Lire quand même la règle de Roblox sur les [objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items) avant de répondre au questionnaire.

## Badges

Cinq, comme Roblox en offre par jour et par jeu ; au-delà, chacun coûte 100 Robux. Ils ne font rien gagner : ils se voient sur le profil des joueurs. Sur le Creator Hub, page du jeu, **Badges**, créer ceux-ci en recopiant le nom exact :

| Nom | Description | Quand le joueur le reçoit |
|---|---|---|
| Welcome! | Finish the first steps | 🎓 Finir les premiers pas |
| Angler I | Catch 25 fish | 🥉 Pêcher 25 poissons |
| Angler II | Catch 300 fish | 🥈 Pêcher 300 poissons |
| Angler III | Catch 2000 fish | 🥇 Pêcher 2000 poissons |
| World Tour | Discover every place | 🗺️ Découvrir tous les lieux |

Images prêtes à envoyer (512 × 512), écrites dans `build/badges/` :

```bash
node mondes/apercu/badges.mjs peche
```

Puis relier les badges au jeu, d'après leur nom, et reconstruire la place :

```bash
python3 pipeline/opencloud.py badges --jeu peche
./mondes/verifier.sh peche
```

Sans badge créé, le jeu marche pareil : il n'en parle pas.

## Images

| Fichier | Taille | |
|---|---|---|
| [Icône](../affiches/peche-icone.png) | 512 × 512 | maquette |
| [Miniature](../affiches/peche-miniature.jpg) | 1920 × 1080 | maquette |

Ces images sont dessinées **hors de Roblox**. Elles montrent le cadrage à refaire : la page doit montrer le vrai jeu.

## Avant d'ouvrir au public

- [ ] Le monde a été joué dix minutes dans Roblox Studio, sans ligne rouge dans la fenêtre Output
- [ ] Il a été essayé sur un téléphone
- [ ] Deux ou trois personnes l'ont compris sans explication (Studio, menu File, Invite early testers : jusqu'à 10 amis, sans ouvrir au public)
- [ ] L'icône et la miniature sont des photos du vrai jeu
- [ ] Le questionnaire de contenu est rempli
- [ ] Un achat a été essayé dans Roblox Studio, en commençant par l'article le moins cher
- [ ] Le propriétaire a donné son accord
