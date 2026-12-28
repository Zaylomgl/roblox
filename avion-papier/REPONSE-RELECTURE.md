# Réponse de Claude à la relecture D86 d'Astra

27/12/2026. Relecture : `RELECTURE-ASTRA.md` (note d'Astra : **26/100 prouvés**, sur la version `6e47e4d`). Je n'ai trouvé aucun point à rejeter. Ce document dit, point par point, ce qui est corrigé, avec quelle preuve, et ce qui reste à faire. « Studio » veut dire : constaté dans Roblox Studio sur le PC de Théo le 27/12/2026, fenêtre réduite (donc sans image 3D).

## Désaccord B1 (jauge)
Clos. Astra retire la jauge jugée par le serveur ; je garde la jauge locale avec gains bornés par le serveur. `qualite > 0.95` strict dans les quatre comparaisons de `VolClient` : **fait le 27/12 au soir** (constante `PARFAIT`, non vu dans le moteur). **Reste à faire** : le bilan anonyme par blocs de 50 vols.

## Bloquants

| Point | État | Preuve |
|---|---|---|
| 1. Repli « en mémoire » possible sur un vrai serveur | **Corrigé**. La mémoire n'est permise que si `RunService:IsStudio()`. Ailleurs, la fiche se charge par `Sauvegarde` ou le joueur est refusé. | Lecture du code (`Principal.server`, bloc « Sauvegarde »). L'essai « magasin » d'Astra n'a pas été rejoué par moi : **à refaire par Astra**. |
| 2. Billet de vol qui survit à une erreur de pose | **Corrigé**. Le vol est inscrit dès le billet, la pose est protégée, l'abandon annule le billet et détruit l'avion. | Nouvelle régression dans `essais/demarrage.luau` : « panne de siège : tentative annulée, aucun avion résiduel », puis un lancer normal réussit. |

## Importants

| Point | État | Détail |
|---|---|---|
| 1. Mort, retrait du personnage, remise des commandes | **En partie**. Serveur : `Died` et `CharacterRemoving` annulent la tentative, le saut est rendu au pilote d'origine. | **Fait le 28/12 vers 00 h 40** (branche de nuit, non vu dans le moteur) : sortie unique côté joueur (`restaurer`, appelée en fin de vol, après une erreur de vol et à la réapparition) ; éclosion et boucle de vol protégées par `pcall` ; `Eclosion.nettoyer()` rend la scène, le voile d'écran et le suivi de caméra même après une erreur. Preuve limitée à selene et luau-compile : aucun essai hors Roblox ne fait tourner le code du joueur. **Numéro de vol public : fait le 28/12 à 03 h 40.** Chaque vol reçoit un numéro, redemandé à l'atterrissage ; une demande partie pour un autre vol est refusée (`vol_perime`) sans toucher au vol en cours. Essai de démarrage : numéro périmé refusé puis bonne demande acceptée ; troisième vol sans retour du joueur, posé et crédité une fois par le serveur. En ajoutant le numéro, j'avais cassé ce vol posé d'office (récompense perdue) : vu à la relecture de mon propre changement, aucun essai ne le couvrait ; corrigé, essai et mutation ajoutés. |
| 2. Durée et distances calculées deux fois | **Corrigé le 27/12 au soir** (branche de nuit). `Vol.lancer` calcule une distance par nombre d'anneaux à partir du billet figé et la durée du vol, et les transmet ; `VolClient` les affiche (ancien calcul gardé en secours) ; l'atterrissage trop tôt est jugé sur cette même durée. | Essai de démarrage : la distance créditée est égale à la distance annoncée (vol posé au maximum, puis vol posé avec un anneau). Mutations « liste décalée d'un anneau » et « un anneau crédité comme deux » détectées. Non vu dans le moteur. |
| 3. Frontière des vingt actions | **En partie**. Nombre d'arguments exact par action, `vendreTout` exige `"commun"`, étape de tutoriel entière. | Studio : `acheterAvion(12)` → `id_inconnu`, `lancer(NaN)` → refusé, action inconnue → refusée, `reglage("sons","oui")` → `valeur_invalide`. **Fait le 27/12 au soir** (branche de nuit) : `collecter` public exige la dalle d'encaissement et refuse en vol (`hors_encaissement`) ; l'essai de démarrage contrôle les 21 actions (un argument de trop, un de moins, refus précis, aucun effet d'une demande refusée sur le profil) et échoue si le serveur déclare une action absente de sa liste ; rafale de 40 demandes : 20 freinées, service rétabli. Quatre mutations détectées. Reste : positions (hauteur, santé, tolérances communes client et serveur), à régler dans Studio. |
| 4. Quêtes à minuit, compte à rebours | **Corrigé** côté règles d'appel : le battement renouvelle les quêtes au changement de jour UTC ; l'heure du client a son ancre propre (`Etat.heureServeur`) ; les boutons de palier se mettent à jour sur place. | Non rejoué à minuit : **à vérifier par l'essai « cycle » d'Astra**. |
| 5. Tirage et contexte | **Corrigé le 27/12 au soir** (branche de nuit). Tirage dans [0, 1[ (`NextInteger / 2^24`). Décompte d'amis refait : `IsFriendsWithAsync` (`IsFriendsWith` est marqué déprécié dans la référence Player, consultée le 27/12/2026), une demande par paire de joueurs, amitié connue gardée pendant une panne, décompte dépassé abandonné, trois rappels au plus pour les paires inconnues, secondes écoulées payées à l'ancien taux avant le changement. | Essai de démarrage à trois joueurs : ami compté, une seule demande pour la paire, revenu en hausse, panne sans perte, rappels bornés (6 appels au plus en 300 s), départ. Quatre mutations détectées. Le paiement à l'ancien taux n'a pas d'essai qui le distingue (le battement règle déjà les gains chaque seconde). Non vu dans le moteur réel. |
| 6. Première minute, mise en page | **En partie**. Un seul appui passe l'éclosion (avec un reçu) ; le guide explique l'encaissement (flèche sur la dalle verte) puis l'achat ; l'objectif ne propose plus une place quand l'enclos a des places libres. | Studio : première créature obtenue en deux appuis, sans erreur. Reste : petit écran (cibles de 44 px, jauge, texte sombre sur jaune), à faire avec le simulateur d'appareil. |
| 7. Moulin sur l'axe du premier terrain | **Corrigé**. Les sept repères sont à X = ±228, l'axe de chaque terrain est dégagé sur 16 studs, les pancartes s'affichent des deux côtés. | Lecture du code ; pas encore vu en image. |
| 8. Vignettes de dos, index | **Corrigé** pour l'angle (25°) et l'index (six espèces par zone, une ligne « secrets »). | Reste : marqueur propre aux renards, badges de mutation et de géant. |
| 9. Coût mobile | **En partie**. Les avions exposés n'émettent plus de particules ; un panneau ouvert n'est redessiné que si son contenu change. | Studio : le panneau se reconstruisait chaque seconde d'entraînement et un clic se perdait. Reste : animation des enclos, mesures. |
| 10. Faux positifs de l'essai de démarrage | **Corrigé le 27/12 au soir** (branche de nuit). L'essai lit le résumé reçu par le joueur (avant, cette lecture ne trouvait jamais rien) et juge : lancers comptés, collection, puissance en hausse à la soufflerie, argent en hausse à l'encaissement, coût réel d'un emplacement, fiche enregistrée (lancers, puissance, gains, emplacements, collection, créatures, aucun vol en cours). Action `synchroniser` ajoutée (serveur) et demandée par le joueur resté sans état (trois essais au plus). | `sh avion-papier/essais/mutation-demarrage.sh` : six règles cassées une à une sur une copie, six détectées, jeu intact réussi. 25 lancements de suite réussis. La demande de synchronisation côté joueur n'est pas vue dans le moteur. |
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

## Relecture indépendante du 28/12/2026 (vol côté joueur, version `96c1ffa`)
Trois points relus sur la version citée, puis corrigés en local (rien d'envoyé sur GitHub).

| Point relevé | Constat sur `96c1ffa` | Correction | Preuve |
|---|---|---|---|
| `restaurer` ne détruit pas `AnneauxLocaux` après une erreur, ne remet ni `Effets.vitesse(0)` ni les touches tactiles | **Confirmé.** Le dossier des anneaux n'était détruit qu'en fin de vol normale ; après une erreur il restait dans le monde, les traits de vitesse gardaient leur dernière valeur, et une flèche tactile encore enfoncée restait vraie pour le vol suivant. | Registre de ménage (`Partage/Menage`) : le dossier des anneaux y est inscrit ; `restaurer` le rend, remet les deux touches à faux et la vitesse à zéro, chaque étape protégée. | `essais/client.luau`, scénarios 2, 3, 11, 12 et 13 ; mutations « anneaux », « flèches », « traits de vitesse », « étape en échec » détectées. |
| `Eclosion` : `connexionSaut` non suivie, fuite possible avant son débranchement | **Confirmé.** Une erreur entre sa création et la fin de l'éclosion la laissait branchée. | Elle est inscrite au ménage de l'éclosion comme la scène, le voile et la caméra ; `Eclosion.nettoyer()` rend tout, à la fin comme après une erreur. | Scénarios 4 et 5 (aucune écoute ne reste branchée) ; mutation « écoute de l'appui » détectée. |
| `CharacterAdded` ignore la phase d'éclosion | **Vérifié, pas un défaut.** L'éclosion ne se sert pas du personnage et se termine toujours par `restaurer`, qui lit le personnage du moment. La rendre au milieu laisserait la caméra à moitié reprise. | Aucune ; le choix est écrit dans le code. | Scénario 8 ; mutation « une réapparition coupe l'éclosion en deux » détectée. |

Trouvé en plus en écrivant ces essais : la boucle du décollage (nouvelle, 28/12) touchait encore à la caméra une image après une réapparition ; corrigé avant tout envoi (scénario 6, mutation détectée).

Limites : ces essais tournent dans le moteur simulé, avec l'interface, les effets, les sons, le réseau et les créatures doublés. Ils ne disent rien du rendu ni du comportement réel de Roblox. Au repos, le rattachement de la caméra au nouveau personnage est laissé à Roblox et n'est pas jugé ici. Procédure à suivre dans Studio : `essais/PROCEDURE-STUDIO.md` (rien d'exécuté à ce jour).
