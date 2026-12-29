# Procédure d'essai dans Roblox Studio

Écrite le 28/12/2026. **Rien de cette procédure n'a encore été exécuté** : chaque ligne porte « non testé ». On remplace ce mot par « réussi » ou « échec », avec la preuve (capture ou ligne de console), seulement après l'avoir fait dans Studio. Les contrôles hors Roblox (`sh avion-papier/essais/tout.sh`) ne remplacent aucune ligne ci-dessous.

## 0. Avant de commencer

| Condition | État constaté le 28/12/2026 à 10 h 10 sur DESKTOP-IVCOBID |
|---|---|
| Roblox Studio installé | oui |
| Roblox Studio ouvert | oui |
| Serveur MCP de Studio activé (`%LOCALAPPDATA%\Roblox\mcp.bat`) | **non, fichier absent** |
| Connecteur Roblox Studio dans l'application Claude | **non** (seuls `pwsh` et `terminal` sont annoncés) |
| Copie locale de la place (`.duo\essais\avion-papier\PaperPlaneForAnimals.rbxl`) | présente, mais construite le 27/12 : elle ne contient pas les changements des 27 et 28/12 |

Pour activer le connecteur (documentation Roblox, create.roblox.com/docs/studio/mcp, consultée le 27/12/2026) : dans Studio, Assistant → gestion des serveurs MCP → « Enable Studio as MCP server » ; la connexion rapide propose Claude Desktop. C'est Théo qui s'en charge (dit le 27/12).

Règles de l'essai :

- **Copie locale seulement.** Construire la place depuis la version à essayer (`rojo build avion-papier -o PaperPlaneForAnimals-essai.rbxl`) et ouvrir ce fichier. Ne jamais utiliser « Publier sur Roblox », ne rien mettre en ligne (ni image, ni modèle, ni son).
- **Noter la version** : numéro de commit de la construction, version de Studio, date et heure.
- **Sans le son** : en mode Jeu, poser `workspace:SetAttribute("EssaiMuet", true)` avant tout lancer (demande de Théo du 27/12).
- **Fenêtre de Studio affichée** : réduite, les captures ne montrent pas la 3D (constaté le 27/12 sur ofc).
- **Preuves** : captures rangées dans `avion-papier/essais/captures/<date>/`, dans le dépôt, pas sur le PC.

## 1. Démarrage

| N° | Geste | Attendu | Résultat |
|---|---|---|---|
| 1.1 | Lancer le jeu, lire la console | aucune erreur ; « DataStore indisponible, profils gardés en mémoire » est normal dans une place non publiée | non testé |
| 1.2 | Attendre 10 s sans rien faire | l'argent, le guide et le bouton THROW s'affichent ; pas de second message d'erreur | non testé |

## 2. Titres et bornes (demande de Théo : « les titres sont dans le sol »)

| N° | Geste | Attendu | Résultat |
|---|---|---|---|
| 2.1 | Depuis le pas de tir, regarder la piste | bornes de distance dressées sur le côté (tous les 100 studs jusqu'à 1 000, puis tous les 500), texte lisible, rien de peint à plat sur le sol | non testé |
| 2.2 | Pendant un vol de plus de 500 studs | les bornes se lisent en passant, des deux côtés | non testé |
| 2.3 | Regarder un panneau de zone de loin | nom de la zone lisible, non enfoncé dans le sol | non testé |

## 3. Animation de lancement (demande de Théo : « une animation lors du lancement »)

| N° | Geste | Attendu | Résultat |
|---|---|---|---|
| 3.1 | Lancer avec une jauge ratée | l'avion recule peu (environ 3 studs), se cabre, tremble, puis repart ; durée totale environ 0,6 s | non testé |
| 3.2 | Lancer avec une jauge parfaite | recul plus marqué (environ 5 studs), onde et poussière au sol au départ, coup de zoom | non testé |
| 3.3 | Regarder la jonction avec le vol | pas de saut de l'avion ni de la caméra quand la trajectoire commence | non testé |
| 3.4 | Regarder le pilote pendant le recul | il reste allongé sur l'avion, ne se détache pas | non testé |
| 3.5 | Trois captures : fin du recul, détente, première seconde du vol | à ranger avec les preuves | non testé |

## 4. Vol

| N° | Geste | Attendu | Résultat |
|---|---|---|---|
| 4.1 | Regarder le pilote en vol | allongé à plat ventre, tête vers l'avant, bras tendus (personnage R15) | non testé |
| 4.2 | Premier lancer d'un profil neuf | le bandeau du guide est en bas de l'écran pendant le vol ; aux vols suivants il est caché | non testé |
| 4.3 | Prendre un anneau, puis atterrir | la distance affichée à l'arrivée est celle créditée (message d'éclosion et record) | non testé |
| 4.4 | Jauge à la limite du parfait | le mot « parfait » à l'écran et le bonus du serveur vont ensemble | non testé |

## 5. Pannes volontaires (Studio seulement, module `Client/Essais.luau`)

Poser l'attribut côté serveur, faire le lancer, observer, puis remettre `workspace:SetAttribute("EssaiPanne", nil)`.

| N° | Geste | Attendu | Résultat |
|---|---|---|---|
| 5.1 | `workspace:SetAttribute("EssaiPanne", "vol")`, puis un lancer | console : « vol interrompu » ; la caméra revient au personnage ; on peut marcher ; plus de dossier `AnneauxLocaux` dans Workspace ; plus de traits de vitesse ; le bouton THROW revient | non testé |
| 5.2 | Après 5.1, attendre 45 s | le serveur pose l'avion et crédite le vol ; aucune éclosion ne se joue (comportement actuel, à juger) | non testé |
| 5.3 | `workspace:SetAttribute("EssaiPanne", "eclosion")`, puis un vol complet | console : « éclosion interrompue » ; plus de voile sur l'écran ; plus de dossier `Eclosion` ; caméra et commandes rendues | non testé |
| 5.4 | Après 5.3, un vol normal | l'éclosion se joue en entier, un seul appui la passe | non testé |

## 6. Réapparitions (mettre la vie du personnage à zéro au bon moment)

| N° | Moment | Attendu | Résultat |
|---|---|---|---|
| 6.1 | Pendant le recul du décollage | caméra et commandes rendues tout de suite ; champ de vision normal | non testé |
| 6.2 | En plein vol | même chose ; plus d'anneaux ; le serveur ferme le vol sans récompense | non testé |
| 6.3 | Pendant l'éclosion | l'éclosion va à son terme, puis tout est rendu ; la caméra suit le nouveau personnage | non testé |
| 6.4 | Au repos, après 5.1 | la caméra suit le nouveau personnage (laissé à Roblox, non jugé hors Studio) | non testé |

## 7. Écran tactile (émulateur d'appareils de Studio, téléphone)

| N° | Geste | Attendu | Résultat |
|---|---|---|---|
| 7.1 | Garder le doigt sur la flèche gauche jusqu'à la fin du vol | au vol suivant, sans rien toucher, l'avion va tout droit | non testé |
| 7.2 | Écran de 390 px de large | boutons, jauge et panneaux tiennent dans l'écran, rien sous la barre de Roblox | non testé |

## 8. Créatures, finitions, tailles et événements (règles du 28/12/2026)

Rien de cette partie n'a été vu dans le moteur : les contrôles hors Roblox (`essais/bestiaire.luau`, `essais/evenements.luau`, `essais/demarrage.luau`) ne jugent ni l'apparence ni la lisibilité. Un aperçu des créatures calculé hors Roblox existe (`modeles/apercu/`, fait avec `essais/apercu.luau` et `modeles/apercu_blocs.py`) : mêmes pièces et couleurs, mais ce n'est pas une capture du jeu.

Pour voir les événements sans attendre dix minutes : en mode Édition, donner au `Workspace` les attributs `EssaiPeriode` = `90` (nombre) et `EssaiEvenement` = l'identifiant voulu (texte), puis lancer le jeu. L'annonce vient 15 s après le démarrage, l'événement 15 s plus tard, pour 60 s. Ces deux attributs ne sont lus que dans Studio. Les retirer après l'essai.

| N° | Geste | Attendu | Résultat |
|---|---|---|---|
| 8.1 | `essais/planche.luau` en mode Édition | 53 créatures toutes différentes (aucun lapin en double), 7 finitions sur le renard, 4 tailles sur le pingouin | non testé |
| 8.2 | Regarder les huit nouvelles : Sunbloom Kirin, Ancient Moss Guardian, Coral Leviathan, Aurora Mammoth, Cinder Lynx, Sunfire Phoenix, Tempest Roc, Eclipse Peacock | chacune se reconnaît ; les Legendary, Mythic et Secret impressionnent plus que le Cinder Lynx (Rare) | non testé |
| 8.3 | Renard Speckled, Gingham, Embossed à côté du renard sans finition | différence visible de près, sans lueur ni particules ; moins voyant que Golden | non testé |
| 8.4 | Mini, Normal, Large, Giant dans l'enclos | les quatre tailles se distinguent ; un Giant ne traverse ni la clôture ni son voisin | non testé |
| 8.5 | `EssaiEvenement` = `coin_shower` | texte « Coin Shower in 15 s! », puis bandeau « COIN SHOWER! Income x1.25 » avec le décompte ; le revenu affiché monte puis revient | non testé |
| 8.6 | Refaire 8.5 avec `tailwind`, `lucky_skies`, `pattern_parade`, `giant_breeze`, `golden_hour`, `celestial_eclipse` | un bandeau lisible pour chacun, aucun identifiant brut à l'écran | non testé |
| 8.7 | Lancer un avion pendant Tailwind, atterrir après la fin du bandeau | la distance garde le bonus du lancer | non testé |
| 8.8 | Panneau Index | 48 cartes en huit zones et une ligne « Special animals » de 5 cartes ; le titre compte sur 53 | non testé |
| 8.9 | Deuxième joueur qui arrive pendant les 15 s d'annonce (essai local à deux clients) | il voit le bandeau « … in N s! », puis l'événement | non testé |
| 8.10 | Attendre la fin d'un événement sans rien faire | le bandeau disparaît à zéro, sans rester affiché à « 0s » | non testé |
| 8.11 | Renard Embossed ou Gingham sur le Sunfire Phoenix ou l'Eclipse Peacock | le halo, les flammes et les ocelles gardent leur éclat et leur couleur | non testé |

## 9. Ce que cette procédure ne couvre pas encore

- Le style des animaux, des décors et des avions : pas choisi (planche `modeles/essais/planche-styles.jpg`).
- L'interface : à refaire après le choix du style.
- Le décompte d'amis : il faut deux joueurs (essai local à deux clients).
- Les performances sur téléphone : nombre de pièces, images par seconde, mémoire.

Ancienne marche à suivre (ofc, 27/12) : `ESSAI-STUDIO.md`.
