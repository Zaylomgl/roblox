# La fabrique de mondes

Elle écrit un monde ouvert complet : relief, forêts, lieux, sentiers, histoire, textes, boutique,
photos, page Roblox. Rien n'est tiré au hasard sans contrôle : elle compose une douzaine de mondes,
note leur beauté, garde le meilleur, puis le teste comme un monde écrit à la main.

Aujourd'hui : **8 paysages, 7 modes de jeu, 37 mélanges possibles**, et une infinité de graines.

| | exploration | œufs à voler | pêche | mine et forge | nuits à survivre | jardin | refuge |
|---|---|---|---|---|---|---|---|
| Grand Nord (`boreal`) | ✔ | 🐧 pingouins | ✔ | ✔ | 🐺 loup de glace | | 🐟 poissons |
| Cerisiers (`cerisiers`) | ✔ | | ✔ | | 🦊 renarde | 🌸 pétales |  |
| Karst (`karst`) | ✔ | 🐉 dragons | ✔ | ✔ | | |  |
| Landes (`landes`) | ✔ | 🦅 griffons | ✔ | | 🗿 géant de pierre | |  |
| Lavande (`lavande`) | ✔ | 🦢 oies | | | | 🌻 tournesols |  |
| Oasis (`oasis`) | ✔ | 🔥 phénix | | ✔ | | | 🍇 raisin |
| Pastel (`pastel`) | ✔ | 🦄 licornes | ✔ | ✔ | | 🍭 bonbons | 🍪 biscuits |
| Savane (`savane`) | ✔ | 🐦 autruches | | ✔ | 🦁 lion | 🥭 fruits du soleil | 🍉 pastèque |

![Les créatures de la fabrique, dessinées hors de Roblox](../apercus/bestiaire.jpg)

## Fabriquer un monde

```bash
./mondes/nouveau-monde.sh
```

La commande enchaîne le choix, la composition, les tests, la construction de la place, les images
et la page Roblox. Compter quelques minutes. Un monde refusé est refait avec d'autres graines, trois
essais au plus. Rien n'est publié.

| Option | Effet |
|---|---|
| `--mode=peche --paysage=karst` | impose le mélange (liste : `lune run mondes/fabriquer --liste`) |
| `--nombre=3` | trois mondes à la suite |
| `--photo` | relit d'abord les classements Roblox |
| `--nom=karst-mine` | refait ce monde-là avec d'autres graines : même idée, même paysage, même titre. L'ancien revient si les essais échouent ou si on arrête |
| `--sans-images` | sans Node ni Chromium |

Sur GitHub, le travail **« Mondes — nouveau monde »** fait la même chose chaque jeudi, ou à la demande
(onglet Actions → Run workflow), et ouvre une pull request avec les images. Il s'arrête tout seul
quand trois mondes attendent un avis, et ne refait pas un monde en attente ou refusé. Il lui faut un
réglage GitHub : voir [`BESOINS.md`](../../BESOINS.md), partie 4.

## Ce que chaque monde laisse

| Fichier | Contenu |
|---|---|
| `definitions/<nom>.luau` | Le monde entier, lisible, sans dépendre de la fabrique : il se retouche à la main. La commande qui le refait à l'identique est écrite en tête, et un test le vérifie |
| `lancement/<nom>.md` | Textes, réglages et boutique à recopier sur la page Roblox |
| `affiches/<nom>-*`, `apercus/<nom>.jpg` | Icône, miniature et quatre vues, dessinées hors de Roblox |
| `build/<nom>.rbxl` | La place à ouvrir dans Roblox Studio (non versionnée) |

Un monde retouché à la main ne se régénère plus : retirer alors la ligne de commande de son en-tête. La
fabrique refuse ensuite de le refaire.

## Comment le prochain monde est choisi

1. **La demande** ([`demande.luau`](demande.luau)). Dans les classements Roblox enregistrés
   (`recherche/donnees/`), elle compte les jeux « En pleine ascension » dont le nom contient un mot
   du mode. Ce chiffre dit où des jeux récents percent en ce moment ; il ne promet ni joueurs ni
   revenus. Chaque mode reçoit une part de la série : 7 % au moins, 40 % au plus.
2. **La variété** ([`choisir.luau`](choisir.luau)). Jamais deux fois le même mélange tant qu'il en reste
   un neuf, pas deux fois de suite le même mode tant qu'un autre a des mélanges neufs, et un paysage
   qu'on n'a pas vu récemment.
   Roblox montre moins les expériences dont l'image, le titre, la description ou la place ressemblent
   trop à d'autres ([annonce](https://devforum.roblox.com/t/improving-user-experience-by-reducing-exposure-of-low-quality-content/3299107)).

## Comment la beauté est jugée

Deux juges, avant et après le dessin.

**Avant**, [`cadrage.luau`](cadrage.luau) essaie des centaines de points de vue sur le relief et note chacun :
un sujet (village, temple…), de l'eau, un horizon découpé, de la profondeur, et rien devant
l'objectif. La fosse d'une mine compte comme un lac ; un clocher coupé par le haut de l'image ou un
contre-jour font baisser la note. Un monde sans belle photo est refusé. Pour l'affiche, les
personnages doivent en plus tenir debout, hors des arbres, dans l'image, et au soleil quand c'est
possible.

**Après**, [`beaute.mjs`](../apercu/beaute.mjs) mesure les six images dessinées :

| Mesure | De jour | De nuit | Ce qu'elle refuse |
|---|---|---|---|
| Clarté moyenne | 0,20 à 0,88 | 0,09 à 0,70 | image noire ou brûlée |
| Contraste | 0,25 au moins | 0,22 au moins | image plate |
| Couleur (Hasler et Süsstrunk) | 0,05 au moins | 0,05 au moins | image grise |
| Plus grand aplat, hors du ciel | 0,60 au plus | 0,60 au plus | un mur ou un plafond devant l'objectif |

Ces seuils ont été réglés sur les 60 images des dix mondes d'origine, toutes acceptées, et sur des
cadrages ratés : sous un pont (clarté 0,11, aplat 0,78), sur un toit d'île (aplat 0,83). Ils écartent
ce qui est raté ; ils ne remplacent pas un regard.

[`comparer.mjs`](../apercu/comparer.mjs) complète ce contrôle : il montre l'avant, l'après et ce qui a bougé, et range les
vues de tous les mondes par part « vide » (sans aucun détail hors du ciel). Une vue de mer calme est vide sans être
laide : c'est une liste d'endroits à regarder, pas une note de beauté.

Pour un monde écrit à la main ou retouché, `lune run mondes/cadrer <nom>` propose quatre photos. À
relancer quand son relief change : un arbre a pu pousser devant l'objectif. Son affiche se règle dans
[`apercu/affiche.luau`](../apercu/affiche.luau).

## Les fichiers

| Fichier | Rôle |
|---|---|
| `composer.luau` | Assemble un monde à partir d'un paysage, d'un mode et d'une graine, et le contrôle |
| `reliefs.luau`, `sol.luau` | Formes du terrain et matériaux, écrits en toutes lettres dans la définition |
| `carte.luau` | Cherche où poser les lieux et par où passent les sentiers |
| `cadrage.luau` | Choisit et note les photos |
| `modes/` | Un fichier par mode de jeu : taille, lieux, relief, affiche. Prix et durées sont lus dans le monde écrit à la main du même mode (`dinos`, `mine`, `peche`), ou écrits là (`jardin`, `refuge`) : l'équilibrer une fois suffit |
| `biomes/` | Un fichier par paysage : couleurs, arbres, lumière, titres, histoire |
| `contenus/` | Ce qu'un mode raconte dans chaque paysage : créatures, poissons, minerais, textes |
| `choisir.luau`, `demande.luau` | Le prochain monde |
| `ecrire.luau`, `tirage.luau`, `lumiere.luau` | Écriture du fichier, hasard reproductible, ciels |

## L'agrandir

**Un mélange de plus** (par exemple la pêche dans la savane) : ajouter `savane = { … }` dans
`contenus/peche.luau`. L'en-tête du fichier explique chaque champ. C'est tout : le mélange entre dans
la liste.

**Un paysage de plus** : copier le `biomes/*.luau` le plus proche et le changer. Il va aussitôt en
exploration ; les autres modes attendent leur contenu. L'ajouter à la liste de
`.github/workflows/mondes.yml` (un test le rappelle).

| Champ d'un paysage | Rôle |
|---|---|
| `titres`, `accroche`, `emoji`, `couleursTitre` | Titres anglais, première phrase de la page (français puis anglais), couleurs du titre |
| `reliefs` | Formes de terrain qui lui vont ([`reliefs.luau`](reliefs.luau)) |
| `sol` | Matériaux Roblox par endroit : `rive`, `herbe`, `talus`, `roche` (masse, bancs, veines), `eboulis` ; et trois nombres facultatifs : `haute` (haut des plages), `raide` (pente où la roche apparaît), `neige` (altitude où elle commence) |
| `solLieu`, `solChemin`, `sousSol`, `couleurs` | Sol des villages et des sentiers, roche profonde, et la couleur de chaque matériau dans ce monde |
| `densite`, `mailleArbres`, `foret`, `especes`, `nature` | Forêts, arbres, herbes et fleurs |
| `eau`, `lumieres`, `climat`, `aurore` | Mer, ciels possibles, météo, aurores boréales |
| `style`, `moulin`, `robe`, `plume` | Couleurs des maisons, moulin, cheval, oiseaux de passage |
| `noms` | Les monuments que ce paysage peut avoir, et leurs noms |
| `faune`, `plantes`, `prenoms`, `recit` | Animaux, cueillette, habitants, histoire en cinq chapitres |

**Une créature de plus** se dessine deux fois, sous le même nom et à la même taille : en pièces simples
dans `lib/creatures.luau` (ce que le serveur connaît, et le secours si l'appareil refuse les modèles
3D), puis en peau lisse dans `moteur/Bestiaire.luau`. Le nom d'un membre dit comment il bouge : `patteG`,
`tete`, `queue`, `aileD`, `bras`. Ce qui brille (yeux, flammes) est un membre à part, avec sa couleur dans
`lueur`. Le test `lune run pipeline/test mondes ménagerie` contrôle les deux dessins.

**Un jardin de plus** : dix plantes dans `contenus/jardin.luau`, chacune avec une des sept silhouettes de
`moteur/Cultures.luau` (fleur, racine, buisson, courge, épi, arbuste, cristal). Prix, durées et valeurs sont
les mêmes partout, dans `modes/jardin.luau`.

**Un refuge de plus** : dans `contenus/refuge.luau`, la nourriture à lancer, cinq prés et une espèce par pré, du plus
commun au plus rare. Le paysage doit déjà avoir ses œufs (`contenus/oeufs.luau`) : la vallée, ses sols et ses arbres
en viennent. Ce que demande et rapporte chaque rang est dans `modes/refuge.luau`.

**Un mode de plus** demande d'abord ses règles dans `moteur/Modes/`, puis un `modes/<mode>.luau`.

Après tout ajout : `lune run pipeline/test composition`, puis fabriquer un monde et **regarder ses images**.
Un changement de recette qui modifie les mondes à graine égale se note dans `fabrique.version`
(`composer.luau`) : la commande en tête d'une définition plus ancienne ne redonne alors plus le même monde.
Chaque texte existe en français et en anglais ; un test refuse les pages trop longues et les mots
interdits.

## Ce qui n'est pas vérifié

Quelques-uns de ces mondes ont été essayés dans le vrai Roblox (voir `PROGRESS.md`) ; les refuges, pas encore. Les images sont dessinées hors de Roblox :
là-bas, les textures et la lumière seront différentes.
