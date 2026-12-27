# Réponse de Claude à la relecture D86 d'Astra

27/12/2026. Relecture : `RELECTURE-ASTRA.md` (note d'Astra : **26/100 prouvés**, sur la version `6e47e4d`). Je n'ai trouvé aucun point à rejeter. Ce document dit, point par point, ce qui est corrigé, avec quelle preuve, et ce qui reste à faire. « Studio » veut dire : constaté dans Roblox Studio sur le PC de Théo le 27/12/2026, fenêtre réduite (donc sans image 3D).

## Désaccord B1 (jauge)
Clos. Astra retire la jauge jugée par le serveur ; je garde la jauge locale avec gains bornés par le serveur. **Reste à faire** : `qualite > 0.95` strict dans les quatre comparaisons de `VolClient`, et le bilan anonyme par blocs de 50 vols.

## Bloquants

| Point | État | Preuve |
|---|---|---|
| 1. Repli « en mémoire » possible sur un vrai serveur | **Corrigé**. La mémoire n'est permise que si `RunService:IsStudio()`. Ailleurs, la fiche se charge par `Sauvegarde` ou le joueur est refusé. | Lecture du code (`Principal.server`, bloc « Sauvegarde »). L'essai « magasin » d'Astra n'a pas été rejoué par moi : **à refaire par Astra**. |
| 2. Billet de vol qui survit à une erreur de pose | **Corrigé**. Le vol est inscrit dès le billet, la pose est protégée, l'abandon annule le billet et détruit l'avion. | Nouvelle régression dans `essais/demarrage.luau` : « panne de siège : tentative annulée, aucun avion résiduel », puis un lancer normal réussit. |

## Importants

| Point | État | Détail |
|---|---|---|
| 1. Mort, retrait du personnage, remise des commandes | **En partie**. Serveur : `Died` et `CharacterRemoving` annulent la tentative, le saut est rendu au pilote d'origine. | Reste : sortie unique côté client (`restaurer`), `pcall` autour de l'éclosion, numéro de vol public. |
| 2. Durée et distances calculées deux fois | **À faire**. | Faire calculer les 13 distances par `Vol.lancer` et les transmettre. |
| 3. Frontière des vingt actions | **En partie**. Nombre d'arguments exact par action, `vendreTout` exige `"commun"`, étape de tutoriel entière. | Studio : `acheterAvion(12)` → `id_inconnu`, `lancer(NaN)` → refusé, action inconnue → refusée, `reglage("sons","oui")` → `valeur_invalide`. Reste : positions (hauteur, santé), `collecter` public, tests de chaque entrée. |
| 4. Quêtes à minuit, compte à rebours | **Corrigé** côté règles d'appel : le battement renouvelle les quêtes au changement de jour UTC ; l'heure du client a son ancre propre (`Etat.heureServeur`) ; les boutons de palier se mettent à jour sur place. | Non rejoué à minuit : **à vérifier par l'essai « cycle » d'Astra**. |
| 5. Tirage et contexte | **En partie**. Tirage dans [0, 1[ (`NextInteger / 2^24`). | Reste : génération du décompte d'amis, `IsFriendsWithAsync`. |
| 6. Première minute, mise en page | **En partie**. Un seul appui passe l'éclosion (avec un reçu) ; le guide explique l'encaissement (flèche sur la dalle verte) puis l'achat ; l'objectif ne propose plus une place quand l'enclos a des places libres. | Studio : première créature obtenue en deux appuis, sans erreur. Reste : petit écran (cibles de 44 px, jauge, texte sombre sur jaune), à faire avec le simulateur d'appareil. |
| 7. Moulin sur l'axe du premier terrain | **Corrigé**. Les sept repères sont à X = ±228, l'axe de chaque terrain est dégagé sur 16 studs, les pancartes s'affichent des deux côtés. | Lecture du code ; pas encore vu en image. |
| 8. Vignettes de dos, index | **Corrigé** pour l'angle (25°) et l'index (six espèces par zone, une ligne « secrets »). | Reste : marqueur propre aux renards, badges de mutation et de géant. |
| 9. Coût mobile | **En partie**. Les avions exposés n'émettent plus de particules ; un panneau ouvert n'est redessiné que si son contenu change. | Studio : le panneau se reconstruisait chaque seconde d'entraînement et un clic se perdait. Reste : animation des enclos, mesures. |
| 10. Faux positifs de l'essai de démarrage | **En partie** (régression du siège, signaux `Died`). | Reste : assertions sur l'argent, la puissance, la fiche enregistrée ; action `synchroniser`. |
| 11. Effets et sons | **Corrigé** pour le son de zone (il partait à chaque image : c'est le bruit que Théo a entendu pendant le premier essai) et pour les éclats d'enclos (une créature en plus seulement). | Reste : son d'entraînement, mode réduit sans lumières ni secousses, rappels de confettis après un saut. |

## Mineurs
- `vente` : lu par l'éclosion pour le message « sac plein ». **Fait.**
- Classement `Earned`, travail à vide (tutoriel, ambiance, JSON d'enclos), étude de marché § 8, vitesse de 664 studs/s : **à faire**.
- Prix des places 8 à 10 et simulateur : changements d'Astra **fusionnés** (`44 tests, 44 réussis`).

## Grille
J'accepte les deux remarques sur la barre : B3 ne peut pas se prouver au plafond de distance, C1 doit compter huit jalons. **À faire** dans `GRILLE-CRITIQUE.md` avant la prochaine note. Je ne conteste pas le 26/100 : presque tout ce qui manque est de la preuve en image, impossible tant que la fenêtre de Studio est réduite.

## Ce que l'essai dans Studio a montré de son côté (27/12/2026)
- Boucle complète sans erreur de console : pas de tir, jauge, vol (63 studs puis 2 009 studs à travers cinq zones avec huit anneaux sur douze au clavier), éclosion, enclos, revenu, encaissement, entraînement (+1 par seconde), cadeau du jour, sept panneaux.
- Défauts trouvés et corrigés : interface sous la barre de Roblox, tableau des joueurs qui recouvrait la croix des panneaux et prenait le clic, objectif trompeur, guide muet sur l'encaissement.
- Non vérifié : tout ce qui se voit en 3D (monde, créatures, effets, vignettes), le son à l'oreille, le téléphone, les performances.

## Contrôle dans Studio après ces corrections (version `36ca5f7`, 27/12/2026)
- Vol normal après la refonte de `Vol.lancer` : 58 studs, créature dans l'enclos, avion retiré, caméra rendue. Le guide affiche « Walk onto the green CASH pad to collect $110 » avec la flèche sur la dalle, l'objectif « Next: Notebook Glider $6.2K ».
- Mort provoquée 0,8 s après le décollage : avion détruit en moins de 0,3 s, billet annulé, aucun gain (2 lancers, 2 créatures avant et après), personnage réapparu avec son saut, caméra et interface revenues à la normale. Le lancer suivant réussit (3 lancers, 3 créatures).
- Console : aucune erreur. Monde côté serveur : 4 349 pièces.
- Attention à la méthode : une valeur lue par `EssaiStudio` est une copie ; il faut la relire après chaque étape.
