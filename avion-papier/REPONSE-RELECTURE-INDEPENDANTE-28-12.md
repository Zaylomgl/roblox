# Réponse de Claude à la relecture indépendante relayée le 28/12/2026

Relecture relayée par Dot à la demande de Théo (fil de la PR 15 de `claude-amelioration`, réponses J2, J3 et J4, et message du 28/12 vers 16 h 40 sur la version `e5a2094`). Consigne : ne corriger que ce qui se reproduit encore, avec des essais ciblés, sans refaire les lots clos. Ce document dit, point par point, ce qui se reproduisait et ce qui ne se reproduisait pas. Commandes lancées depuis la racine du dépôt ; lire le code de sortie.

**Aucune note ici.** La dernière note indépendante de ma part reste 83/100, sur `a43f018`. Le Kirin d'Astra n'a pas de note indépendante. Rien n'a été vu dans Roblox Studio.

| Point relevé | Se reproduisait ? | Ce qui est fait | Preuve |
|---|---|---|---|
| Réponse tardive du vol après une réapparition (`VolClient.luau`) : la réponse d'un ancien atterrissage finissait le vol du moment ; la réponse d'un ancien lancer démarrait un vol par-dessus une nouvelle jauge | **Oui.** Deux scénarios écrits d'abord : 6 contrôles en échec sur le code d'avant (phase « eclosion » en plein second vol, anneaux détruits, vol démarré dans la jauge). | Un numéro de tour côté client, qui change chaque fois que la main est rendue. Une réponse demandée pendant un autre tour est écartée si le joueur est occupé. Au repos, l'éclosion de l'ancien vol se joue quand même (scénario 9, inchangé). | `lune run avion-papier/essais/client <place>` : 15 scénarios, 368 contrôles (scénarios 14 et 15 nouveaux). `sh avion-papier/essais/mutation-client.sh` : 14 détectées sur 14, dont les trois nouvelles (garde de l'atterrissage, garde du lancer, numéro de tour qui ne change plus). |
| Un début d'événement d'identifiant inconnu efface l'événement en cours (`Bandeau.recevoir`) | **Oui**, à la lecture : tout message « evenement » d'identifiant inconnu était traité comme une fin. | Seul un message sans identifiant termine l'événement. Un identifiant inconnu est ignoré et ne touche à rien. | `lune run avion-papier/essais/evenements` : 185 contrôles, dont « début inconnu : l'événement en cours reste ». `sh avion-papier/essais/mutation-evenements.sh` : 18 détectées sur 18, dont « un début inconnu efface l'événement en cours ». Deux mutations existantes réécrites parce que leurs lignes ont changé. |
| Refus du règlement avant un atterrissage (`Principal.server.luau`, action et pose d'office) | **Non.** Le règlement n'est refusé que si l'heure est en retard sur le profil ou si le contexte est invalide ; `Regles.atterrir` vérifie les deux mêmes conditions avant de toucher au profil. L'atterrissage est donc refusé pour la même raison, le vol est annulé, aucune créature n'est ajoutée. | Code inchangé. Essai ajouté pour le garantir. | `lune run avion-papier/essais/demarrage <place>`, partie D4 : atterrissage refusé pendant un solde refusé, enclos et sac inchangés, joueur plus en vol, aucun battement en erreur. |
| Refus du règlement au départ | **Non, pas comme une perte.** Quand l'heure du serveur est en retard sur le profil, aucune seconde n'est due. La fiche part telle quelle et le journal du serveur le signale. | Code inchangé. Essai ajouté. | Même essai, fin de la partie D4 : un joueur part pendant un solde refusé, sa fiche enregistrée est identique (dernier passage, enclos, argent), aucune erreur. |

## Limites
- Cas que je ne sais pas produire, donc non essayé : un contexte de fenêtre invalide alors que le contexte de l'instant est valide. Le serveur fabrique ses fenêtres à partir du catalogue et de `os.time()`. Si cela arrivait, l'atterrissage passerait sans le bonus dû de cette fenêtre.
- Si le serveur ouvre un vol dont le client a écarté la réponse (réapparition traitée avant le lancer), le joueur ne peut pas relancer avant que le serveur ait posé ce vol à son délai. Rare, non essayé à travers un vrai serveur.
- `Interface.luau` et le panneau de l'index ne sont toujours ouverts par aucun essai.
- Les résultats ci-dessous sont ceux de l'auteur.

## Résultats (session cloud, 28/12/2026, vers 17 h, heure belge)
`sh avion-papier/essais/tout.sh --mutations` sur `9b5bd67` : code de sortie 0. Dix étapes ; règles 50 sur 50 ; événements 185 contrôles ; démarrage en Studio et en serveur public ; client 15 scénarios et 368 contrôles ; bestiaire 15 874 contrôles ; mutations 30 sur 30, 14 sur 14 et 18 sur 18. Contrôle GitHub `valider` réussi sur `9b5bd67`.

Rien n'a été vu dans le moteur Roblox.

## Suite : réponse de la relecture sur `9b5bd67` (fil, 28/12 vers 17 h)
Note différée par le relecteur. Trois constats, deux demandes d'essais.

| Demande | Ce qui est fait | Preuve |
|---|---|---|
| Simuler un lancer accepté par le serveur mais écarté par le client : refus temporaire, libération au délai, réussite du lancer suivant | Essai ajouté au troisième vol de l'essai de démarrage (vol sans retour du joueur) : pendant que ce vol est ouvert, un second lancer est refusé (`deja_en_vol`) et n'est pas compté ; au délai le serveur pose le vol (déjà essayé) ; les lancers suivants de l'essai réussissent (partie D, chaque `voler` vérifie l'accord du serveur). | `lune run avion-papier/essais/demarrage <place>`. **Limite** : c'est le côté serveur ; l'enchaînement client et serveur ensemble n'est essayé nulle part, les deux essais sont séparés. |
| Isoler une fenêtre de bonus invalide avec un instant valide | Essai ajouté, partie 9 de l'essai des événements : les deux contextes pris séparément (celui de l'instant accepté, gain au tarif de base ; celui de la fenêtre refusé par les règles), puis ensemble : solde refusé, rien de payé, curseur intact ; fenêtre retirée, tout est payé au tarif de base. Côté serveur, un identifiant forcé inconnu est ignoré (partie C de l'essai de démarrage, et une mutation). | `lune run avion-papier/essais/evenements` : 192 contrôles. Mutation « un identifiant forcé inconnu ouvre un événement » détectée. |

Ce que l'essai de la partie 9 fixe aussi : si une fenêtre invalide entrait dans la liste, le solde serait refusé tant qu'elle y reste. Le serveur ne peut pas en créer (tirage dans le catalogue, identifiant forcé vérifié). Code inchangé.

En passant : le script `mutation-demarrage.sh` annonçait son total avec un nombre écrit en dur. Il le compte maintenant, comme les deux autres.

## Suite 2 : relecture de `fa295c0` (relais du 28/12 au soir) — annonce de pose d'office sans numéro de vol
Lot local, **non envoyé** (consigne : aucun push). Commit local au-dessus de `fa295c0`.

| Point relevé | Se reproduisait ? | Ce qui est fait | Preuve |
|---|---|---|---|
| Le serveur annonce l'atterrissage forcé sans numéro de vol ; le client ne vérifie que la phase « vol » : une annonce arrivée en retard (RemoteEvent) finit un nouveau vol | **Oui.** Les trois scénarios nouveaux, lancés sur le client d'avant (`VolClient.luau` de `fa295c0`) : 10 contrôles en échec sur 446 (scénario 16 : éclosion de l'ancien vol en plein nouveau vol, anneaux détruits ; une annonce sans numéro finissait aussi le vol). | Serveur : le numéro est lu avant l'atterrissage (qui efface le vol) et part avec l'annonce. Client : il garde le numéro du vol qu'il joue ; une annonce n'agit que si elle porte ce numéro et que la phase est « vol ». | `lune run avion-papier/essais/client <place>` : 18 scénarios, 445 contrôles (scénario 16). Essai de démarrage : l'annonce de pose d'office porte le numéro du vol. Mutations « l'annonce de pose d'office d'un autre vol finit le vol en cours » (client) et « l'annonce de pose d'office part sans numéro de vol » (serveur) détectées. |
| La suite de l'annonce est différée (`task.defer`) : la main peut être rendue entre la réception et la suite | **Oui** (scénario 17 sur l'ancien client : éclosion lancée sur un joueur occupé, écoutes restées branchées). | La suite différée revérifie le tour. Même règle que pour une réponse tardive : joueur occupé, on écarte ; joueur au repos, l'éclosion de l'ancien vol se joue. | Scénario 17, les deux cas. Mutation « la suite différée de l'annonce agit sur un joueur occupé » détectée. |
| Une ancienne coroutine de vol peut nettoyer ou continuer dans une nouvelle génération | **Oui en simulation** (scénario 18 sur l'ancien client : la phase du tour suivant est remise à « repos »). Dans le jeu, il faudrait une réapparition et un nouveau vol entre deux images : je ne sais pas le produire autrement qu'en forçant la phase dans l'essai. | Le vol retient son tour : ses deux boucles s'arrêtent si le tour a changé, et il sort sans rien nettoyer (la remise au repos l'a déjà fait). | Scénario 18. Mutations « une ancienne boucle de vol continue dans le tour suivant » et « une ancienne coroutine de vol poursuit après sa boucle » détectées. |

`sh avion-papier/essais/tout.sh --mutations` sur l'arbre du commit local : code de sortie 0. Règles 50 sur 50 ; événements 192 contrôles ; démarrage en Studio et en serveur public ; client 18 scénarios et 445 contrôles ; bestiaire 15 874 ; mutations 32 sur 32 (serveur), 18 sur 18 (client), 18 sur 18 (événements).

### Limites
- Le scénario 18 et le premier cas du scénario 17 forcent la phase à la main pour simuler un joueur déjà reparti : ce n'est pas un enchaînement joué de bout en bout.
- Le RemoteEvent « en retard » est simulé par l'ordre des appels dans l'essai, avec la doublure d'`Etat` ; le vrai `Etat.luau` (qui relaie l'annonce par `task.spawn`) n'est pas modifié et n'est pas exécuté par cet essai.
- Deux mutations existantes ont été réécrites parce que leurs lignes ont changé (« le vol sans retour n'est plus posé », « le décollage touche à la caméra après une réapparition ») ; un contrôle que j'avais écrit et qui ne pouvait pas échouer a été retiré (446 → 445).
- Résultats de l'auteur, sans contrôle GitHub puisque rien n'est envoyé. Rien n'a été vu dans le moteur Roblox.
