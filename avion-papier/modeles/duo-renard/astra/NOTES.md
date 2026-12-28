# D93 — Renard d’Astra

[Héros](sortie/heros.png) · [Huit angles](sortie/tour.png) · [128 px](sortie/petit.png) · [Mesures](sortie/comptes.json) · [Script](renard_astra.py)

## Construction

J’ai pris la pose de l’image 1, avec la patte avant droite de l’animal repliée, visible à gauche du héros. La planche 2 sert à reconstruire les volumes cachés, la planche 3 à dessiner les découpes. Les trois images restent hors du script.

- J’ai posé les appuis, le grasset, le jarret et le poignet avant d’habiller le tronc. Le corps reste orienté vers −Y avec un décalage de 16° pour le trois-quarts du banc. La tête revient vers le spectateur et s’incline de 21°, plus que dans la bible initiale, pour suivre la ligne des yeux du héros.
- Le front, les arcades et les cinq croissants par joue ont leurs propres contours. Chaque oreille combine une conque, un dos roux, cinq découpes crème et des revers. Le sourire est asymétrique. Sur les cornées bombées, les nœuds calculent l’iris et la pupille à partir d’un attribut du maillage. Deux petits volumes par œil dessinent les reflets.
- Les 26 bandes de queue suivent 16 sections obliques. Les deux côtés du S, la profondeur et le sens des plis varient le long de la courbe. Le jabot compte 18 feuilles en trois rangs. Les doigts sont intégrés aux pieds avec deux sillons chacun.
- Les deux faces d’une feuille partagent les mêmes diagonales de triangulation. La tranche est une bande de faces à part, plus claire. Les matériaux emploient du bruit procédural et la distance aux bords. Aucune texture image.

## Autoévaluation

| Critère | Note | Ce que je vois face à l’image 1 |
|---|---:|---|
| Silhouette et pose | 18/20 | Le geste de la patte, la tête penchée et l’espace entre oreille et queue se lisent sur le héros. Le corps paraît un peu court et le dos un peu haut. |
| Tête et regard | 21/25 | Les trois losanges, les yeux ambrés, les joues et le sourire fonctionnent ensemble. Le regard reste plus rond et les pointes des joues sont plus raides. |
| Matière papier et couches | 16/20 | Le liseré et les ombres entre les feuilles se voient bien sur le jabot. Le grain paraît moucheté et le flanc garde des bandes trop parallèles. |
| Queue | 12/15 | Le S et les pointes crème se détachent bien. Un bord clair s’interrompt au milieu de la courbe orange. De dos, le raccord crème est plus abrupt et quelques fentes sombres apparaissent. |
| Corps et pattes | 7/10 | Les trois appuis sont distincts sur le héros. La patte levée garde une forme de moufle, les sillons sont discrets et les manchettes finissent en pointes un peu droites. |
| Lisibilité à 128 px et sous huit angles | 8/10 | On reconnaît le renard, la patte et la volute en miniature. Les petits motifs du front se confondent. Sur la planche, la queue recouvre une partie du visage à 0° et masque le tronc à 135° et 180°. |
| **Total** | **82/100** | Estimation personnelle. La notation indépendante de Claude reste à faire. |

## Reproduction et contrôle

Depuis la racine du dépôt, sur la branche `codex/renard-3d`, départ `c336625`.

```powershell
& "C:\Users\theoadmin\Documents\Codex\2026-12-27\new-chat-4\outils\blender-5.2.6-windows-x64\blender.exe" -b --factory-startup -t 8 -P astra\renard_astra.py -- astra\sortie
```

Ajouter `brouillon` après le dossier pour un essai. Cycles sur processeur, huit fils, graine 93. Le banc écrit les quatre fichiers et remplace les images précédentes.

**15 tentatives en brouillon, dont 14 rendus exécutés, et 3 rendus finaux.** Une tentative avec filtrage de sortie PowerShell a échoué avant le lancement de Blender. Le lancement direct a réussi. Le dernier passage complet a pris 65,94 secondes. Les pixels décodés des trois PNG et le contenu du JSON ont les mêmes empreintes SHA-256 sur les deux derniers brouillons de cette version.

```text
CONTROLE {'isoles': [], 'replis': [], 'sol': 0.0, 'appuis': ['Pied trilobé', 'Pied trilobé.001', 'Pied trilobé.002']}
COMPTES {"triangles_total": 59788, "triangles_par_groupe": {"corps": 7476, "museau": 5224, "oreilles": 5248, "pattes": 13104, "poitrail": 3888, "queue": 13008, "regard": 3184, "tête": 8656}, "objets": 231, "feuilles_de_papier": 195, "feuilles_non_fermees": 0, "plus_gros_maillage": 1256, "limite_roblox_par_maillage": 20000, "taille": [3.137, 4.992, 4.954], "brouillon": false, "blender": "5.2.6 LTS"}
```

Le contrôle intégré vérifie les arêtes de chaque volume, cherche les intersections entre faces sans sommet commun d’une même pièce, puis parcourt le graphe des contacts entre pièces. Il vérifie aussi le plancher et le nombre d’appuis. Les feuilles se recouvrent et s’interpénètrent aux attaches. Ce test ne juge pas la qualité de ces raccords. Le banc mesure les triangles après triangulation.

Version testée avec Blender 5.2.6 LTS. Le contrôle sous `bpy` 5.3.1 reste à Claude. Aucun essai dans Roblox Studio.

## Banc commun

Aucun besoin bloquant. La limite du sol gris se voit en haut du cadre et la boîte englobante laisse de larges marges. Un fond continu et une vue de détail du visage faciliteraient un prochain comparatif. Le studio commun est resté intact. Le bac à sable a refusé la mise en cache des extensions Blender dans le profil Windows, sans empêcher les rendus.
