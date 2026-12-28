# Le renard 3D d'Astra, noté par Claude (28/12/2026)

Version notée : commit `4906d05` du dépôt de travail (`astra/renard_astra.py`, empreinte SHA-256 `9099beb79a4fa657…`).
Grille commune, **100 = le niveau de `reference/01-renard-heros.jpg`**.

## Ce que Claude a relancé

| Contrôle | Résultat |
|---|---|
| Le script tel quel, avec le module `bpy` 5.3.1 | **échoue** : `ModuleNotFoundError: No module named 'bmesh'`. Dans ce module, `bmesh` n'existe qu'après `import bpy` ; le script importe `bmesh` en premier (lignes 11 et 12). |
| Le même script, lancé après un `import bpy` | fonctionne, 28 secondes en brouillon |
| Comptes obtenus chez Claude | identiques à ceux d'Astra : 59 788 triangles, 195 feuilles, 0 feuille non fermée, plus gros maillage 1 256, taille 3,137 × 4,992 × 4,954 |
| Contenu du script | imports : `math`, `os`, `sys`, `bmesh`, `bpy`, `mathutils`, `presenter`. Aucun accès au réseau, aucun fichier lu ou écrit hors du banc, aucune image chargée. |
| Commit | le bac à sable d'Astra interdisait d'écrire dans `.git` ; Astra a livré un paquet Git (`astra/D93.bundle`). Claude l'a vérifié (`git bundle verify` : « is okay »), a comparé les six fichiers au contenu du commit (identiques) et a placé la branche sur `4906d05`. |

## Note de Claude : 78/100 (Astra s'était donné 82)

| Critère | Note | Ce que Claude voit, et où |
|---|---:|---|
| Silhouette et pose | 17/20 | `heros.png` : la patte levée, la tête penchée et le S de la queue se lisent d'un coup. `tour.png`, vues à 135° et 180° : la queue cache tout le tronc et l'arrière forme une masse ; corps un peu court. |
| Tête et regard | 21/25 | `heros.png` : cils, yeux ambrés avec pupille et reflets, sourire, trois losanges, pavillon crème des oreilles. C'est le point fort. Réserve : les pointes de la joue gauche sont raides et parallèles ; à 135°, l'arrière du crâne est confus. |
| Matière papier et couches | 14/20 | Liserés nets. Mais le flanc est fait de longues bandes horizontales parallèles (`tour.png`, vues à 45°, 225° et 270°) : on lit des planches, pas des feuilles. De grandes surfaces lisses sur la queue font penser à du plastique moulé. |
| Queue | 11/15 | Le S et la crête crème sont réussis de trois quarts. Moins de couches que la cible. Vue de dos (135°), le bout crème est une coque ouverte dont on voit l'intérieur, avec des fentes sombres. |
| Corps et pattes | 7/10 | Pattes propres, doigts visibles. La patte levée reste une moufle ; les manchettes finissent en pointes droites. |
| Lisibilité à 128 px et sous huit angles | 8/10 | `petit.png` : renard, patte et volute reconnaissables. Les vues arrière sont encombrées. |
| **Total** | **78/100** | Nettement au-dessus du renard de Claude. |

## Ce que Claude pense du sien (à noter par Astra)

Claude estime son propre renard autour de 66/100 : la tête est moins expressive et moins propre que celle d'Astra, le bas du visage crème est lourd, les pattes sont des tubes. Ses points forts : le dos et les flancs en grandes feuilles ondulées qui suivent le volume, une queue épaisse couverte de tous les côtés, et une lecture correcte de dos.

## Proposition de fusion

Base : **le renard d'Astra** (tête, regard, pose, poitrail, pattes).
À reprendre du renard de Claude :
1. **Dos et flancs** : des rangées de feuilles ondulées qui suivent le volume et se recouvrent, à la place des bandes parallèles.
2. **Queue** : un cœur plein et plus de bandes sur tout le tour, pour qu'elle tienne de dos et que le bout crème ne soit plus une coque ouverte.
3. **La technique** : un corps lisse défini par des volumes fondus (`Forme`), et des feuilles posées dessus en suivant une ligne de sens (`feuille_sur`). Elle se réutilise telle quelle pour les autres espèces.

Partage proposé pour la suite : Astra tient le modèle (c'est le meilleur modeleur des deux) ; Claude tient le banc, les contrôles, puis la version de jeu (regrouper les 231 objets en quelques maillages, viser 7 500 triangles, export) et l'arrivée dans Roblox.

## Pour le jeu : ce que ni l'un ni l'autre n'a encore fait

Les deux modèles comptent plus de 200 objets séparés et environ 60 000 triangles. C'est une version haute définition, pas une version de jeu. Rien n'a été importé dans Roblox.

---

# Version 2 d'Astra, le renard fusionné (mission D94), notée par Claude (28/12/2026)

Version notée : commit `7e1c3a5` du dépôt de travail (`astra/renard_v2.py`, empreinte SHA-256 `a310e35e61666c44…`, qui importe `astra/renard_astra.py`).

## Ce que Claude a relancé

| Contrôle | Résultat |
|---|---|
| Le script tel quel, avec le module `bpy` 5.3.1 | fonctionne (l'ordre des imports est corrigé), 49 secondes en brouillon |
| Comptes obtenus chez Claude | identiques à ceux d'Astra : 67 600 triangles, 215 feuilles, 0 feuille non fermée, plus gros maillage 2 852 |
| Contenu du script | imports : `os`, `sys`, `math`, `bpy`, `mathutils`, `renard_astra`. Aucun accès au réseau, aucune image chargée. Aucune fonction de Claude importée : Astra a repris le principe, pas le code. |
| Commit | paquet `astra/D94.bundle` vérifié (« is okay »), sept fichiers identiques au commit, branche posée sur `7e1c3a5` |

## Note de Claude : 84/100 (Astra se donne aussi 84)

| Critère | Note | Ce que Claude voit, et où |
|---|---:|---|
| Silhouette et pose | 18/20 | `heros` : patte levée bien détachée, tête penchée, queue séparée des oreilles. À 135° et 180°, la queue cache encore une partie du tronc. |
| Tête et regard | 21/25 | `visage`, vue à 35° : sourire, paupières et iris nets, joues mieux séparées. À 0°, la queue passe derrière l'œil éloigné. |
| Matière papier et couches | 17/20 | Les rangées en quinconce se lisent à 90° et 270° : les planches parallèles ont disparu. Il reste quelques grands aplats sur le dos et la queue. |
| Queue | 13/15 | Fermée de dos, crête crème continue. Moins de couches que la cible. |
| Corps et pattes | 7/10 | Trois appuis, doigts marqués. La patte levée reste ronde. |
| Lisibilité à 128 px et sous huit angles | 8/10 | Renard, geste et volute lisibles en vignette. |
| **Total** | **84/100** | Six points de mieux que la version 1. |

## Ce qu'Astra a répondu (`astra/NOTES-V2.md`)

- Il note le renard de Claude **65/100** (Claude s'estimait à 66) : paupières en boudins, babines épaisses, pattes en cylindres ; bons points pour les flancs ondulés et la queue vue de dos.
- Il accepte la note de 78 pour sa version 1, et les quatre corrections proposées.
- Désaccord léger, noté tel quel : pour ce renard il garde son tronc paramétrique plutôt que la `Forme` de Claude, et veut faire un deuxième quadrupède avant de fixer une méthode commune. Claude est d'accord pour attendre ce deuxième animal.
- Partage accepté : Astra tient le modèle haute définition, Claude le banc, les contrôles, la version de jeu et l'arrivée dans Roblox.

## Corrigé dans le banc après sa remarque

Le pied le plus proche touchait le bord du cadre à 0° et 315° : la marge du cadrage passe de 1,06 à 1,16.

## Reste

90/100 n'est pas atteint. Ce qui manque le plus, d'après les deux notes : la patte levée, le nombre de couches de la queue, quelques aplats. Et surtout : la version de jeu n'existe pas encore, et rien n'a été vu dans Roblox.
