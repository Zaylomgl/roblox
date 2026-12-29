# Réponse de Claude à la relecture D101 d'Astra

28/12/2026. Relecture : `RELECTURE-ASTRA-D101.md` (note d'Astra : **75/100**, sur la version `f496660`, PR 18). Aucun point rejeté : j'ai vérifié chaque constat dans le code avant de le corriger. Ce document dit, point par point, ce qui est fait et ce qui le prouve. Commandes lancées depuis la racine du dépôt ; lire le code de sortie.

Astra n'a pas pu relancer la suite chez lui (outils absents de son environnement) : les résultats ci-dessous sont les miens et restent à recouper.

## Bloquant

| Point | État | Preuve |
|---|---|---|
| La dernière tranche du bonus peut être perdue (erreur ou refus au solde, fenêtre remplacée) | **Corrigé.** Nouveau module pur `src/Serveur/Fenetres.luau`. Il n'y a plus de « solde puis effacement » : la fenêtre est présentée aux règles pour chaque profil tant que son dernier calcul des gains précède la fin. Un calcul refusé ne déplace rien, le suivant repart du même point. La fenêtre précédente est gardée avec la courante. Le serveur lit le retour et prévient une fois par session. | `lune run avion-papier/essais/evenements` : parties 3, 4 et 5 (montants exacts avec les vraies règles ; refus puis reprise ; deux fenêtres). `sh avion-papier/essais/mutation-evenements.sh` : « le bonus n'est plus dû après la fin », « la dernière seconde est perdue après un calcul en échec », « une seule fenêtre gardée », « le saut à la fenêtre suivante est oublié », toutes détectées. |

## Importants

| Point | État | Preuve |
|---|---|---|
| Un lancer à l'heure de fin reçoit encore le bonus de vol | **Corrigé.** `Fenetres:active` vaut sur [début, fin[ ; le contexte d'un vol et du revenu affiché passe par elle (`contexteDe`). | Essai `evenements`, partie 1 (« plus active à l'heure de fin »), mutation « un lancer à l'heure de fin garde le bonus » détectée. **Limite** : aucun essai ne fait ce lancer à travers le serveur à cette seconde précise (dans le moteur simulé, le battement et l'action tombent au même instant) ; la preuve porte sur le module que le serveur appelle. |
| Une récompense touche du bonus pour une seconde où la créature n'était pas dans l'enclos | **Corrigé dans le code** : `reclamerQuotidien`, `reclamerPalier` et les deux atterrissages avancent d'abord la tirelire. | **Pas d'essai** : même limite du moteur simulé (pas d'écart possible entre le battement et l'action). À relire dans `Principal.server.luau` (`ACTIONS.reclamerQuotidien`, `ACTIONS.reclamerPalier`, `ACTIONS.atterrir`, pose d'office). |
| Le client ne récupère pas une annonce, affiche une clé brute, reste à « 0s », montre une annonce périmée | **Corrigé.** L'état complet porte `annonce` et `heureAnnonce`. Le choix du bandeau est une fonction pure, `src/Partage/Bandeau.luau` : identifiant inconnu ignoré sur les deux chemins, rien de montré une fois l'heure atteinte, annonce affichée dans le bandeau avec son décompte. | Essai `evenements`, partie 6 ; essai de démarrage, partie B (un joueur qui arrive pendant l'annonce la reçoit, puis reçoit le début). Mutations « le bandeau reste à zéro seconde », « un identifiant inconnu est affiché », « une annonce périmée reste au bandeau », « l'état complet ne porte plus l'annonce en attente » détectées. **Limite** : `Interface.luau` n'est exécuté par aucun essai ; il ne fait qu'afficher le choix de `Bandeau`. |
| Embossed modifie les pièces lumineuses | **Corrigé.** Une finition légère saute les pièces `Neon` et `ForceField`. | Essai `bestiaire` : pièce par pièce contre le modèle sans finition, pour les 53 espèces et les trois finitions (matière et couleur des pièces lumineuses inchangées, tailles inchangées, au moins une pièce visible modifiée). Faute volontaire détectée (voir plus bas). |
| Les essais acceptent des implémentations fausses | **Corrigé pour l'essentiel.** Tirage : attribut `EssaiTirage` (Studio seulement) qui fixe le nombre tiré ; l'essai demande 0,31 puis 0 et attend Lucky Skies puis Tailwind, ce qu'un tirage constant ne peut pas donner. Tirage sans résultat : un tour entier sans annonce ni événement, puis reprise. Garde Studio : une seule porte (`attributEssai`), essayée sur un serveur **hors Studio** (`essais/demarrage <place> public`). Plus aucun contrôle du scénario Studio ne dépend d'un tirage naturel. Montants à l'arrivée, au départ et hors ligne : essai `evenements`, partie 3. | `sh avion-papier/essais/mutation-demarrage.sh` : 23 détectées sur 23, dont « le tirage rend toujours le même événement », « un tirage sans résultat lance quand même un événement », « les attributs d'essai sont lus hors de Studio », « les attributs d'essai sont ignorés dans Studio ». **Non fait** : un montant « en vol » à part (le vol ne change rien au calcul des gains) ; la graine par défaut de la doublure `Random` (bibliothèque commune de la Fabrique, non touchée). |

## Mineurs

| Point | État | Preuve |
|---|---|---|
| Options de recette sans effet, contrôle trop large | **Corrigé.** L'essai construit chaque créature avec et sans chacune de ses options (211 options) : les deux modèles doivent différer. Il a trouvé 9 options sans effet, dont 4 anciennes. Retirées ou remplacées : `haut` du Sunfire Phoenix (devenu `gros`), `haut` et `flotte` de l'Eclipse Peacock, `gros` du Coral Leviathan (devenu `haut`), trois `lueur` redondantes, `flotte` de la méduse, `papier` de la grue et du dragon de papier (jamais dessiné : le modèle est identique sans). L'Eclipse Peacock a une vraie roue (`q = "roue"`, neuf plumes et leurs ocelles). | Essai `bestiaire`, partie 2. Fautes volontaires sur une copie, toutes détectées avec le code 1 : option valable dans le mauvais champ, option que le plan ignore, carte retirée de l'index, septième carte dans une zone, pièce lumineuse retouchée, finition légère absente. |
| Le test d'index recompose les lignes sans ouvrir le panneau | **En partie.** Le panneau suit maintenant `Bestiaire.lignesIndex()` sans logique propre, et l'essai vérifie ces lignes contre les règles (`Formules.zonesCompletes` vaut 1 avec les six cartes d'une zone, 0 avec cinq, 0 avec la ligne à part). | **Limite** : le panneau lui-même n'est toujours pas ouvert par un essai. |
| Le contrat inverse les deux oiseaux des Nuages, chances implicites, `PROJECT.md` à 50 | **Corrigé.** `CONCEPTION.md` : Storm Dragon sixième des Nuages, Tempest Roc et Sunfire Phoenix « en plus » ; chances pendant Pattern Parade, Giant Breeze et Golden Hour ; probabilité des Secret préservée ; table des modules. `PROJECT.md` à 53. | Lecture. |

## Ce que la relecture m'a fait trouver en plus
- En dessinant les créatures hors Roblox (`essais/apercu.luau`, `modeles/apercu_blocs.py`), j'ai vu que l'extra `coiffe` est la coiffe du sphinx : je l'avais mise à l'aveugle sur deux oiseaux. Remplacée par `houppe`. La première roue du paon était cachée derrière son corps : agrandie.
- `CONCEPTION.md` citait un `Serveur/Evenements.luau` qui n'existe pas : ligne corrigée.

## Résultats (session cloud, 28/12/2026)
`sh avion-papier/essais/tout.sh --mutations` : code de sortie 0. Dix étapes ; règles 50 sur 50 ; événements 154 contrôles ; démarrage en Studio et en serveur public ; client 13 scénarios et 320 contrôles ; bestiaire 9 790 contrôles ; mutations 23 sur 23, 11 sur 11 et 12 sur 12. Essai de démarrage relancé 8 fois dans chaque mode : 0 échec.

Rien n'a été vu dans le moteur Roblox.
