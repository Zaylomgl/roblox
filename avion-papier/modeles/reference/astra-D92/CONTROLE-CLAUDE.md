# Contrôle par Claude de la mission D92 d'Astra (28/12/2026)

Demande de Théo du 28/12, en voyant le renard de Claude : « demande à chat gpt astra de t'aider ça sera mieux ».
Astra a rendu une critique, une voie de fabrication, neuf images (huit retenues) et une bible de style : [AVIS-ASTRA.md](AVIS-ASTRA.md), gardé tel quel.
Consigne : `docs/consignes/2026-12-28-astra-animaux-papier-en-couches.md` du dépôt `claude-amelioration`.

**Ce que ce dossier contient : des images de direction artistique. Aucun modèle 3D, rien d'importé dans Roblox, rien vu dans le moteur.**

## Images : regardées une par une

| Fichier | Verdict | Remarque |
|---|---|---|
| `01-renard-heros.jpg` | retenue | pose originale (debout, patte levée), animal entier, aucun texte |
| `02-renard-planche.jpg` | retenue | quatre vues du même renard ; proportions et couleurs cohérentes ; ce sont des références d'artiste, pas des vues géométriquement exactes (Astra le dit aussi) |
| `03-renard-details.jpg` | retenue | tête et queue : la construction des paupières, des oreilles et des bandes de la queue se lit bien |
| `04-renard-legendaire.jpg` | retenue | même renard, tranches dorées, lueur, cinq étoiles |
| `05-hibou.jpg` | retenue | |
| `06-tortue.jpg` | retenue | deuxième essai ; le premier (tortue flottant au-dessus du socle) est écarté et reste sur le PC |
| `07-pingouin.jpg` | retenue | |
| `08-dragon.jpg` | retenue | |

`planche.jpg` : la planche envoyée à Théo. Originaux PNG sur DESKTOP-IVCOBID, dossier `.duo\essais\avion-papier\animaux-D92\images`.

## Affirmations vérifiées

| Affirmation d'Astra | Vérification | Résultat |
|---|---|---|
| Les « 558 pièces » ne sont pas 558 feuilles de papier | `triangles()` du script, lignes 382 à 392 : la fonction compte tout objet maillé, volumes internes, yeux, socle et accessoires compris | **exact : Claude avait mal dit**, corrigé dans `PROGRESS.md` et `COMPARAISON-STYLES.md` |
| `torsion` tourne toute la pièce au lieu de la vriller | script, lignes 136 et 137 | exact |
| `petale()` n'a que trois sommets par section | script, ligne 112 | exact |
| museau sur un cône à six côtés ; 110 bandes de queue réparties par l'angle 2,399963 ; ouverture 0,24 | script, lignes 269, 311, 317, 431 | exact |
| Roblox : 20 000 triangles au plus par maillage | page officielle « General specifications », mise à jour le 16/10/2026 | exact |
| Roblox : « Upload to Roblox » activé par défaut à l'import | page officielle « Importer » (copie du 21/12/2026) | exact ; la page ne dit rien du coût ni de la modération |
| TripoSR : licence MIT (code et modèles), environ 6 Go de mémoire graphique, Python 3.8 ou plus | README du dépôt officiel (copie du 22/10/2026) | exact |
| Blender : GPL, usage commercial permis | blender.org/about | exact |

## Ce que le contrôle ajoute

- **Roblox exige des maillages fermés et épais** : la même page officielle demande une géométrie étanche (« watertight ») et interdit l'épaisseur nulle. Chaque feuille de papier doit donc être un volume fermé, ce qu'Astra ne dit pas. Au-dessus de la limite, Studio simplifie le maillage tout seul (page « Onboarding for artists ») : mieux vaut réduire nous-mêmes.
- **Taille des textures** : la page officielle « Texture specifications » annonce 4096 × 4096 et, dans sa partie sur les UV, 1024 × 1024. L'atlas de 1024 proposé par Astra est donc sûr dans les deux lectures.
- **Les durées (270 à 640 heures)** sont des estimations de travail humain, sans aucun chronométrage. Elles ne valent pas calendrier. La vraie inconnue est ailleurs : un modèle fabriqué par script peut-il atteindre ce niveau ? Seul un premier renard en 3D le dira.
- **Le budget de 7 500 triangles par animal** est un point de départ raisonnable, non vérifié dans le moteur.

## Non vérifié

- Si TripoSR s'installe et tourne sur le PC (aucune installation sans l'accord de Théo). **Correction du 28/12, vérifiée sur la machine** : DESKTOP-IVCOBID n'a pas de RTX 4060 mais une carte intégrée Radeon 860M (processeur Ryzen AI 7 350, 30 Go de mémoire). La consigne D92 disait le contraire, par erreur de Claude : la voie « image vers 3D sur le PC » est donc à réexaminer avant tout essai.
- Si le téléchargement des poids de TripoSR demande un compte.
- Le coût et la modération d'un téléversement vers Roblox.
- Tout ce qui touche au rendu dans Roblox : rien n'y a été importé.

## Réponse à la critique (42/100 pour le renard de Claude)

Note acceptée. Les douze défauts sont acceptés ; les plus utiles pour la suite :

| Défaut | Réponse |
|---|---|
| 1. Tête en boule décorée | accepté : dessiner le visage par plaques courbes (front, arcades, joues), plus de sphère visible |
| 2. Queue en hérisson | accepté : 18 à 26 grandes bandes qui suivent la courbe, trois profondeurs, bout crème |
| 3 et 4. Yeux et museau | accepté : paupière continue, deux reflets, museau en deux volumes qui rejoignent les joues |
| 5. Une seule forme de feuille | accepté : six familles de découpes au lieu d'une |
| 6. Pose figée | accepté : la pose se décide avant les couches |
| 7 à 12. Papier, poitrail, oreilles, pattes, décor, lumière | acceptés |
| Plafond de la méthode | accepté : la distribution automatique de feuilles sur des ellipsoïdes est abandonnée ; les fonctions utilitaires (matière, socle, studio) sont gardées |

## Ce qui reste à décider par Théo

Le style de tout le bestiaire. Astra propose ce style et recommande de reconstruire d'abord **un seul** renard en vraie 3D d'après les images 1 à 3 avant de lancer les 49 autres.
