# 🗿 Survive The Misty Moor

Fiche écrite par `lune run mondes/fiches`, à ne pas modifier à la main. Le déroulé complet d'une sortie est dans [`JOUR-J.md`](../../JOUR-J.md).

![Maquette de la miniature](../affiches/landes-nuits-miniature.jpg)

## À recopier sur la page Roblox

**Nom**

```text
🗿 Survive The Misty Moor
```

**Description** (anglais, langue de la page)

```text
Yesterday there were nine standing stones. Tonight there are eight.

🔥 Feed the fire before the mist closes in
🗿 Something made of stone is walking on the moor. Stay in the light
🎒 Rescue 4 lost hikers
🛡️ Pick a role: Lumberjack, Medic, Scout or Guard
🔨 Build defenses together and survive the night

Play with friends for a bonus. Your progress is saved.
```

**Description en français** (à ajouter dans les traductions du jeu)

```text
Hier, il y avait neuf pierres debout. Ce soir, il y en a huit.

🔥 Nourris le feu avant que la brume se referme
🗿 Quelque chose en pierre marche sur la lande. Reste dans la lumière
🎒 Sauve 4 randonneurs perdus
🛡️ Choisis un rôle : Bûcheron, Soigneur, Éclaireur ou Gardien
🔨 Construisez des défenses ensemble et survivez à la nuit

Joue avec tes amis pour un bonus. Ta progression est gardée.
```

## Réglages

| Réglage | Valeur | Pourquoi |
|---|---|---|
| Genre | Survival | proposition, à choisir dans la liste de Roblox |
| Joueurs par serveur | 8 | un petit groupe qui s'entraide ; au-delà, le feu devient trop facile à nourrir |
| Appareils | ordinateur, téléphone, tablette | la manette est prévue mais jamais essayée : pas de console pour commencer |
| Allow Mesh / Image APIs | activé | sans lui, les arbres restent simples |
| Avatar | R15 Only (fenêtre Avatar Settings) | les capes sont placées pour lui, et accepter les avatars R6 ferait perdre le [taux U.S. 18+](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate), plus élevé |
| Audience | privé | on n'ouvre qu'après l'essai et l'accord du propriétaire |

**Questionnaire de contenu** : répondre d'après ce que le jeu contient vraiment. Ici : Ambiance sombre. Une créature imaginaire (un géant de pierre) poursuit les joueurs la nuit et peut les mettre à terre. Peur légère, pas de sang, pas d'arme à feu. À déclarer dans la partie « peur » du questionnaire.

## Boutique

| Article (affiché en anglais) | Type | Prix | Ce que reçoit le joueur |
|---|---|---|---|
| Ami du monde (World supporter) | passe, à vie | 49 R$ | Traînée comète, cape étoilée et cœur doré près de ton titre. Que du style. |
| Grand feu d'artifice (Fireworks show) | achat répétable | 49 R$ | Une minute de fusées que tout le serveur voit. Que du style. |

Ces prix sont des propositions : ils servent à créer les articles, puis se changent sur le Creator Hub (le jeu affiche toujours le prix réel). La boutique reste cachée tant que les articles n'existent pas. Quand la page Roblox et la clé sont prêtes :

```bash
python3 pipeline/opencloud.py relier landes-nuits <lien de la page>
python3 pipeline/opencloud.py boutique --jeu landes-nuits
./mondes/verifier.sh landes-nuits   # reconstruit la place, boutique comprise
```

**Tirage au sort** : aucun. Tout ce que le joueur reçoit est annoncé d'avance.

## Badges

Cinq, comme Roblox en offre par jour et par jeu ; au-delà, chacun coûte 100 Robux. Ils ne font rien gagner : ils se voient sur le profil des joueurs. Sur le Creator Hub, page du jeu, **Badges**, créer ceux-ci en recopiant le nom exact :

| Nom | Description | Quand le joueur le reçoit |
|---|---|---|
| Welcome! | Finish the first steps | 🎓 Finir les premiers pas |
| Survivor I | Survive 3 nights | 🥉 Survivre à 3 nuits |
| Survivor II | Survive 25 nights | 🥈 Survivre à 25 nuits |
| Survivor III | Survive 99 nights | 🥇 Survivre à 99 nuits |
| World Tour | Discover every place | 🗺️ Découvrir tous les lieux |

Images prêtes à envoyer (512 × 512), écrites dans `build/badges/` :

```bash
node mondes/apercu/badges.mjs landes-nuits
```

Puis relier les badges au jeu, d'après leur nom, et reconstruire la place :

```bash
python3 pipeline/opencloud.py badges --jeu landes-nuits
./mondes/verifier.sh landes-nuits
```

Sans badge créé, le jeu marche pareil : il n'en parle pas.

## Images

| Fichier | Taille | |
|---|---|---|
| [Icône](../affiches/landes-nuits-icone.png) | 512 × 512 | maquette |
| [Miniature](../affiches/landes-nuits-miniature.jpg) | 1920 × 1080 | maquette |

Ces images sont dessinées **hors de Roblox**. Elles montrent le cadrage à refaire : la page doit montrer le vrai jeu.

## Avant d'ouvrir au public

- [ ] Le monde a été joué dix minutes dans Roblox Studio, sans ligne rouge dans la fenêtre Output
- [ ] Il a été essayé sur un téléphone
- [ ] Deux ou trois personnes l'ont compris sans explication (Studio, menu File, Invite early testers : jusqu'à 10 amis, sans ouvrir au public)
- [ ] L'icône et la miniature sont des photos du vrai jeu
- [ ] Le questionnaire de contenu est rempli
- [ ] Un achat a été essayé dans Roblox Studio, en commençant par l'article le moins cher
- [ ] Le propriétaire a donné son accord
