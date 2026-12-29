# Journal des décisions

## 2026-12-28 — Une réponse tardive du serveur n'agit plus sur ce que le joueur fait maintenant
Après une réapparition, le joueur reprend la main tout de suite et peut relancer. La réponse d'un ancien lancer ou d'un ancien atterrissage, arrivée ensuite, est écartée s'il est occupé (jauge, envoi, vol, éclosion) : le client garde un numéro de tour qui change chaque fois que la main est rendue. S'il est au repos, l'éclosion de l'ancien vol se joue quand même (choix déjà fait, scénario 9). Si le serveur a ouvert un vol que le client a écarté, il le pose seul au bout de son délai et le compte : pas de nouveau message entre client et serveur pour ce cas rare.
Complément du soir : l'annonce de pose d'office du serveur porte maintenant le numéro du vol, et le client n'agit que si c'est celui qu'il joue ; une annonce arrivée en retard ne peut plus finir un autre vol.

## 2026-12-28 — Deuxième animal en papier découpé : le Sunbloom Kirin, avec sa version de jeu dès le départ
Le renard a montré qu'une version haute définition faite seule (67 600 triangles) oblige à tout réduire après coup, et que la réduction s'arrête vers 14 600 triangles. Pour le Kirin (mission D102 d'Astra), le même script produit les deux versions, avec 12 000 triangles au plus pour celle du jeu. Le Kirin est choisi parce qu'il fait partie des créatures demandées par Théo le 28/12, qu'il est Legendary dès la première zone, et que c'est un quadrupède (les fonctions du renard resservent). Choix réversible, pris par Claude.

## 2026-12-28 — Une finition légère ne brille pas ; les créatures en plus ont leur ligne dans l'index
Speckled, Gingham et Embossed ne changent que l'habillage d'une partie des pièces : ni lueur, ni particules, ni silhouette, pour qu'une créature commune ne paraisse jamais plus impressionnante qu'une plus rare (règle de Théo). Les espèces hors des six qui complètent une zone (Tempest Roc, Sunfire Phoenix et les trois secrètes) sont montrées sur une ligne à part de l'index : la règle des six par zone, écrite par Astra, ne change pas. Choix réversibles, pris par Claude.

## 2026-12-28 — Bestiaire à 53 espèces, trois finitions légères, sept événements tirés au sort (proposition d'Astra, contrôlée par Claude)
Pour répondre à la demande de Théo, on retient la proposition D96 d'Astra, dont Claude a refait tous les calculs : cinq espèces remplacées par plus impressionnant (Sunbloom Kirin à la place du Pony, etc.) et trois ajoutées (Sunfire Phoenix Mythic, Tempest Roc Legendary, Eclipse Peacock Secret) ; trois finitions légères (Speckled ×1,05, Gingham ×1,10, Embossed ×1,20, 20 % à elles trois) en plus de Golden, Rainbow et Origami, sans cumul ; les quatre tailles gardées ; sept événements tirés au sort toutes les dix minutes, chacun avec sa chance, de Tailwind (30 %) à Celestial Eclipse (2 %). Détail et partage du travail : `modeles/reference/astra-D96/CONTROLE-CLAUDE.md`. Tout reste sur une branche en brouillon : Théo peut refuser une créature, un chiffre ou un événement d'un mot.

## 2026-12-28 — Créatures : variantes, « plus wow = plus rare », tailles et événements au hasard
Demande de Théo : de nouvelles créatures par Astra ; des variantes qui augmentent un peu le rendement ; une créature plus impressionnante doit être un animal plus rare ; des tailles différentes ; des événements spéciaux avec un taux de chance. Le jeu a déjà quatre tailles, trois mutations rares (Golden, Rainbow, Origami) et deux événements qui alternent toutes les dix minutes : on part de là. À faire : des variantes légères et fréquentes en plus des mutations rares, l'échelle des espèces revue pour que la rareté se voie, les tailles visibles sur les nouveaux modèles, et des événements tirés au sort avec leurs chances. Les règles sont à Astra (`Catalogue`, `Formules`, `Regles`), le serveur et l'affichage à Claude.

## 2026-12-28 — Style des animaux choisi par Théo : papier découpé en couches
**Ce qu'on pensait** : le style restait à choisir entre rond, cube et papier plié, sur des planches de Claude.
**Pourquoi on a tourné** : Théo a envoyé une image d'exemple en papier en couches, a demandé l'aide d'Astra, puis a validé les images d'Astra dans ce style : « yes go essaye de les modéliser avec astra etc », « comparer vous et essayer de travailler ensemble ».
**Ce qui a changé** : les animaux se font en papier découpé en couches (`modeles/reference/astra-D92/`). Claude et Astra modélisent chacun le renard en vraie 3D sur un banc de présentation commun (`modeles/duo-renard/`), se notent l'un l'autre sur la même grille et gardent le meilleur avant les 49 autres espèces. Le style des décors n'est pas encore choisi.

## 2026-12-28 — Animaux : Astra prend la main sur l'allure, à la demande de Théo
En voyant le premier renard en papier en couches de Claude, Théo a répondu : « demande à chat gpt astra de t'aider ça sera mieux ». Astra (mission D92) critique ce renard face à l'image d'exemple, propose la voie de fabrication pour 50 espèces en vrais modèles 3D gratuits, et produit ses propres planches d'animaux avec une bible de style. Claude contrôle chaque image et chaque source ; le style de tout le bestiaire reste le choix de Théo.

## 2026-12-28 — Direction donnée par Théo pour les animaux : une image d'exemple en papier en couches
Théo demande des animaux « extraordinaires, avec des effets, des détails » et envoie une image d'exemple : un renard fait de bandes de papier superposées, très détaillé, sur un socle (`modeles/reference/exemple-theo-renard-papier.png`). On s'en inspire sans la recopier : même technique, autre pose, autre décor. Le style n'est pas encore confirmé pour tout le jeu : la question lui est posée.

## 2026-12-28 — Ordre de la refonte visuelle fixé par Théo
Théo demande de reprendre la refonte visuelle complète, dans cet ordre : animaux en vrais modèles cohérents, titres, animation de lancement, décors et arbres, avions, interface, nouveaux animaux. Le style (rond, cube ou papier plié) n'est pas choisi : tant qu'il ne l'est pas, on n'avance que ce qui n'en dépend pas. Ni mise en ligne d'images ou de modèles, ni publication, ni fusion sans son accord.

## 2026-12-27 — Critère de fin du projet fixé par Théo : 90/100 à la revue indépendante
Le projet n'est déclaré terminé qu'avec au moins 90/100 à la revue indépendante (ChatGPT) de la version livrée, sans défaut bloquant. 95 doit rester atteignable, sans gonfler les notes. Une étape réussie n'est pas la fin du projet : chaque demande de revue dit « étape » ou « projet ».

## 2026-12-27 — Refonte visuelle demandée par Théo, à reprendre le 28/12
Théo a vu le jeu dans Studio et demande de tout reprendre côté visuel. Ses mots : l'interface est « horrible, à retravailler tout » ; les animaux sont « horribles », c'est la priorité ; « les titres sont dans le sol » ; les décors et les arbres sont « nuls » ; les avions ne sont « pas ouf » ; il faut une animation au lancement ; de nouveaux animaux viendront ensuite. Il a demandé d'arrêter pour ce soir et de reprendre demain.
Constat de Claude sur deux captures du jeu en vol : tout est fait de pièces de base (arbres en boîtes empilées, avion plat), le personnage est debout sur l'avion, la consigne du guide reste au milieu de l'écran pendant le vol. Un premier essai de trois styles d'animaux (rond, cube, papier plié) est rendu dans `modeles/essais/styles-animaux-2026-12-27.jpg` : Théo ne l'a pas encore vu, et Claude ne l'a pas encore contrôlé.

## 2026-12-27 — La sauvegarde en mémoire n'existe que dans Studio
Relecture d'Astra (D86) : sur un vrai serveur, une panne passagère faisait jouer toute une séance sans rien enregistrer. Hors Studio, un joueur dont la fiche ne se charge pas est refusé.

## 2026-12-27 — Désaccord sur la jauge clos
Astra retire la jauge jugée par le serveur (fenêtre parfaite de 27 ms, trop sensible au réseau). La jauge reste locale, les gains restent bornés par le serveur.

## 2026-12-27 — Les effets sont un chantier à part, notés sur 8 points
Demande de Théo : « les effets, c'est très important ». Module `src/Client/Effets.luau` branché sur chaque action, éclosion à trois niveaux de spectacle, partie G ajoutée à la grille (version 2).

## 2026-12-27 — Monde chargé en entier, sans chargement progressif
Le monde fait 4 632 pièces simples : le charger d'un bloc évite que le décor apparaisse par à-coups pendant un vol à 400 studs par seconde. À revoir si la mesure sur téléphone le demande.

## 2026-12-27 — Créatures et avions en pièces simples d'abord, modèles Blender ensuite
Le jeu doit tourner sans aucun fichier importé (ni attente de modération, ni compte). Les modèles Blender (`modeles/`) et les textures d'Astra (`images/`) remplaceront les pièces une fois importés par Roblox Studio.

## 2026-12-27 — Critiques notées sur une grille commune de 100 points
Demande de Théo : des critiques dures mais réalistes, où 100 % est atteignable sans décrire un mauvais jeu. `GRILLE-CRITIQUE.md` : chaque point demande une preuve, les seuils viennent de l'étude ; « montrable » à partir de 85.

## 2026-12-27 — Textures et images confiées à Astra
Demande de Théo : travailler main dans la main. Astra produit les textures des zones, l'icône, les vignettes et les icônes d'interface ; Claude les importe dans Roblox.

## 2026-12-27 — Textes du jeu en anglais, code et documents en français
Tous les jeux en tête des classements ont un titre et une interface en anglais ; les textes sont regroupés dans un module pour ajouter le français ensuite. Le code et les documents restent en français, règle du dépôt.

## 2026-12-27 — Pas de vol entre joueurs en V1
Les deux grands jeux à vol sont moins bien notés (85 % et 91 %) que les jeux du même format sans vol (95 à 98 %). Idée gardée pour une V2.

## 2026-12-27 — Le geste : lancer et piloter un avion en papier
Les chiffres ne départagent pas les gestes (douze gestes différents réussissent). Choix de conception : geste absent de la recherche Roblox du jour, avec une phase active comme les jeux les mieux notés du format. C'est une hypothèse, soumise à la critique d'Astra.

## 2026-12-27 — Format : Tycoon de collection
Premier sous-genre en « Up-and-Coming » et « Top Trending », like médian 95 %, 30 jeux de moins de 180 jours au-dessus de 5 000 joueurs. L'obby de la Fabrique est écarté pour ce jeu : 3 % des joueurs, 79 % de like.

## 2026-12-27 — Projet lancé
Carte blanche de Théo : étude de marché, puis un jeu construit à deux par Claude (Fable) et ChatGPT (Astra). Périmètre et direction dans PROJECT.md.
