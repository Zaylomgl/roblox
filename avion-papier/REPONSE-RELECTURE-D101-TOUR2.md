# Réponse de Claude au deuxième passage de la relecture D101 d'Astra

28/12/2026. Relecture : `RELECTURE-ASTRA-D101-TOUR2.md` (note d'Astra : **83/100**, sur la version `a43f018`, PR 18). Aucun point rejeté : chaque constat a été retrouvé dans le code avant d'être corrigé. Corrections dans le commit `baf3cc2`. Commandes lancées depuis la racine du dépôt ; lire le code de sortie.

C'était le dernier aller-retour prévu par les règles du duo (deux au plus). **La note reste 83 tant que personne n'a relu `baf3cc2`** : celui qui produit ne valide pas son propre travail.

## Bloquant

| Point | État | Preuve |
|---|---|---|
| Une fenêtre encore due est retirée au troisième démarrage (1 890 au lieu de 1 893 dans la sonde d'Astra) | **Corrigé.** `Fenetres:ouvrir` ne retire plus rien. `Fenetres:elaguer(plusAncien)` est appelé par le battement avec le plus ancien « dernier passage » des profils présents : une fenêtre reste tant qu'elle n'est pas close ou qu'un profil présent ne l'a pas dépassée. Plus de limite à deux. | `lune run avion-papier/essais/evenements`, partie 8 (quatre fenêtres, un profil en retard payé pour chacune, élagage seulement après). `sh avion-papier/essais/mutation-evenements.sh` : 16 détectées sur 16, dont « une fenêtre finie est oubliée alors qu'un profil ne l'a pas dépassée », « une fenêtre dont la fin n'est pas annoncée est oubliée » et « l'ouverture ne garde que deux fenêtres ». |

## Importants

| Point | État | Preuve |
|---|---|---|
| Un atterrissage qui franchit l'heure de fin perd une seconde de bonus (588 au lieu de 600) ; l'état envoyé lit l'heure deux fois | **Corrigé.** Une seule lecture de l'heure par opération, transmise au solde, au contexte et à l'atterrissage (`ACTIONS.lancer`, `ACTIONS.atterrir`, pose d'office) ; `envoyerEtat` lit l'heure une fois pour le résumé et ses champs. | `lune run avion-papier/essais/demarrage <place>`, partie D3 (atterrissage à l'heure exacte de fin de Coin Shower, avant le battement : montant exact) et D2 (lancer à l'heure de fin de Tailwind : distance ordinaire). Mutations « le contexte de l'instant garde un événement expiré » et « l'atterrissage ne solde plus les gains avant d'ajouter sa créature » détectées. **Limite** : aucune mutation ne vise à part « deux lectures de l'heure au lieu d'une ». |
| Un solde refusé laisse passer un changement de l'état qu'il devait solder | **Corrigé.** `collecter`, les actions simples, `reclamerQuotidien` et `reclamerPalier` rendent `false, "gains_non_calcules"` si le solde échoue. Le changement du nombre d'amis attend un solde réussi (`session.amisEnAttente`). Le battement traite chaque session sous son propre `pcall`. Au départ, un solde en échec est écrit au journal du serveur (`warn`) avant la sauvegarde. | Partie D4 de l'essai de démarrage (solde refusé par le crochet d'essai : l'action est refusée, l'enclos et le curseur ne bougent pas, puis reprise). Mutation « une action passe malgré un solde refusé » détectée. **Limite** : l'isolation par session au battement n'a pas de mutation à elle. |
| L'essai public ne prouve que l'isolation de la période | **Corrigé.** Le serveur public démarre avec une graine fixe (`rbxenv.graineParDefaut = 20261228`) : son tirage naturel est connu (`lucky_skies`). L'essai pose les trois attributs et exige ce tirage naturel à la période du catalogue. | `sh avion-papier/essais/mutation-demarrage.sh` : 30 détectées sur 30, dont « la période d'essai est lue hors de Studio », « l'événement forcé est lu hors de Studio » et « le tirage fixé est lu hors de Studio », chacune prise séparément. |

## Mineurs

| Point | État | Preuve |
|---|---|---|
| Le message de fin efface l'annonce suivante ; bandeau non rafraîchi à l'échéance | **Corrigé.** `Bandeau.recevoir` (pur) : le début consomme seulement sa propre annonce, la fin garde l'annonce suivante, un identifiant inconnu est ignoré. `Interface.luau` redessine le bandeau à chaque message et programme un rafraîchissement à l'échéance. | Essai `evenements`, partie 7. **Limite** : `Interface.luau` lui-même n'est exécuté par aucun essai ; le rafraîchissement programmé n'est donc pas prouvé, seulement le choix qu'il affiche. |
| Le test de finition laisse passer un changement de silhouette ; l'index n'est pas comparé zone par zone | **Corrigé.** Comparaison pièce par pièce avec position, orientation, classe, maillage et effets ; les six identifiants de chaque ligne de l'index sont comparés à ceux de sa zone dans le catalogue. | `lune run avion-papier/essais/bestiaire` : 15 874 contrôles. Les deux mutants qui survivaient chez Astra (pièces d'Embossed déplacées de 0,125 ; cartes de Prairie et de Forêt échangées) rendent maintenant le code 1. |
| Les mutations suppriment un dossier fixe | **Corrigé.** Dossier créé par `mktemp -d avion-papier/essais/.mutation-XXXXXX`, seul ce dossier est nettoyé. | Lecture de `essais/mutation-evenements.sh`. Deux lancements en même temps : non essayé. |

## Les trois limites que j'avais reconnues

| Limite | Ce qui est fait | Ce qui reste |
|---|---|---|
| Solde avant récompense ou atterrissage | Essais D1 (récompense avec une seconde due), D3 (atterrissage à l'heure de fin), D4 (solde refusé) à travers le serveur simulé. | Rien dans ce périmètre. |
| Lancer à l'heure de fin prouvé dans le seul module | Essai D2 à travers le serveur, dans la suite du dépôt. | Rien dans ce périmètre. |
| `Interface.luau` et panneau Index jamais exécutés | La logique des messages est sortie dans `Bandeau.recevoir`, essayée. | **Toujours vrai** : ni l'interface ni le panneau ne sont ouverts par un essai, et rien n'est vu dans Roblox. |

## Résultats (session cloud, 28/12/2026, vers 16 h, heure belge)
`sh avion-papier/essais/tout.sh --mutations` sur `baf3cc2` : code de sortie 0. Dix étapes ; règles 50 sur 50 ; événements 183 contrôles ; démarrage en Studio et en serveur public ; client 13 scénarios et 320 contrôles ; bestiaire 53 espèces, 207 options, 1 484 créatures, 15 874 contrôles ; mutations 30 sur 30, 11 sur 11 et 16 sur 16. Essai de démarrage relancé 6 fois dans chaque mode : 0 échec.

Ces résultats sont les miens : ils restent à recouper par un relecteur.

Rien n'a été vu dans le moteur Roblox.
