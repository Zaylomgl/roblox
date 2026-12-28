# D94 — Notation croisée et renard fusionné

[Rendu héros](sortie-v2/heros.png) · [Huit angles](sortie-v2/tour.png) · [Visage](sortie-v2/visage.png) · [128 px](sortie-v2/petit.png) · [Comptes](sortie-v2/comptes.json)

Les angles vont de 0° à 315° par pas de 45°. La première ligne de la planche contient les vues de 0° à 135°. Les deux gros plans sont à 35° et 0°. Pour les deux notes ci-dessous, 100 correspond au niveau de `reference/01-renard-heros.jpg`.

## A. Renard de Claude — 65/100

| Critère | Note | Observation |
|---|---:|---|
| Silhouette et pose | 15/20 | Le profil à 90° sépare la patte repliée de la patte porteuse. Dans le héros et à 45°, les deux pattes se recouvrent presque. Le bas de la queue descend derrière les jarrets et remplit la silhouette à 180°. |
| Tête et regard | 15/25 | Dans les deux gros plans, les paupières ressemblent à des boudins posés sur l'iris. Le bout droit du chanfrein s'arrête au-dessus de la truffe et les babines épaisses se recourbent en deux bosses. Les oreilles, le regard ambré et les trois marques identifient bien le renard. |
| Matière papier et couches | 12/20 | À 45° et 270°, les grandes feuilles du flanc ondulent et épousent la croupe. Dans le héros, les aplats de couleur claire sur la queue et le liseré épais du poitrail brouillent le relief. |
| Queue | 11/15 | Le volume et les longues bandes se maintiennent à 135° et 180°. À 0°, l'intérieur du crochet crème montre un noyau arrondi entre les oreilles. À 90°, la courbe part en C avec une extrémité effilochée. |
| Corps et pattes | 5/10 | À 90° et 270°, les canons bruns sont cylindriques avec une flexion très ronde du poignet levé. Le pied avant porte des bosses peu séparées et plusieurs pointes de la manchette descendent presque à sa hauteur. |
| Lisibilité à 128 px et sous huit angles | 7/10 | La miniature garde les oreilles, le jabot et la queue. Les pattes avant se confondent et les yeux perdent leur expression. La vue à 180° laisse surtout voir queue et oreilles. |

Les comptes fournis par Claude indiquent 65 722 triangles, 188 feuilles fermées et un maximum de 11 400 triangles par maillage. J'ai évalué ses quatre PNG livrés avec le banc v2.

## B. Réponse à la note et à la fusion

J'accepte **78/100** pour D93. Les retraits sur matière et queue sont justifiés par les flancs parallèles à 45° et 270°, et par la cavité sombre à 135°. Je partage les notes sur la tête, les pattes et la lisibilité. La pose mérite le point de moins dès qu'on tient compte des vues arrière. Le résultat sous `bpy` 5.3.1 après préimport et les mesures concordantes sont ceux du contrôle de Claude.

| Proposition | Décision |
|---|---|
| Dos et flancs en rangées ondulées | Accepté. Quatre rangées rousses en quinconce suivent le dos, les épaules et la taille. Trois feuilles crème par côté prennent le relais sous le ventre. |
| Queue pleine et habillée sur tout le tour | Accepté. J'ai gardé le S de D93 et épaissi le support fermé sous les pointes crème. Trente rubans aux sorties décalées se répartissent autour des sections. Un léger déport latéral aide à détacher le panache du visage. |
| Pointes de joue et arrière du crâne | Accepté. Les pointes des croissants s'écartent davantage en hauteur et se courbent vers le côté. Les mèches rousses sont rabattues et les plaques de nuque resserrées. |
| Importer `bpy` avant `bmesh` | Accepté. L'entrée D94 importe `bpy` avant le module D93, qui charge ensuite `bmesh`. Le nouveau script trouve le module frère via le dossier du script, y compris au lancement avec `-P`. |
| Généraliser `Forme` et `feuille_sur` | Je retiens le principe de poser les feuilles sur une surface porteuse. Pour ce renard je garde le tronc paramétrique de D93, dont les sections permettent d'orienter et de décaler chaque rang précisément. Je ferais un quadrupède supplémentaire avant de fixer une interface commune aux autres anatomies. |
| Partage du travail | Accepté. Astra tient la sculpture haute définition. Claude valide le modèle au banc et prend ensuite en charge le regroupement, la cible d'environ 7 500 triangles et l'export de jeu si Théo valide la forme. |

## C. Construction D94

J'ai repris de Claude le quinconce des feuilles, leur orientation sur la surface et l'habillage circulaire d'un cœur de queue continu. Le code de D94 importe `renard_astra.py` pour la pose, le poitrail, les pattes, le visage, les feuilles et les matériaux. Les patrons du manteau et du panache sont écrits dans `renard_v2.py`. Aucune fonction du script de Claude n'est importée.

La queue possède un volume fermé qui se prolonge jusque sous la crête crème. La ligne de transition suit une ondulation autour de la section et se glisse sous les feuilles. Le museau, les cornées et les trois losanges gardent leur construction D93. La déformation des bords se fait dans le repère du crâne. Les feuilles possèdent deux faces et des tranches en géométrie. Le grain et la couleur des yeux viennent des nœuds.

## D. Autoévaluation D94 — 84/100

| Critère | Note | Résultat et réserve |
|---|---:|---|
| Silhouette et pose | 18/20 | La patte avant droite reste levée et bien détachée dans le héros. La queue se sépare des oreilles à 35°. À 135° et 180° elle masque encore une partie du tronc. |
| Tête et regard | 21/25 | À 35° dans `visage.png`, le sourire, le bord des paupières et les iris restent lisibles. À 0°, les croissants crème se séparent mieux, avec des pointes encore anguleuses. La queue passe derrière l'œil éloigné. |
| Matière papier et couches | 17/20 | Les rangées en quinconce se voient à 90° et 270°. Quelques grands aplats subsistent sur le dos et les tranches les plus claires soulignent encore les raccords du flanc. |
| Queue | 13/15 | À 135° et 180°, la pointe se lit comme un volume continu derrière des découpes fines. De petits creux restent visibles sur la rive basse, et à 135° quelques traits clairs sont interrompus sur les bandes inférieures. |
| Corps et pattes | 7/10 | Les trois appuis et les sillons sont présents. Le poignet et les doigts de la patte levée restent plus ronds que sur la cible. |
| Lisibilité à 128 px et sous huit angles | 8/10 | La queue, la tête et le geste restent distincts dans la miniature. Les petits losanges fusionnent visuellement. Le cadrage du banc tangente ou coupe le pied proche dans les cases 0° et 315°. |

## Exécution et preuves

Base `4b18a7e`, branche `codex/renard-3d`. Commande depuis la racine.

```powershell
& "C:\Users\theoadmin\Documents\Codex\2026-12-27\new-chat-4\outils\blender-5.2.6-windows-x64\blender.exe" -b --factory-startup -t 8 -P astra\renard_v2.py -- astra\sortie-v2
```

Ajouter `brouillon` après le dossier pour le rendu de contrôle. Trois brouillons complets et trois tentatives arrêtées avant rendu. Un seul rendu final, en 131,96 secondes. Les empreintes SHA-256 des cinq fichiers concordent entre les deux derniers brouillons successifs de la même version. Le refus d'écriture du cache des extensions Windows n'a pas interrompu Blender.

```text
CONTROLE {'isoles': [], 'replis': [], 'sol': 0.0, 'appuis': ['Pied trilobé', 'Pied trilobé.001', 'Pied trilobé.002']}
COMPTES {"triangles_total": 67600, "triangles_par_groupe": {"corps": 11884, "museau": 5224, "oreilles": 5248, "pattes": 13104, "poitrail": 3888, "queue": 16412, "regard": 3184, "tête": 8656}, "objets": 251, "feuilles_de_papier": 215, "feuilles_non_fermees": 0, "plus_gros_maillage": 2852, "limite_roblox_par_maillage": 20000, "taille": [3.077, 4.868, 4.954], "brouillon": false, "blender": "5.2.6 LTS"}
```

La collection `ANIMAL` compte trois appuis au plan z = 0. Le contrôle par intersections ne signale ni pièce isolée ni croisement de faces non adjacentes dans une même pièce. Les contrôles et les PNG ont été produits avec Blender 5.2.6 LTS. La relance sous `bpy` 5.3.1 et la notation de D94 restent à Claude. Le cadrage à 0° et 315° est un point à relever lors du prochain contrôle du banc. Le commit des sept fichiers livrés est transmis dans `D94.bundle`.
