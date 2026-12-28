# Mission D92 — Direction artistique des animaux

**Ma recommandation est de partir sur le renard héros que je viens de générer, puis de le reconstruire en véritable 3D dans Blender, avec des couches de papier dessinées individuellement.** Le script servira à accélérer cette fabrication.

Les huit visuels demandés ont été générés et examinés. La tortue a été refaite une fois. Aucun modèle n'a été importé dans Roblox.

Le choix artistique définitif reste à Théo.

---

# A. Critique du renard de Claude

## Note globale — 42/100

La référence de Théo représente ici le niveau 100.

| Critère | Note | Diagnostic |
|---|---:|---|
| Silhouette et pose | 9/20 | Animal reconnaissable, posture rigide et proportions déséquilibrées. |
| Tête et regard | 6/20 | Expression figée, construction du visage trop rudimentaire. |
| Matière papier et couches | 9/20 | Papier perceptible, superpositions insuffisamment maîtrisées. |
| Queue et détails | 5/15 | Belle intention de courbure, exécution trop épineuse. |
| Socle et décor | 7/10 | Base convaincante, accessoires trop génériques. |
| Lumière et couleurs | 5/10 | Ambiance intéressante, profondeur et contraste insuffisants. |
| Effets | 1/5 | Particules dispersées sans véritable intention visuelle. |
| **Total** | **42/100** | **Prototype technique intéressant, résultat artistique encore loin de la référence.** |

Le problème principal est que chaque élément semble avoir été ajouté séparément. Dans l'exemple de Théo, toutes les découpes participent à une silhouette commune.

## Les défauts, du plus grave au moins grave

### 1. La tête ressemble à une boule décorée

**Où ?** Au centre du visage, particulièrement entre les yeux, les oreilles et le museau.

Une grande surface orange presque ronde reste visible. Les petites pièces qui l'entourent semblent plantées dans une sphère.

La référence possède des arcades, des pommettes et un chanfrein qui s'enchaînent naturellement.

**Correction**

- Élargir les joues de 15 à 20 %.
- Construire le front avec trois grandes plaques courbes.
- Dessiner deux arcades qui suivent les yeux.
- Prolonger les joues crème jusqu'au museau.
- Donner au visage une forme triangulaire adoucie.

**Par script Blender ?** Oui, avec des contours dessinés par courbes de Bézier et des surfaces adaptées au visage.

### 2. La queue ressemble à un hérisson

**Où ?** Sur toute la moitié droite, particulièrement les pointes orange dirigées vers l'extérieur et les pointes blanches au-dessus des oreilles.

Les feuilles partent dans des directions différentes. La courbure générale existe, mais elle disparaît derrière les pointes.

C'est particulièrement dommage, car la queue devrait être la signature du renard.

**Correction**

- Remplacer les 110 bandes principales par environ 18 à 26 grandes découpes.
- Construire trois profondeurs de couches.
- Faire suivre à chaque découpe la courbe de la queue sur toute sa longueur.
- Réserver les derniers 25 à 30 % à la couleur crème.
- Maintenir un espace visible entre les oreilles et la queue.

**Par script Blender ?** Oui. Construire les bandes le long d'une courbe avec une orientation continue et une largeur variable.

### 3. Les yeux donnent une expression inquiète

**Où ?** Au centre du visage, sur les deux globes orange entourés de brun.

Les pupilles semblent posées devant les iris. Les gros points blancs attirent excessivement l'attention. Les traits latéraux ne forment pas réellement des paupières.

**Correction**

- Largeur d'un œil de 18 à 21 % de la largeur du visage.
- Iris ambré avec un dégradé brun foncé vers miel.
- Pupille représentant environ 55 à 65 % de l'iris.
- Paupière supérieure sombre, courbe et continue.
- Deux reflets de tailles différentes.
- Regard légèrement orienté vers le joueur.

**Par script Blender ?** Oui. Surface oculaire légèrement bombée, texture d'iris et contours découpés indépendants.

### 4. Le museau casse complètement le visage

**Où ?** Juste sous la truffe noire, dans le petit volume crème anguleux dirigé vers le bas.

Le museau ressemble à un morceau de papier suspendu. La bouche est presque invisible et les moustaches traversent horizontalement le visage.

**Correction**

- Construire deux volumes crème symétriques rejoignant les joues.
- Donner une largeur totale au museau de 35 à 42 % du visage.
- Ajouter une petite truffe triangulaire arrondie.
- Dessiner une bouche souriante avec deux courbes fines.
- Supprimer les moustaches sur cette version.

**Par script Blender ?** Oui, avec des profils courbes et des surfaces extrudées.

### 5. Les couches sont trop répétitives

**Où ?** Sur le front, les côtés des joues, le poitrail, les épaules et la queue.

Presque toutes les pièces ressemblent à la même petite feuille pointue. Le renard prend une apparence d'artichaut.

La référence alterne de grandes surfaces, des découpes intermédiaires et quelques détails fins.

**Correction**

Créer plusieurs familles de découpes.

| Famille | Utilisation |
|---|---|
| Croissant | Arcades et joues |
| Flamme courbe | Queue et dos |
| Goutte | Poitrail |
| Triangle plié | Oreilles |
| Écaille arrondie | Articulations |
| Ruban | Contours et finitions |

Répartition visuelle proposée de 60 % de grandes formes, 30 % de formes moyennes et 10 % de petits détails.

**Par script Blender ?** Oui, avec une bibliothèque de formes paramétrables.

### 6. La pose manque de personnalité

**Où ?** Sur le corps central, les deux pattes avant verticales et la tête presque droite.

La pose assise pourrait fonctionner, mais le renard semble attendre qu'on le photographie. Il ne communique aucune intention particulière.

**Correction**

- Tourner le corps de 25 à 35°.
- Incliner la tête de 8 à 12°.
- Lever légèrement une patte.
- Décaler les épaules.
- Dégager l'espace entre le ventre et les pattes.

**Par script Blender ?** Oui, avec une structure articulée et une pose définie avant la création des couches.

### 7. Le papier manque de finesse

**Où ?** Sur les grandes feuilles crème du poitrail, les oreilles et les surfaces orange du visage.

Certaines pièces semblent épaisses et molles. Les bords clairs qui rendent la référence précieuse sont presque absents.

**Correction**

- Épaisseur comprise entre 0,15 et 0,35 % de la hauteur de l'animal.
- Liseré plus lumineux de 12 à 18 points de luminosité HSL.
- Grain plus discret et régulier.
- Ombres de contact entre les feuilles.
- Léger pli sur les grandes pièces.

**Par script Blender ?** Oui. Épaisseur contrôlée, matériau de tranche distinct et textures préparées pour le modèle de jeu.

### 8. Le poitrail cache l'anatomie

**Où ?** Du dessous du menton jusqu'entre les pattes avant.

Les feuilles crème pendent presque jusqu'au sol. Elles cachent la transition entre le cou, les épaules et les membres.

**Correction**

- Réduire la longueur du jabot d'environ 25 %.
- Construire trois ou quatre rangées décalées.
- Utiliser 12 à 18 grandes découpes visibles.
- Former une pointe centrale douce.

**Par script Blender ?** Oui, avec des rangées dessinées autour de la poitrine.

### 9. Les oreilles sont trop plates

**Où ?** Dans les deux grands triangles orange au sommet de la tête.

Le contour sombre est une bonne idée. L'intérieur manque de profondeur et les petites pointes blanches semblent collées au fond.

**Correction**

Construire chaque oreille avec quatre niveaux.

1. Coque extérieure rousse.
2. Extrémité brun noir.
3. Pavillon crème incurvé.
4. Trois à cinq petites découpes intérieures.

**Par script Blender ?** Oui, avec des surfaces triangulaires concaves.

### 10. Les pattes ressemblent à des pieds de figurine

**Où ?** Au bas du corps, sur les petites boules brunes qui représentent les doigts.

Elles sont trop arrondies et peu intégrées aux jambes.

**Correction**

- Pieds plus larges de 15 %.
- Trois doigts intégrés dans une forme commune.
- Deux rainures fines.
- Manchettes rousses constituées de deux ou trois couches.
- Brun chocolat plus profond.

**Par script Blender ?** Oui, avec une section de patte personnalisée.

### 11. Le décor manque d'éléments mémorables

**Où ?** Sur le socle, surtout les touffes d'herbe identiques et les petites fleurs bleues.

Les deux étages verts et les filets dorés fonctionnent déjà. Le décor autour des pattes ressemble davantage à un remplissage aléatoire.

**Correction**

Conserver le socle et sélectionner quatre accessoires reconnaissables pour Sunny Meadow.

- Une marguerite.
- Un bouton-d'or.
- Une feuille rousse nervurée.
- Une touffe d'herbe pliée.

**Par script Blender ?** Oui. Chaque accessoire peut devenir un modèle réutilisable.

### 12. L'éclairage et les effets ne racontent rien

**Où ?** Dans les ronds jaunes du fond, la séparation horizontale sombre derrière l'animal et les petits fragments flottants.

Le fond présente une coupure très visible. Les particules ressemblent parfois à des défauts de rendu. La queue perd également beaucoup de détails dans le flou.

**Correction**

- Fond avec une transition lumineuse continue.
- Lumière principale chaude en hauteur.
- Contre-jour fin sur les découpes.
- Netteté sur l'intégralité de l'animal.
- Effets organisés selon la rareté.
- Cinq étoiles de papier et une lueur interne pour la version Legendary.

**Par script Blender ?** Oui pour les rendus. Les effets animés du jeu devront ensuite être reconstruits et testés dans Roblox Studio.

---

## Ce qui plafonne le résultat dans le script

J'ai examiné `renard_papier_couches.py`. Le plafond artistique vient principalement de six décisions de construction.

| Fonction ou réglage | Problème |
|---|---|
| `petale()` | Une forme de base sert presque partout. Elle possède seulement trois sommets par section transversale. |
| `habiller()` | Les pièces sont distribuées autour d'ellipsoïdes. Leur placement suit des règles mathématiques qui ignorent les lignes expressives du visage. |
| `boule()` | Les volumes sphériques restent visibles sous les couches, particulièrement sur la tête. |
| `fuseau(..., 6)` | Le museau repose sur un cône à six côtés. Sa silhouette anguleuse est directement inscrite dans sa construction. |
| `bandes = 110` | La queue utilise une distribution angulaire de `2.399963` radians avec des perturbations aléatoires. Chaque feuille reçoit une tangente initiale puis suit sa propre courbure. |
| `aperture_fstop = 0.24` | Le flou extrêmement prononcé dégrade une partie des détails que le script vient de fabriquer. |

Deux autres points sont importants pour la production.

- Le paramètre `torsion` applique une rotation globale de la pièce. Il ne produit pas une torsion progressive sur sa longueur.
- La fonction `triangles()` additionne les objets maillés, y compris les volumes internes, les yeux, le socle et les accessoires. Les **558 pièces annoncées ne correspondent donc pas à 558 feuilles de papier individuelles**.

Le script constitue une bonne base de recherche sur les matériaux et l'automatisation. Je conserverais les fonctions utilitaires, puis je remplacerais le système de distribution des feuilles.

---

# B. Comment fabriquer les 50 animaux en véritable 3D

## Comparatif des quatre voies

Les notes suivantes représentent mon estimation du potentiel artistique face à la référence de Théo. Les durées sont des estimations de travail humain, pour un modèle statique optimisé, avec ses textures, après familiarisation avec la méthode. Elles excluent les animations complexes.

| Méthode | Potentiel /100 | Temps par espèce | Temps pour 50 |
|---|---:|---:|---:|
| Script procédural actuel amélioré | 60–80 | 3–8 h | 150–400 h |
| Modelage manuel d'après planches | 90–100 | 12–30 h | 600–1 500 h |
| Image vers 3D puis nettoyage | 60–85 | 5–15 h | 250–750 h |
| Relief en silhouettes empilées | 75–90 de face | 2–6 h | 100–300 h |
| **Méthode hybride recommandée** | **85–95** | **5–12 h** | **250–600 h** |

Ces fourchettes expriment un objectif de production. Aucun chronométrage réel n'a encore été effectué sur ce jeu.

### Voie 1 — Script Blender procédural

**Avantages**

- Reproductibilité.
- Variantes de couleurs rapides.
- Changements globaux faciles.
- Réutilisation des paramètres sur plusieurs espèces.

**Risques**

- Animaux trop semblables.
- Anatomie artificielle.
- Intersections entre les feuilles.
- Temps important consacré à corriger les exceptions.

**Ce que cela demande à Théo**

Blender déjà installé, aucun compte supplémentaire, aucun téléversement pendant la fabrication locale et aucun achat.

Blender est libre, sous licence GNU GPL, et autorise l'utilisation commerciale. [Source officielle Blender](https://www.blender.org/about/).

**Verdict** — Excellent pour automatiser la production des pièces secondaires.

### Voie 2 — Modelage manuel dans Blender

C'est la voie qui permet le meilleur contrôle artistique.

Le modeleur utilise les vues de face, de profil et de dos pour construire les volumes. Il dessine ensuite les découpes principales directement sur le modèle.

**Avantages**

- Expression maîtrisée.
- Silhouette convaincante sous tous les angles.
- Contrôle précis des oreilles, yeux, ailes et queues.
- Possibilité de préparer proprement les articulations.

**Risques**

- Temps de production élevé.
- Besoin de véritables compétences artistiques.
- Variations de qualité entre les espèces.
- Retouches difficiles si les couches sont construites trop tôt.

**Ce que cela demande à Théo**

Le Blender déjà présent suffit pour la fabrication locale. Aucune nouvelle licence payante ni inscription nécessaire. [Licence et usages de Blender](https://www.blender.org/about/).

**Verdict** — La meilleure méthode pour définir les premiers animaux et les formes de référence.

### Voie 3 — Image vers 3D avec TripoSR

L'outil libre que je retiendrais pour un essai local est **TripoSR**.

Son dépôt officiel indique notamment les éléments suivants.

- Code et modèles préentraînés sous licence MIT.
- Environ 6 Go de mémoire vidéo avec les réglages par défaut pour une image.
- Python 3.8 ou supérieur.
- Installation de PyTorch et dépendances compatibles.

[Source officielle TripoSR — licence, installation et mémoire vidéo](https://github.com/VAST-AI-Research/TripoSR).

La RTX 4060 annoncée rend cet essai plausible. La mémoire réellement disponible sur ce PC et la compatibilité des dépendances restent **non vérifiées**.

**Comment je l'utiliserais**

1. Préparer une vue isolée du renard sans socle.
2. Reconstituer un volume initial localement.
3. Examiner le dos, les pattes et les intersections dans Blender.
4. Remodéliser les éléments importants.
5. Reconstruire les couches de papier.

Il faudrait utiliser une vue individuelle comme entrée. La planche à quatre renards serait une mauvaise entrée pour une reconstruction à partir d'une seule image.

**Risques**

- Feuilles fusionnées entre elles.
- Arrière de l'animal inventé.
- Yeux déformés.
- Géométrie difficile à articuler.
- Nettoyage potentiellement plus long qu'une reconstruction manuelle.

**Ce que cela demande à Théo**

Installation de dépendances et téléchargement des modèles. Aucun envoi d'image nécessaire avec l'exécution locale. Aucun achat prévu. L'éventuelle nécessité d'une inscription pour récupérer les poids est **non vérifiée**.

**Verdict** — Intéressant pour obtenir une ébauche de volume. Je ne lui confierais pas les finitions du bestiaire.

### Voie 4 — Relief en couches plates empilées

Cette méthode reprend directement le principe du papier découpé.

Chaque silhouette reçoit une épaisseur, une couleur et une position en profondeur. L'ensemble constitue un véritable objet 3D.

**Avantages**

- Construction rapide.
- Bords et superpositions très lisibles.
- Géométrie facile à simplifier.
- Résultat particulièrement convaincant de face.

**Risques**

- Épaisseur artificielle vue de profil.
- Aspect de décor de théâtre lorsque la caméra tourne.
- Difficulté à obtenir une queue volumineuse.
- Articulations peu naturelles.

**Ce que cela demande à Théo**

Blender existant, fabrication locale, aucune inscription supplémentaire, aucun achat. [Source Blender](https://www.blender.org/about/).

**Verdict** — Très adapté aux éléments décoratifs, aux plumes, aux ailes et aux accessoires du socle.

---

## Ma recommandation unique — Modelage dirigé et couches paramétriques

Je combinerais les voies 2 et 4 avec les fonctions utiles de la voie 1.

Le modèle de base serait une sculpture en volume complet. Les pièces de papier seraient ensuite dessinées sur ce volume et déformées pour suivre sa silhouette.

### Répartition du travail

| Élément | Fabrication |
|---|---|
| Anatomie générale | Modelage contrôlé manuellement |
| Visage | Découpes personnalisées |
| Yeux | Module réutilisable et paramétrable |
| Queue | Grandes bandes guidées par courbes |
| Poitrail | Rangées de feuilles paramétriques |
| Plumes | Bibliothèque de découpes |
| Écailles | Distribution suivant la surface |
| Accessoires | Bibliothèque commune par zone |
| Grain et petites couches | Textures précalculées |
| Effets de rareté | Système séparé dans le jeu |

Cette organisation permet de concentrer le travail artistique sur ce qui donne son identité à chaque animal.

## Les trois premières étapes

### Étape 1 — Fabriquer un seul renard de référence

Utiliser les images 1, 2 et 3 de cette mission.

Construire successivement les éléments suivants.

- Silhouette sans détails.
- Visage complet.
- Queue volumineuse.
- Poitrail.
- Pattes.
- Découpes secondaires.
- Matériaux.

Contrôler le résultat sous huit angles de rotation, puis à une taille de 128 × 128 pixels.

**Estimation pour ce premier prototype : 20 à 40 heures**, comprenant la création des outils réutilisables.

### Étape 2 — Transformer ce renard en modèle de jeu

Conserver deux versions.

| Version | Utilisation |
|---|---|
| Haute définition | Rendus, références et précalcul des textures |
| Version optimisée | Animal vivant dans l'enclos |

Budgets internes que je propose pour commencer les essais.

| Élément | Triangles visés |
|---|---:|
| Corps et tête | 1 800 |
| Visage et yeux | 1 200 |
| Queue | 1 800 |
| Poitrail et oreilles | 1 200 |
| Pattes | 800 |
| Finitions | 700 |
| **Animal complet** | **7 500** |

Le socle resterait indépendant. Je propose de le réserver aux présentations, aux éclosions et au catalogue, sous réserve du choix de Théo.

À titre de comparaison, le rendu actuel annoncé comporte 52 668 triangles avec ses accessoires. Son total ne permet pas de connaître directement le budget du renard seul.

**Point Roblox vérifié.** La documentation générale indique une limite de 20 000 triangles par maillage individuel, avec des règles particulières pour les éléments d'avatar. [Roblox Creator Hub — General specifications](https://create.roblox.com/docs/art/modeling/specifications).

Les 7 500 triangles proposés constituent mon budget de départ. La performance réelle dépendra des essais avec plusieurs animaux visibles simultanément.

Je commencerais également avec un atlas de textures de 1 024 × 1 024 pixels par animal. C'est une cible de conception. La limite maximale actuelle des textures Roblox reste **non vérifiée dans cette mission**.

Pour l'importation, Roblox documente une option `Upload to Roblox`, activée par défaut, qui ajoute les ressources à l'inventaire. [Roblox Creator Hub — Importer](https://create.roblox.com/docs/studio/importer).

Le coût éventuel du téléversement et les conditions précises de modération sont **non vérifiés**. Aucun téléversement n'a été effectué.

### Étape 3 — Valider cinq anatomies avant de produire les 50

Les cinq espèces illustrées dans cette mission permettent déjà de tester cinq familles de construction.

| Prototype | Difficulté à résoudre | Réutilisation possible |
|---|---|---|
| Renard | Pelage et queue | Loups, chats, chiens |
| Hibou | Plumes et ailes | Oiseaux, rapaces |
| Tortue | Carapace et écailles | Reptiles et animaux marins |
| Pingouin | Corps arrondi et bipède | Petits animaux compacts |
| Dragon | Cornes, ailes et queue | Créatures fantastiques |

Après validation artistique et technique, les autres espèces pourront réutiliser leurs structures.

**Estimation globale de la méthode hybride**, avec 20 à 40 heures de préparation commune et les 50 modèles, environ **270 à 640 heures**. À raison de 20 heures de travail par semaine, cela représente approximativement 14 à 32 semaines.

Le coût logiciel supplémentaire visé est de **0 €**. Le principal investissement reste le temps de réalisation.

---

# C. Les huit visuels

Les neuf générations, dont la première tortue remplacée, figurent dans cette conversation dans leur ordre de création.

## 1. Renard héros — Sunny Meadow

C'est ma proposition principale pour Théo.

Le renard possède une silhouette élancée, une patte levée, un regard ambré, trois losanges crème sur le front et une queue en S.

La queue devient son élément distinctif. Les joues, les arcades et le poitrail suivent des courbes communes.

**Je retiendrais cette image comme cible artistique du premier prototype Blender.**

## 2. Renard — Planche de modelage

Les quatre vues permettent de comprendre les proportions et la répartition des couleurs.

Quelques réserves subsistent. La queue masque une partie du dos et la tête conserve une légère inclinaison dans la vue de trois quarts. Les vues générées restent des références artistiques, sans garantie de correspondance géométrique parfaite.

## 3. Renard — Détails

Cette planche est particulièrement importante pour Claude.

Elle montre la construction des paupières, les trois losanges du front, les éventails des oreilles, le prolongement des joues et les longues bandes de la queue.

C'est celle que j'utiliserais en priorité pour remplacer les fonctions actuelles de création du visage et de la queue.

## 4. Renard Legendary

La version Legendary conserve l'identité du renard héros.

Elle ajoute des tranches dorées, une lumière intérieure, cinq étoiles de papier et une trajectoire d'étincelles.

L'objectif est que le joueur reconnaisse immédiatement son animal et sa rareté.

## 5. Hibou — Whisper Forest

Le disque facial concentrique, l'aile ouverte et les plumes vertes permettent de distinguer immédiatement l'espèce et sa zone.

La structure des plumes est une bonne référence pour la future bibliothèque de découpes.

## 6. Tortue — Coral Lagoon

La première génération donnait une tortue flottant au-dessus du socle.

La deuxième corrige ce problème. Les nageoires et le ventre reposent sur la surface. Les plaques hexagonales superposées offrent une interprétation convaincante de la carapace.

Le socle occupe toutefois une part plus importante du cadrage que sur les autres images.

## 7. Pingouin — Frost Peaks

La posture en mouvement et l'aile levée lui donnent une personnalité immédiatement lisible.

Le blanc, le bleu nuit et les extrémités orangées offrent une silhouette facile à reconnaître à petite taille.

## 8. Dragon — Ember Volcano

Le dragon conserve une allure amicale avec son ventre crème, ses cornes arrondies et ses ailes ouvertes.

Les écailles rouges, les membranes orange et la flamme terminale lui permettent d'évoquer le volcan sans devenir menaçant.

---

## Tableau de contrôle des générations

| N° | Nom demandé | Statut | Texte alternatif |
|---|---|---|---|
| 1 | `renard-heros` | Réussie | Renard roux en papier, patte levée et grande queue crème en S, sur un socle fleuri. |
| 2 | `renard-planche` | Réussie | Quatre vues alignées du renard en papier, de face, de profil, de dos et de trois quarts. |
| 3 | `renard-details` | Réussie | Gros plans du visage ambré et de la queue du renard, construits en feuilles superposées. |
| 4 | `renard-legendaire` | Réussie | Renard aux tranches dorées et lumineuses, entouré de cinq étoiles de papier. |
| 5 | `hibou` | Réussie | Hibou brun et vert aux yeux ambrés, une aile déployée sur un socle forestier. |
| 6a | `tortue` | Refaite | Tortue turquoise en papier semblant nager au-dessus d'un socle décoré de corail. |
| 6b | `tortue` | Réussie | Tortue turquoise reposant sur son socle, avec carapace hexagonale, coquillage et étoile de mer. |
| 7 | `pingouin` | Réussie | Pingouin bleu et blanc levant une aile et un pied devant des sommets enneigés. |
| 8 | `dragon` | Réussie | Petit dragon rouge souriant, ailes ouvertes et queue enflammée, devant un volcan. |

**Bilan : huit propositions retenues, neuf appels, une reprise.** Aucun texte parasite ni animal coupé constaté.

---

# Bible de style — Paper Plane For Animals

Ces dix règles constituent une proposition de direction artistique à valider avec Théo. Les valeurs sont des paramètres de départ destinés à la modélisation.

## 1. Une silhouette reconnaissable immédiatement

Chaque espèce possède un élément dominant identifiable en ombre chinoise.

Pour le renard, la queue. Pour le hibou, les aigrettes. Pour la tortue, la carapace. Pour le dragon, les ailes et les cornes.

L'animal doit rester reconnaissable à 128 pixels de hauteur.

## 2. Des proportions expressives

En prenant `H` comme hauteur de l'animal, hors socle et effets.

| Paramètre | Valeur cible |
|---|---:|
| Hauteur de tête hors oreilles | 28–40 % de H |
| Largeur d'un œil | 18–23 % de la largeur du visage |
| Diamètre de la pupille | 55–65 % de l'iris |
| Inclinaison de la tête en présentation | 5–12° |
| Reflets par œil | 2 |
| Nombre de signes distinctifs principaux | 1–3 |

Pour le hibou et les espèces naturellement très rondes, les yeux peuvent atteindre 27 % de la largeur du visage.

## 3. Des couches organisées par anatomie

| Zone | Profondeurs de papier | Découpes visibles indicatives |
|---|---:|---:|
| Front | 2–3 | 3–6 |
| Joue, par côté | 3–4 | 4–7 |
| Oreille, par côté | 3–4 | 4–7 |
| Poitrail | 3–5 | 12–20 |
| Dos et flancs | 3–4 | 15–30 |
| Patte | 2–3 | 3–6 |
| Grande queue | 3–5 | 18–26 |
| Aile | 3–5 | 15–28 |
| Plaque de carapace | 2–3 | 2–3 |

Ces valeurs concernent les pièces qui participent réellement à la lecture visuelle.

## 4. Une matière papier constante

| Paramètre | Valeur proposée |
|---|---:|
| Épaisseur du papier | 0,0015–0,0035 × H |
| Espace entre couches | 0,002–0,006 × H |
| Largeur du liseré | 0,001–0,003 × H |
| Luminosité du liseré | +12 à +18 points HSL |
| Variation de luminosité entre feuilles | ±4 points HSL |
| Rugosité du papier | 0,75–0,90 |
| Rugosité des yeux | 0,08–0,18 |

Le grain reste discret. Le caractère du papier vient surtout des tranches, des plis et des ombres.

## 5. Des directions de découpe cohérentes

Les feuilles suivent les lignes anatomiques.

- Joues vers l'extérieur.
- Poitrail vers le bas.
- Dos vers l'arrière.
- Queue suivant sa courbe centrale.
- Ailes suivant les articulations.
- Écailles suivant le volume de la carapace.

Limiter les variations aléatoires d'orientation à ±5° sur les grandes découpes.

## 6. Une palette reconnaissable par zone

Les cinq premières palettes correspondent aux zones nommées dans la mission. Les trois dernières sont des suggestions provisoires, les noms et thèmes des trois zones restantes n'ayant pas été fournis.

| Zone | Dominante | Secondaire | Accent | Clair |
|---|---|---|---|---|
| Sunny Meadow | `#D96329` | `#688B38` | `#F6C444` | `#FFF0D0` |
| Whisper Forest | `#35563B` | `#9B512D` | `#D99A36` | `#F5E3BC` |
| Coral Lagoon | `#087E86` | `#39B8A0` | `#FF8066` | `#FFF0CF` |
| Frost Peaks | `#19365B` | `#85C8E8` | `#F59732` | `#F5FCFF` |
| Ember Volcano | `#A92C23` | `#E65523` | `#FFAE39` | `#FFE1AB` |
| Zone à confirmer A | `#7150AB` | `#AD79DA` | `#F6B4FF` | `#F3EAFF` |
| Zone à confirmer B | `#A96932` | `#DFA952` | `#36A69B` | `#FFF0C8` |
| Zone à confirmer C | `#192444` | `#4D57A5` | `#73E9EC` | `#EAF8FF` |

Répartition indicative sur l'animal de 60 % de couleur dominante, 25 % de secondaire, 10 % de clair et 5 % d'accent.

## 7. Un socle commun à toute la collection

- Deux étages circulaires.
- Vert pétrole `#123F39`.
- Filets champagne `#D9AB54`.
- Diamètre de 0,90 à 1,20 × H pour les animaux verticaux.
- Pour les animaux bas, diamètre de 1,10 à 1,25 fois leur largeur totale.
- Hauteur du socle de 10 à 15 % de son diamètre.
- Trois à cinq accessoires propres à la zone.

## 8. Une progression visuelle des sept raretés

| Rareté | Finition proposée | Effets visibles simultanément |
|---|---|---:|
| Common | Papier naturel | 0 |
| Uncommon | Quelques bords colorés | 0–2 |
| Rare | Liserés contrastés et motif supplémentaire | 2–4 |
| Epic | Motifs métallisés et légère aura | 4–7 |
| Legendary | Feuille d'or et lumière entre les couches | 5 étoiles et quelques étincelles |
| Mythic | Papier irisé et deux couleurs lumineuses | 8–12 |
| Secret | Découpes exceptionnelles et effet propre à l'espèce | Selon conception |

Même un Common doit bénéficier d'un beau visage et d'un papier détaillé. La rareté ajoute de la valeur visuelle sans dégrader les animaux de départ.

## 9. Une présentation commune

- Format carré.
- Animal entier.
- Marge extérieure cible de 6 à 10 %.
- Caméra en trois quarts.
- Lumière principale chaude depuis le haut gauche.
- Contre-jour doux.
- Fond flou adapté à la zone.
- Sujet entièrement net.

## 10. Une validation obligatoire avant déclinaison

Pour chaque animal, contrôler les éléments suivants.

- Silhouette sous huit angles.
- Visage lisible à 128 pixels.
- Aucun morceau flottant involontaire.
- Absence d'intersections visibles.
- Identité reconnaissable sans les effets.
- Cohérence avec les autres espèces.
- Budget de géométrie mesuré.
- Essai de performance en situation réelle dès que Roblox Studio sera accessible et autorisé.

---

# Conclusion pour Théo et Claude

Je déconseille de poursuivre la production des 50 animaux avec le générateur actuel dans son état présent.

Je garderais **le renard héros pour la direction artistique, la planche de détails pour la construction et le renard Legendary pour la progression des raretés**.

La priorité est désormais de réussir un renard entièrement modélisé, observable sous tous les angles, avec la même qualité de visage et de queue que les visuels proposés.

**Les images démontrent la direction artistique envisageable. Sa reproduction dans Roblox reste à démontrer.** Aucun fichier du projet n'a été modifié, aucune installation réalisée et aucun téléversement effectué.
