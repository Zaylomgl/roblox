# D102 — Sunbloom Kirin

[HD](sortie-kirin/heros.png) · [Jeu](sortie-kirin-jeu/heros.png) · [Huit angles HD](sortie-kirin/tour.png) · [Huit angles jeu](sortie-kirin-jeu/tour.png) · [Script](kirin.py)

## Construction

Le garrot du patron est à environ 3,2 unités, contre environ 2,55 pour le tronc du renard D94, soit un rapport de 1,25. Mesures approximatives sur les sections des corps dans les scripts. Les bois montent jusqu'à 6,30 unités dans les comptes du banc. Le Kirin prend sa silhouette dans la hauteur de l'encolure, les bois et les boucles de la queue. Les images du banc cadrent chaque animal séparément.

Les volumes et les patrons viennent du dessin du Sunbloom Kirin et des principes de la bible D92. J'importe de D93 l'interpolation, les maillages fermés et le constructeur de feuilles. Je rétablis le matériau D93 après construction. Les noms `Crinière`, `Jabot`, `Écaille de selle`, `Feuille de queue`, `Pétale` et les autres familles sont stables. La crinière et la queue emploient des sections à six ou huit sommets. La largeur intérieure se resserre dans les courbes et le contrôle de maillage guide le resserrement de quelques sections en jeu. Les sections de la queue sont plus rapprochées dans les boucles en jeu, à nombre de triangles constant.

La table `FEUILLES` change les segments par famille et les patrons identifient les découpes secondaires à omettre. Les fleurs, les petites feuilles des bois et les ornements des jambes fournissent une grande partie de l'économie. Les deux cornées suivent des anneaux fermés concentriques. Iris, pupille et cerne sont affectés aux faces de la cornée. En jeu, chaque face utilise un aplat et fournit sa couleur en attribut de coins `Col` pour le futur regroupement. Le grain par nœuds est réservé à la HD. Le script produit la géométrie légère directement. Le regroupement et l'export restent à Claude.

## Note du Kirin

Barème face à l'animal de `reference/05-kirin-legendary.jpg`.

| Critère | HD | Jeu | Observation |
|---|---:|---:|---|
| Silhouette et pose | 16/20 | 16/20 | Les deux héros gardent le trot, les jarrets et la grande ramure. Sur la planche à 0°, le pied proche arrive au bord du cadre. La croupe pourrait être plus ronde et l'encolure plus en mouvement. |
| Tête et regard | 19/25 | 18/25 | Les deux `visage.png` montrent iris, pupille et reflet. Le jeu garde un éclat par œil. Le regard reste plus rond que dans la cible et la bouche paraît presque dessinée sur le nez en vue de côté. |
| Matière et découpes | 15/20 | 13/20 | Le héros HD montre les tranches claires des feuilles de jade et de la crinière. En jeu, la selle forme de gros aplats et le passage des cuisses aux canons est plus anguleux. |
| Queue et crinière | 13/15 | 11/15 | Les planches à 90° et 225° montrent les boucles et les trois tons de la queue. De profil, quelques pointes de la crinière sont trop séparées. La boucle haute est plus fine et les crochets verts sont plus anguleux en jeu. |
| Lisibilité en petit | 9/10 | 9/10 | Dans les deux `petit.png`, on distingue les bois, l'œil vert, le sabot levé et le volume de la queue. Les marguerites les plus petites deviennent des points clairs en jeu. |
| Propreté technique | 10/10 | 10/10 | Trois appuis à z = 0, aucune pièce isolée, aucun repli entre faces non adjacentes d'un même maillage détecté. Feuilles fermées et budgets tenus. |
| **Total** | **82/100** | **77/100** | La cible a une crinière plus enveloppante et sculptée, un sourire plus intégré et de plus grands pétales sur les bois. |

## Avis sur le renard de jeu de Claude

1. **80/100 face au renard HD D94**, comparé dans le banc v2.
2. La patte levée, les oreilles et la volute restent reconnaissables à 128 pixels dans `claude/sortie-jeu/petit.png`.
3. Le sourire et les trois losanges survivent à la réduction dans le gros plan `visage.jpg`.
4. Premier défaut dans `visage.jpg`, les limites de l'iris et de la pupille forment des escaliers visibles sur les deux yeux.
5. Deuxième défaut dans `heros.jpg` et à 90° dans `tour.jpg`, une bande rousse coupe la pointe crème, dont certains bords sont devenus anguleux.
6. Troisième défaut dans le héros et à 270°, les pieds lisses perdent les sillons et se lisent comme des blocs bruns.
7. Le rendu garde assez de couches sur le poitrail, où les grandes découpes disent encore « papier » sans le grain procédural.
8. `jeu.json` donne 14 638 triangles et 193 pièces fermées dans le maillage regroupé, soit 78 % de triangles en moins que D94.
9. Je donnerais des anneaux propres à la cornée et un patron crème continu à la queue, puis j'économiserais les petits volumes du dos et des manchettes.
10. Je réserverais un sillon géométrique léger par pied porteur et les segments du contour aux crochets qui se voient dans la vignette.

## Exécution

Base `498130d`, branche `codex/renard-3d`. Commandes finales depuis la racine.

```powershell
& "<dossier de Blender 5.2.6>\blender.exe" -b --factory-startup -t 8 -P astra\kirin.py -- astra\sortie-kirin
& "<dossier de Blender 5.2.6>\blender.exe" -b --factory-startup -t 8 -P astra\kirin.py -- astra\sortie-kirin-jeu jeu
```

Ajouter `brouillon` après le dossier pour un essai du banc. Les 15 essais ont donné dix brouillons complets, trois lancements de contrôle des maillages et deux arrêts sur erreur avant rendu. Les contrôles utilisaient le mode interne provisoire `controle` après `brouillon` pour construire sans lancer le banc. Une passe finale a été exécutée en HD. Deux passes finales ont été exécutées en jeu, dont une première en 122,71 s. Durées sur processeur, huit fils, avec la graine 102.

| Version | Brouillon de la version livrée | Rendu final | Triangles | Objets | Feuilles | Ouvertes | Maximum / maillage |
|---|---:|---:|---:|---:|---:|---:|---:|
| HD | 14,78 s | 131,57 s | 46 730 | 274 | 194 | 0 | 1 196 |
| Jeu | 13,52 s | 123,22 s | 11 962 | 156 | 115 | 0 | 380 |

### HD

```text
CONTROLE {'appuis': ["Sabot d'or", "Sabot d'or.001", "Sabot d'or.002"], 'z': 0.0, 'isoles': [], 'replis': [], 'triangles': 46730}
COMPTES {"triangles_total": 46730, "triangles_par_groupe": {"bois": 4152, "corps": 6484, "crinière": 5508, "fleurs": 8792, "museau": 1400, "oreilles": 2080, "pattes": 6784, "poitrail": 2124, "queue": 4598, "regard": 2288, "tête": 2520}, "objets": 274, "feuilles_de_papier": 194, "feuilles_non_fermees": 0, "plus_gros_maillage": 1196, "limite_roblox_par_maillage": 20000, "taille": [3.264, 6.328, 6.296], "brouillon": false, "blender": "5.2.6 LTS"}
```

### Jeu

```text
CONTROLE {'appuis': ["Sabot d'or", "Sabot d'or.001", "Sabot d'or.002"], 'z': 0.0, 'isoles': [], 'replis': [], 'triangles': 11962}
COMPTES {"triangles_total": 11962, "triangles_par_groupe": {"bois": 1148, "corps": 1222, "crinière": 1872, "fleurs": 1388, "museau": 424, "oreilles": 432, "pattes": 1280, "poitrail": 476, "queue": 1676, "regard": 1192, "tête": 852}, "objets": 156, "feuilles_de_papier": 115, "feuilles_non_fermees": 0, "plus_gros_maillage": 380, "limite_roblox_par_maillage": 20000, "taille": [3.253, 6.314, 6.296], "brouillon": false, "blender": "5.2.6 LTS"}
```

Le contrôle des raccords vérifie la connexité par contact à partir du tronc. La recherche d'intersections porte aussi sur les faces non adjacentes au sein d'une même pièce. Elle ne juge pas les recouvrements volontaires entre deux feuilles. Les deux rendus finaux ont tourné sur Blender 5.2.6 LTS. La relance sous `bpy` 5.3.1 reste à vérifier par Claude. Le message Windows sur le cache des extensions n'a pas interrompu les rendus.
