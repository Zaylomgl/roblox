# D86 — Relecture du jeu « avion en papier »

**Astra · 27 décembre 2026 · version de Claude [6e47e4d](https://github.com/Zaylomgl/roblox/tree/6e47e4d4204d7223e48c044492997c3a8aec1f0d/avion-papier) · 26/100 prouvés.** Le seuil de présentation à Théo est de 85 avec chaque ligne A et B au-dessus de zéro. **Deux blocages reproduits hors Studio** justifient à eux seuls de différer la présentation. Le serveur peut faire jouer sans jamais persister la partie, et une erreur pendant l’installation du siège peut interdire tout nouveau lancer.

[1. Jauge](#jauge) · [2. Relecture](#relecture) · [3. Feuille de notes](#notes) · [4. Enclos](#enclos) · [5. Cinq priorités](#priorites) · [Preuves reproductibles](#preuves)

J’ai évalué l’assemblage poussé par Claude. Les lignes citées renvoient à **6e47e4d**, sauf mention « D86 ». Le commentaire de `Interface:217–218` mentionne un premier constat dans Studio. Aucune série de captures ou de chronométrages correspondante n’accompagne cette version. Les chemins sont relatifs à `avion-papier/`. Les noms de modules désignent les fichiers `.luau` de `src/Serveur/`, `src/Client/` ou `src/Partage/`. Les extraits sont des propositions locales pour Claude. Les fragments indiquent les endroits à corriger. Il faut définir les aides avant leur premier appel et étendre les types Luau associés. Aucun fichier de Claude n’a été modifié. Les essais supplémentaires chargent les sources en mémoire. La physique, le rendu, les performances réelles et les commandes restent **à vérifier (Studio)**.

<a id="jauge"></a>

## 1. Désaccord B1 — avis pour Théo

> Je retire ma demande de juger la jauge à l’arrivée du message en V1. La fenêtre parfaite dure 27 ms et une erreur de synchronisation de 50 ms suffit à faire perdre le « PERFECT ».<br>
> Gardons la jauge locale, la durée et les gains bornés côté serveur et des mesures anonymes sur 50 vols, sans sanction automatique. Un score plausible reste une déclaration.

`REPONSE-CLAUDE.md:9,31` invoque 50 à 200 ms. J’utilise ces décalages pour tester l’argument, sans les présenter comme des latences mesurées. Avec `VolClient:80–82,372–379`, `q(t) = 1 − |cos(3,7t)|`. Le premier centre arrive à π/7,4 ≈ 0,425 s. La largeur `2 asin(0,05) / 3,7` vaut 0,027 s, moins qu’une image à 30 Hz. Un centre jugé 50 ou 200 ms trop tard vaut respectivement **0,816 et 0,326**. Même avec une horloge partagée, l’heure d’arrivée ne prouve pas l’heure du geste. Mesurer aussi la réussite à 30 et 60 Hz avant d’ajuster la vitesse de la jauge.

La solution de Claude reste incomplète. `Principal.server:286–292` regarde le cumul à vie après 50 lancers, une seule fois par session au-delà de 90 %, avec le nom du joueur. Aucun cumul d’anneaux. Les trois premiers parcours sont centrés (`VolClient:175–182,257–261`). À qualité exactement 0,95, les lignes 197, 377, 386 et 389 félicitent le joueur, tandis que `Regles:198` et `CONCEPTION.md:28` demandent strictement plus. Je propose ce changement aux quatre comparaisons client et ce suivi serveur par blocs de 50 retours volontaires réussis, hors initiation. Conserver la qualité bornée du départ avant de consommer le ticket.

```lua
-- VolClient, lignes 197, 377, 386 et 389
local parfait = qualite > 0.95

-- Principal.server, lignes 282–295, après succès, avec les valeurs figées du vol
if p.lancers > 3 then
    local b = session.bloc or { n = 0, parfaits = 0, pris = 0, proposes = 0 }
    b.n += 1
    b.parfaits += if qualiteDuVol > 0.95 then 1 else 0
    b.pris += math.clamp(math.floor(anneaux), 0, maximumDuVol)
    b.proposes += maximumDuVol
    session.bloc = b
    if b.n == 50 then
        print("Bilan de 50 vols", b.parfaits, b.pris, b.proposes)
        session.bloc = nil
    end
end
```

<a id="relecture"></a>

## 2. Relecture par gravité

### Bloquant 1 — Une panne au démarrage fait perdre toute la séance

**`src/Serveur/Principal.server.luau:44–72,210–221,237–246`, `REPONSE-CLAUDE.md:13`.** Une seule erreur de `GetAsync("__essai")` choisit le magasin en mémoire pour tout le serveur. Aucune condition ne limite ce choix à Studio. Le chargement réussit ensuite sur une table vide et le refus protecteur de la ligne 220 ne joue jamais. Dans [l’essai magasin](#essais), `studio=false`, panne uniquement pendant le démarrage, service rétabli avant l’arrivée, un vol réussi, départ et fermeture. **Zéro écriture persistante, aucune fiche.** Le risque prouvé est la perte de la nouvelle progression. Cet essai ne montre aucun écrasement d’une ancienne fiche.

Supprimer la lecture de sonde. Réserver la mémoire à un choix local explicite dans Studio. Laisser `Sauvegarde:94–169` appliquer ses tentatives sur la vraie clé. Si même l’acquisition du service échoue, fermer l’accès à la session. À la perte de verrou, retirer immédiatement le droit de jouer, puis déconnecter. Au départ, observer le résultat sans lancer une seconde écriture concurrente (`Sauvegarde:210–257` gère la libération différée).

```lua
-- Principal.server, remplacer les lignes 59–72
local essaiSansSauvegarde = false
local magasin
if game:GetService("RunService"):IsStudio() and essaiSansSauvegarde then
    magasin = magasinMemoire()
else
    local ok, store = pcall(function()
        return DataStoreService:GetDataStore("Profils_v1")
    end)
    if ok then magasin = store end
end
-- Ligne 80, extraire le tableau d'options existant sans en changer les rappels.
local sauvegarde = magasin and Sauvegarde.nouveau(magasin, options)
-- En tête d'arrivée, avant la ligne 187
if not sauvegarde then
    joueur:Kick("Data unavailable. Please rejoin in a minute.")
    return
end
-- Ligne 246, une seule demande de clôture
if not sauvegarde:sauvegarder(cleDe(joueur), session.profil, true) then
    warn("Sauvegarde de départ en attente de confirmation")
end
```

**Critère de reprise** — Rejouer l’essai en panne transitoire puis durable, avec une fiche déjà présente. Exiger sa progression exacte ou un refus de connexion. Refaire aussi l’essai de fermeture avec un profil encore en jeu.

### Bloquant 2 — Un ticket peut survivre sans avion suivi ni délai

**`src/Serveur/Vol.luau:33–60,74–118,129–140`, `Principal.server:178–184,375–400`.** `Regles.preparerLancer` écrit `profil.vol` avant la construction du modèle. `vols[joueur]` et le délai de 45 s arrivent après `Seat:Sit`. Le gestionnaire d’erreur répond `erreur_interne` sans annuler cette réservation. Dans [l’essai siège](#essais), j’ai fait lever une exception à la doublure de `Sit`. À 46 s, le saut est encore à 0, l’avion existe, un nouvel essai renvoie `vol_en_cours`. Le modèle reste même après le départ. L’injection prouve le défaut de reprise, sans présumer la fréquence d’une exception réelle.

Enregistrer le vol dès la réservation. Isoler l’installation et la clôture. Ne nettoyer que la tentative en cause, y compris si une nouvelle tentative ou une réapparition a eu lieu. Restaurer le pilote d’origine et détruire le modèle dans deux opérations indépendantes. Au retour, une erreur d’affichage ou d’annonce ne doit ni annuler un gain validé ni le faire rejouer.

```lua
-- À définir avant Vol.lancer, à réutiliser lors d'une erreur de clôture.
local function interrompre(joueur, profil, vol)
    if vols[joueur] ~= vol then return end
    if profil.vol and profil.vol.ticket == vol.lancer then
        Regles.annulerLancer(profil)
    end
    nettoyer(joueur, false)
end

-- Vol, après la ligne 77. Extraire les lignes 79–108 dans installer.
local vol = { lancer = lancer, pilote = humanoide,
    personnage = joueur.Character, debut = os.clock() }
vols[joueur] = vol
local okPose, depart = pcall(installer, joueur, profil, vol, indice)
-- Dans installer, faire vol.avion = avion dès la création, avant de le parenter.
if not okPose or not depart or vols[joueur] ~= vol then
    if vols[joueur] == vol then interrompre(joueur, profil, vol) end
    return false, "installation_interrompue"
end
vol.debut = os.clock()
-- Conserver le délai des lignes 113–117, protégé par l'identité de vol.
-- Dans la réponse, utiliser vol.avion et depart renvoyé par installer.
```

Dans `nettoyer`, garder la référence locale avant de vider le registre, déconnecter les signaux et garantir la destruction même si le pilote n’existe plus. Dans `Principal.server:282–296,375–383,387–400`, protéger aussi la clôture forcée, isoler `envoyerEtat` après succès et prévoir une resynchronisation du résumé. Ne jamais annuler un vol valide à cause du refus d’une autre action. Régression attendue pour l’essai siège après rétablissement du siège, zéro reste, pilote restauré et relance acceptée.

### Important 1 — Mort, interruption, réplication de l’avion et remise des commandes

**`Principal.server:165–184,202–208,237–247`, `Vol:33–60,100–117`.** [Essai cycle](#essais) — sans retour du client, un vol est bien crédité une fois à 45 s avec zéro anneau. Au départ pendant le vol suivant, le profil est libéré, sans ticket ni récompense additionnelle. Mettre la santé à zéro laisse l’avion présent jusqu’au signal `CharacterAdded`. Ce n’est pas une simulation complète de la mort. Aucune écoute de `Died` ni de `CharacterRemoving`. La réapparition est réglée à 1 s (`default.project.json:42–44`). Un retour entre le décès et la réapparition peut viser le personnage défunt. `nettoyer` cherche le pilote **actuel** et peut restaurer le saut de l’ancien sur le nouveau. Le rappel différé relit `PrimaryPart` sans la revalider.

Le commit `86cf1f5` a bien corrigé la mise à zéro et la restauration des **deux** paramètres de saut (`Vol:42–43,100–103`). [Humanoid](#api) sélectionne par défaut `JumpPower`. [Seat](#api) documente la sortie par saut. La tenue réelle du siège et le transfert de propriété de `Vol:104–108` restent à vérifier (Studio). Installer ces gardes pour le personnage initial et chaque remplaçant, avec un seul nettoyage idempotent.

```lua
-- Vol, lignes 100–108 et 33–60, sur l'objet vol du bloquant 2
vol.saut = { hauteur = humanoide.JumpHeight, puissance = humanoide.JumpPower }
humanoide.JumpHeight, humanoide.JumpPower = 0, 0
local function annulerSiCourant()
    if vols[joueur] == vol then interrompre(joueur, profil, vol) end
end
vol.mort = humanoide.Died:Connect(annulerSiCourant)
vol.retrait = joueur.CharacterRemoving:Connect(function(ancien)
    if ancien == vol.personnage then annulerSiCourant() end
end)
-- Dans nettoyer, après avoir retiré le registre
if vol.mort then vol.mort:Disconnect() end
if vol.retrait then vol.retrait:Disconnect() end
if vol.avion then vol.avion:Destroy() end
if vol.pilote.Parent and vol.saut then
    vol.pilote.Sit = false
    vol.pilote.JumpHeight = vol.saut.hauteur
    vol.pilote.JumpPower = vol.saut.puissance
end
-- Dans task.defer, avant les vitesses
if joueur.Character ~= personnage or not personnage.Parent or not personnage.PrimaryPart then return end
```

**`VolClient:129–156,189–195,219–226,341–360,393–400,597–614`, `Eclosion:66–93,278–282`.** [RemoteFunction et Model](#api) ne garantissent ni le modèle au retour de l’appel ni tous ses enfants. L’attente de trois secondes ne couvre que le modèle. Sans racine, la boucle s’arrête puis demande l’atterrissage. Si `trop_tot`, le client revient au repos alors que le serveur conserve le vol. L’annonce tardive exige encore la phase `vol`. Autre chemin, une exception avant la fin d’`Eclosion.jouer` peut laisser caméra scriptée, commandes coupées, deux connexions et le décor local. Le chemin nominal les détruit. `CharacterAdded` oublie les flèches, leurs états enfoncés, le champ de vision et la phase d’éclosion.

Proposition commune à `Vol:118` et `VolClient:149–156,341–360,598–614` — numéro de vol public distinct du ticket privé, nom de modèle unique, attente bornée de la racine, nouvelle lecture de l’état si le modèle tarde. Après un changement de personnage, ignorer toute ancienne réponse. Accepter le retour forcé pour le numéro encore ouvert, une fois, même en phase d’attente. En cas de retour prématuré, attendre le délai restant donné par le serveur ou une clôture autoritaire. Garder la possibilité de reprendre les commandes sur erreur réseau.

```lua
-- VolClient, extraire une fin unique, protégée par le numéro de tentative local
local function restaurer(numero)
    if numero ~= tentative then return end
    tentative += 1
    toucheG, toucheD = false, false
    Effets.vitesse(0)
    cadreVol.Visible, cadreJauge.Visible = false, false
    flecheG.Visible, flecheD.Visible = false, false
    Etat.enVol, VolClient.phase = false, "repos"
    commandes(true)
    local cam = workspace.CurrentCamera
    if cam then
        cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
        local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
        if h then cam.CameraSubject = h end
    end
end
-- Eclosion, créer les références dans la portée extérieure avant d'entrer dans animer
local ok, erreur = pcall(animer)
if connexionSaut then connexionSaut:Disconnect() end
if connexionCamera then connexionCamera:Disconnect() end
if voile then voile:Destroy() end
if scene then scene:Destroy() end
if not ok then warn(erreur) end
```

Appliquer la même sortie garantie au dossier `AnneauxLocaux` et au traitement de l’exception de `voler`. Dans les deux boucles d’animation, vérifier que le numéro est encore courant. Déclencher aussi la sortie sur retrait du personnage pendant l’éclosion. Tester la réapparition pendant chacun des deux appels réseau et la destruction d’un modèle avant l’atterrissage.

### Important 2 — Durée et destination calculées sur deux versions du vol

**`Vol:118–130`, `VolClient:85–92,163–168,258–261`, `Regles:127–153,163–182`, `Formules:43–63`.** Le serveur vérifie `0,6 × durée(0,6 × base)`. Le client vole pendant `durée(distance sans anneau)`. Pour 82 et un tir parfait, le premier seuil vaut 1,867 s, celui annoncé dans la réponse 2,101 s, ou 2,381 s avec vent. Le client relit l’avion et l’événement courants après chaque anneau. Si le vent cesse entre départ et deuxième anneau, il peut afficher 86 pour un gain calculé sur **129**. Les règles ont figé le bon contexte. Le repli client utilise encore une autre formule.

Faire calculer à `Vol.lancer` les distances pour les 0 à 12 anneaux, à partir de `profil.vol` juste après préparation. Coût maximal de 13 nombres. Transmettre uniquement les valeurs à afficher. Le serveur conserve le ticket, recalcule la récompense et garde l’heure de départ.

```lua
-- Vol, lignes 110–118 puis 126
local v = profil.vol
local cibles = {}
for k = 0, lancer.anneauxMax do
    cibles[k + 1] = Formules.distance(v.puissance, v.avion, profil.renaissances, v.qualite, k, v.evenement)
end
vol.duree = Ambiances.dureeVol(cibles[1])
-- Ajouter cibles et duree à la réponse existante
if os.clock() - vol.debut < PART_MIN * vol.duree then return false, "trop_tot" end

-- VolClient, lignes 166–168 puis 261
local cible, duree = info.cibles[1], info.duree
-- Au passage d'un anneau
cible = info.cibles[pris + 1]
```

`Principal.server:452–465` attend d’abord 540 s, puis alterne chaque 600 s. `outils/simulation.luau:101–105` commence à 600 s. L’écart de phase change les vols bonifiés. Pour comparer à serveur neuf, fixer la même convention et tester une frontière en vol. L’ordre chance puis vent et les identifiants sont partagés (`Principal.server:27–29,112–114`, `Catalogue:201`).

```lua
-- Principal.server, ligne 455, premier événement à dix minutes
task.wait(if tour == 0 then PERIODE_EVENEMENT else PERIODE_EVENEMENT - DUREE_EVENEMENT)
```

### Important 3 — Frontière des vingt actions et cohérence des positions

**`Reseau:13–30,34–42` et `Principal.server:274–384`.** Une seule fonction distante relaie les demandes au serveur. `Etat`, `Maj` et `Annonce` vont vers le client. Le serveur identifie le joueur, impose une session, une liste de noms et une réserve de 20 demandes, rechargée à 8/s. Il n’accepte aucun profil, prix, gain, tirage, ticket, heure ou nombre d’amis du client. L’arité reste libre. Une fonction Lua ignore les arguments en trop et reçoit `nil` quand il en manque. La liste ci-dessous distingue le contrôle de règle et sa preuve au point d’entrée. Les neuf cas de `essais/demarrage.luau:232–249` incluent deux noms invalides et deux cas pour le même achat.

| Entrées de `Action` | Ce que le serveur contrôle | Ce qui manque au test de frontière |
|---|---|---|
| `lancer(qualite)`, `atterrir(anneaux)` | `Vol:62–77,121–133`, `Regles:127–153,163–176` et `Formules:51–63`. Nombres finis, qualité bornée, anneaux entiers bornés, ticket privé. Le test vérifie la position, un retour immédiat, le plafond et le doublon (177–216). | Tester la forme, l’absence du paramètre et la reprise après refus. Un plafond ne constate aucun passage. |
| `collecter()` | `Principal.server:299–302,423–429`. Le battement cherche la dalle, l’action manuelle ne la demande pas. Aucun appel de cette action dans `src/Client/`. | Décider d’un seul usage. Supprimer l’action publique inutilisée ou la soumettre au même contrôle que le battement. Maintenir l’encaissement de retour. |
| `acheterAvion(id)`, `equiperAvion(id)` | `Regles:221–249` vérifie fiche, possession, conditions et prix. Tests distants sur l’achat uniquement. | Équipement non possédé, arité, absence de dépense sur refus. |
| `ameliorerSalle()`, `acheterEmplacement()`, `meilleurEnclos()`, `renaitre()` | `Regles:250–274,347–393` et `Principal.server:320–324`. Coût, maxima, inventaire et cycle. | Argument superflu, maximum, sac vide et renaissance pendant un vol. |
| `placer(uid)`, `ranger(uid)`, `vendre(uid)`, `vendreTout(filtre)` | `Regles:275–346` recherche l’UID dans le profil et borne le transfert. Seule la vente unitaire reçoit un nombre invalide dans l’essai. | `Regles:317` interprète un filtre absent comme « tout ». Le bouton `Interface:477–488` dit « communs ». Exiger ce filtre au serveur et vérifier que les autres créatures restent dans le sac. |
| `reclamerQuotidien()`, `reclamerPalier(indice)`, `quetesDuJour()`, `reclamerQuete(id)`, `utiliserCode(code)` | `Principal.server:315–337` et `Regles:423–534`. Horloges, hasard et récompenses serveur. L’essai couvre un indice et un code invalides. | Réclamation anticipée ou doublée, mauvais jour, quête inconnue et argument excédentaire. |
| `tutoriel(etape)`, `reglage(nom, valeur)` | `Principal.server:340–356` limite à [0,3] et deux booléens nommés. Refus testés pour un négatif et une chaîne. | Une fraction est arrondie et l’étape est déclarative. En déduire le progrès de l’historique, sans récompense associée. Tester aussi le nom et l’arité. |

**Positions** — `Terrains:342–374` enlève la hauteur pour les dalles, puis vérifie seulement X et Z pour le pas de tir. Le client (`VolClient:568–584`) utilise 10 et 8 contre 11 et 9 au serveur. `Vol:69–72` vérifie la vie au lancement, les dalles du battement ne le font pas. Réutiliser les dimensions des pièces et une tolérance documentée adaptée au gabarit du personnage. Vérifier en Studio les avatars extrêmes et la rampe, puis publier la même zone d’invite dans `Ambiances`. Le contrôle de position s’ajoute à celui de session.

```lua
-- Principal.server avant la ligne 375, après reconnaissance du nom
local un = { lancer=true, atterrir=true, acheterAvion=true, equiperAvion=true,
    placer=true, ranger=true, vendre=true, vendreTout=true, reclamerQuete=true,
    utiliserCode=true, reclamerPalier=true, tutoriel=true }
local attendu = if nom == "reglage" then 2 elseif un[nom] then 1 else 0
if select("#", ...) ~= attendu then return false, "arguments_invalides" end
if nom == "vendreTout" and (...) ~= "commun" then return false, "filtre_invalide" end
-- Dans ACTIONS.tutoriel, en plus du contrôle existant
if etape % 1 ~= 0 then return false, "valeur_invalide" end

-- Terrains, lignes 342–374, garde commune avant le contrôle horizontal
local h = personnage and personnage:FindFirstChildOfClass("Humanoid")
if not h or h.Health <= 0 or not racine then return false end
local localise = dalle.CFrame:PointToObjectSpace(racine.Position)
local hauteur = localise.Y - dalle.Size.Y / 2
if hauteur < 0 or hauteur > h.HipHeight + racine.Size.Y / 2 + margeAvatar then
    return false
end
```

Mettre la table des arités hors de la fonction chaude. Pour les fonctions de distance, renvoyer `math.huge` ou transformer le prédicat en booléen. Laisser les bornes numériques des règles intactes. L’appel à `avancer` avant certains refus (278, 300, 323) peut faire avancer l’horloge et la tirelire. Comparer les profils à horloge constante pour le test d’atomicité.

### Important 4 — Quêtes figées à minuit, compte à rebours arrêté

**`Principal.server:223–230,315–337,404–438`, `Regles:468–501`, `Interface:905–961`.** [Essai cycle](#essais) — la session passe du jour 20 000 à 20 001. La liste reste au jour 20 000, une réclamation renvoie `heure_invalide`. L’appel explicite de rotation remet la liste au bon jour. Le client ne le fait jamais. Ce défaut survient aussi sans reconnexion. À la première action comme au battement, synchroniser le profil à une seule seconde UTC, renouveler la liste si nécessaire **avant** de compter le vol ou la récompense, publier le résumé au changement de jour même en cas d’action refusée. Ne jamais faire un nouveau tirage à chaque battement.

```lua
-- Principal.server, fonction commune au début du battement par joueur et avant action
local function synchroniser(session, maintenant)
    local p = session.profil
    local ok, raison = Regles.avancer(p, maintenant, contexteDe(session))
    if not ok then return false, raison end
    if p.quetes.jour == math.floor(maintenant / 86400) then return true, false end
    local tourne, liste = Regles.quetesDuJour(p, maintenant, hasard)
    if not tourne then return false, liste end
    return true, true
end
-- Dans battement utiliser le second résultat pour initialiser change (ligne 417).
-- Transmettre le même maintenant aux actions concernées au lieu de relire os.time().
```

**`Etat:44–65,73–75`, `Interface:71–74,312–324,857–902,1065–1075,1099–1115`.** `Maj` recale `recu` à chaque seconde sans actualiser `heure`. [Essai horloge](#essais) — dix secondes de session écoulées, l’estimation UTC reste à 86 395 au lieu de 86 405. Le compte à rebours affiche encore 60 au lieu de 50. Une annonce réécrit même l’ancre avec l’heure locale. Enfin, si le panneau reste ouvert, le bouton d’un palier conserve son texte et son état jusqu’au prochain résumé complet.

```lua
-- Etat, lignes 50–51. Conserver recu pour les secondes de session.
Etat.session.recu = os.clock()
Etat.session.recuUTC = Etat.session.recu
-- Ne changer que recu sur Maj. Remplacer les calculs des lignes 72 et 314–319 par
local function heureServeur()
    local s = Etat.session
    return s.heure + math.floor(os.clock() - s.recuUTC)
end
local jour = math.floor(heureServeur() / 86400)
local reste = math.max(0, Etat.session.finEvenement - heureServeur())
-- Interface, ligne 1075
if UI.panneauOuvert() == "cadeaux" then actualiserBoutons(Etat.secondes(), jour) end
```

Dans `Interface:1099–1115`, conserver les ancres de l’état complet, appliquer l’annonce à son identifiant et sa fin uniquement. Pendant l’attente du premier état complet, différer le calcul. Pour les paliers, garder les références des quatre boutons et recalculer leur texte et leur activité à chaque `Maj`.

### Important 5 — Tirage et gains au changement de contexte

**`Principal.server:103–105,145–161,228–230,328–337,415–420`, `CONCEPTION.md:139`.** [Random:NextNumber](#api) autorise les deux bornes. Le contrat exclut 1, et `Regles:483–486` refuse 1. Le résultat de `quetesDuJour` à l’arrivée est ignoré. La possibilité est documentée, sa fréquence réelle est à vérifier (Studio). De plus, un ami, un cadeau quotidien ou le géant de séance peuvent changer le taux avant le calcul des secondes déjà écoulées. Exemple déterministe avec un enclos de 100/s, un ancien intervalle d’une seconde vaut 100, il est compté 110 si le premier ami a déjà été inscrit (`Formules:95–103`). L’appel réseau d’amitié peut suspendre le calcul. Un autre départ peut alors rendre son résultat périmé.

```lua
-- Principal.server, ligne 104. Tirage uniforme sur une grille contenue dans [0, 1[
return generateur:NextInteger(0, 16777215) / 16777216

-- Lignes 145–161, une génération de calcul par changement de présence
local ok, ami = pcall(joueur.IsFriendsWithAsync, joueur, autre.UserId)
-- Avant de publier le résultat du décompte
if generation ~= generationAmis or sessions[joueur] ~= session then return end
if n ~= session.amis then
    local valide = synchroniser(session, os.time())
    if not valide then return end
    session.amis = n
    envoyerEtat(joueur)
end
```

[Player](#api) recommande `IsFriendsWithAsync`. Adapter également la doublure de `essais/demarrage.luau:61–63`. À six joueurs présents sur le serveur, la double boucle fait jusqu’à 6 × 5 = 30 consultations par recalcul. Partager le résultat par paire et ne pas traiter une erreur transitoire comme une rupture d’amitié. Le plafond de cinq amis est bien appliqué par `Formules:101–103`.

### Important 6 — Première minute, mise en page et indication du prochain geste

**Premier lancer d’un profil neuf** — `Terrains:106–112,153–159`, `default.project.json:14`, `VolClient:80–82,163–182,210–228,362–393,419,555–588`, `Ambiances:122–140`, `Eclosion:44–60,95–124,152–157,261–282`. Depuis le personnage jouable, il faut **un déplacement et deux appuis**. Z passe de −24 à plus de −17 pour que le bouton apparaisse. À 20 studs/s, compter plus de 0,35 s pour entrer dans la zone, 0,75 s jusqu’au centre sur le plan, puis de 0 à 0,15 s pour la détection. Le premier appui lance la jauge, le second l’arrête. Aucune direction n’est nécessaire pour les deux anneaux centrés des trois premiers vols. Le serveur inscrit la créature au retour, avant l’animation. Aucun troisième appui obligatoire si l’on attend.

| Depuis le départ à pied jusqu’au centre, en secondes | Arrêt de jauge | Vol seul | Gain serveur | Créature visible, ordinaire | Commandes rendues, ordinaire | Commandes rendues, rare | Commandes rendues, exceptionnelle |
|---|---:|---:|---:|---:|---:|---:|---:|
| Qualité 0,8, 68 puis 72 studs | 0,370 | 3,337 | 4,457 | 5,290 | 8,090 | 10,590 | 13,990 |
| Qualité 1, 82 puis 86 studs | 0,425 | 3,501 | 4,676 | 5,509 | 8,309 | 10,809 | 14,209 |

Calculs sans vent, sans pilotage, sans attente d’entrée ni latence. Pour la première passe, `t = acos(1 − q) / 3,7`. Ajouter au trajet et à la jauge `2,5 + 11,5 × (1 − exp(−d/900))` avec `d` sans anneau, puis 1/3 s de chute, 0,5 / 1,3 / 2,2 s de secousses et 2,8 / 4,5 / 7 s d’affichage. À taille normale sans mutation, le niveau 2 commence au rang 3, le niveau 3 au rang 5. Les tailles et mutations peuvent promouvoir la scène (`Eclosion:44–58`). Ajouter la détection, la pente, les images, le chargement, la recherche de la dalle, les deux appels réseau et la réplication. Aucun plafond démontré pour l’hésitation d’un novice. Les 25 s du simulateur sont une cadence imposée. **A1 et B2 restent à vérifier (Studio).**

**Le saut de scène peut demander deux appuis.** `Eclosion:67–81,100–124,246–263` remet `passe` à faux après l’œuf. Un appui pendant la chute coupe le prélude puis laisse attendre la révélation entière. `REPONSE-CLAUDE.md:23` annonce un seul appui. Garder la demande pour les deux phases et afficher un bref reçu du gain si la révélation est sautée.

```lua
-- Eclosion, ligne 261, supprimer la réinitialisation de passe
local fin = os.clock() + (if niveau == 3 then 7 elseif niveau == 2 then 4.5 else 2.8)
if passe then UI.message(espece.nom, teinte, 1.5) end
-- Conserver la condition "and not passe" et la sortie commune de nettoyage.
```

**Objectif contradictoire après le premier vol.** `Tutoriel:43–48,57–90` et `Textes:103–107` demandent un avion à 6 200 dès la première créature. Son revenu n’a encore rien produit (`tests/Jeu.luau:11–20`). Le compteur conseille une place à 100 (`Interface:277–285`, `Regles:535–561`). Le guide pointe à nouveau le pas de tir et ne dit pas que revenir encaisse. Un refus réseau laisse `envoye` avancé indéfiniment. Après achat, l’appel supplémentaire `Interface:442–445` rééquipe un avion déjà équipé par `Regles:235–238`. Montrer un objectif unique, expliquer l’encaissement et confirmer l’étape par le résumé.

```lua
-- Textes, après la ligne 106
tuto_retour = "Throw again to collect your earnings",
tuto_achat = "Open Planes and buy the Notebook Glider",
-- Tutoriel, lignes 78–80
local pret = p.argent >= Catalogue.AVIONS[2].prix
consigne = Textes.t(if pret then "tuto_achat" else "tuto_retour")
if pret or VolClient.surPasDeTir then viser(nil) else viser("PasDeTir") end
-- Interface, ligne 279, garder le même objectif pendant l'initiation
cadreObjectif.Visible = not Etat.enVol and (p.tutoriel or 0) >= 2
-- Interface, remplacer les lignes 442–445
demander("acheterAvion", fiche.id)
```

**Écran de 390 px** — `UI:95–104,122–129,192–214,327–336,351–355`, `Interface:105–118,204–224,455–482`, `VolClient:422–430`, `Tutoriel:105–106`. Le facteur global est `clamp(h/720, 0,62, 1,5)`. Un panneau de 700 utilise le minimum de ce facteur et de `(largeur − 24 × facteur)/700`. Calcul hors marges système, en régime stable, suivant [UIScale](#api).

| Fenêtre | Largeur logique | Jauge | Guide | Boutons de 44 | Fermer de 72 | Texte menu de 15 |
|---|---:|---:|---:|---:|---:|---:|
| 390 × 844 | 332,7 | 539,2 | 656,4 | 22,7 | 37,2 | 17,6 |
| 844 × 390 | 1 361,3 | 285,2 | 347,2 | 27,3 | 44,6 | 9,3 |
| 1 920 × 1 080 | 1 280 | 690 | 840 | 66 | 108 | 22,5 |

À 390, l’objectif centré de 300 débute à X ≈ 16,35 et les compteurs couvrent X = 14 à 250, tous deux à `UI.haut()` sans décalage. Le déplacement en haut au centre de `6e47e4d` résout une autre superposition avec le tableau de Roblox. Les deux rectangles se recoupent. À 844 × 390 le petit texte tombe sous 14. Le blanc sur le jaune `#FFC83C` vaut 1,55:1 sur les aplats d’après la luminance relative sRGB. Le contour sombre existe bien à cette révision (`UI:22–27,126–128`). Le contraste final et les zones réellement tactiles demandent des captures. Choisir le texte sombre sur le jaune donne 11,61:1.

Passer les panneaux étroits en une colonne défilante, garder les cibles à 44 px **après** échelle, placer le prochain objectif sous les compteurs, et recalculer également le panneau déjà ouvert lors d’une rotation. Le calcul du minimum logique vaut pour les boutons au repos.

```lua
-- UI, lignes 192–214 et 351–355. Transmettre ces mesures aux panneaux.
local largeur = camera.ViewportSize.X / e
local compact = largeur < 724
local cible = math.ceil(44 / e) -- panneau compact sans seconde réduction
local police = math.ceil(14 / e)
-- VolClient:425 et Tutoriel:106
cadreJauge.Size = UDim2.fromOffset(math.min(460, largeur - 24), 54)
bandeau.Size = UDim2.fromOffset(math.min(560, largeur - 24), 72)
-- VolClient:411
TextColor3 = UI.C.sombre,
```

### Important 7 — Le premier terrain vise le moulin

**`Monde:38–53,76–92,450–469,506–519,902–910`, `Ambiances:122–141`, `VolClient:210–216,354–356`, `Eclosion:60,83–93,152–157`.** Le premier axe est X = −150, exactement celui du cylindre du moulin, Z = 75, rayon 9, hauteur 40. Sur un vol droit à 0,8, la créature apparaît en (−150, 0,3, 72), **trois studs du centre**, à l’intérieur du cylindre opaque. Ce cylindre n’a pas de collision physique. L’occlusion exacte demande une capture. À 86, l’avion traverse aussi cette plage avant l’arrivée. En forêt, le dernier axe X = 150 frôle le tronc centré à 160, rayon 12. Les décors aléatoires échantillonnent aussi les couloirs.

Déplacer ces repères sur les côtés, réserver la zone centrale aux éléments bas, contrôler aussi le volume balayé par la caméra. `Monde:868–875` place les panneaux non tournés côté `Back`. Le joueur vient de Z négatif. [Vector3](#api) donne `Front = (0,0,−1)`. Afficher ce côté à l’approche et vérifier le cadrage au milieu de la piste.

```lua
-- Monde, lignes 452 et 508, au-delà de 150 + 42 de débattement
local pos = Vector3.new(-220, 0, z) -- moulin
local posArbre = Vector3.new(220, 0, z) -- utiliser ce centre pour le tronc et sa couronne
-- Ligne 875
panneau(pancarte, Enum.NormalId.Front, zone.nom, ambiance.accent, 10)
-- Lignes 906–908, réserver les grands décors aux marges
local cote = if hasard:NextNumber() < 0.5 then -1 else 1
local xGrand = cote * hasard:NextNumber(215, 235)
```

### Important 8 — Vignettes de dos, index et identité des animaux

**`Bestiaire:943–953,1001,1037,1090,1127–1129,1276–1297`.** Les yeux sont devant vers +Z. Une rotation de 205° place cette direction à `cos(205°) ≈ −0,906` sur l’axe Z. La caméra des vignettes est du côté +Z. Elle regarde donc surtout le dos. Pour l’éclosion, caméra initiale du côté −Z et rotation de 180° (`Eclosion:90,154`), ce raisonnement est différent. `Bestiaire:1276` et `Hangar:261` enlèvent aussi le `UICorner` de `Interface:355`. Conserver les décorations du cadre.

**`Interface:634–688`, `Catalogue:122–134`, `Profil:48–54`, `Formules:66–81`.** Huit fois six locales, huit grues et trois dragons secrets donnent **59 cartes pour 50 espèces**. Le calcul des six locales pour le bonus est correct. L’index ne montre ni les mutations déjà vues ni les géants promis en `CONCEPTION.md:81`. [Comptage](#essais) — les 50 modèles normaux détaillés ont 50 signatures distinctes. En doré, 46 seulement. Les renards de prairie et du glacier partagent le même plan, les mêmes oreilles, le même museau et la même queue. Leurs recettes sont aux lignes 31 et 112–119. La teinte uniforme de `Bestiaire:1144–1174` efface leur différence de couleur. Une signature de pièces ne juge ni le nom ni les effets ni la reconnaissance par un enfant.

```lua
-- Bestiaire, ligne 1286
modele:PivotTo(CFrame.Angles(0, math.rad(25), 0))
-- Dans Bestiaire et Hangar, avant la création du nouveau modèle
for _, enfant in viewport:GetChildren() do
    if enfant:IsA("Model") or enfant:IsA("Camera") then enfant:Destroy() end
end
-- Interface, ligne 673. Déplacer les deux secrets dans un groupe dédié, une fois.
for i = 1, 6 do
    local espece = especes[i]
    local entree = p.index[espece.id]
    -- Garder la carte, puis afficher les badges de l'entrée
    if entree then afficherBadges(entree.geant, entree.mutations) end
end
-- Après les huit zones
for _, id in { "grue_origami", "dragon_papier" } do
    afficherCarteSecrete(Catalogue.ESPECES[id], p.index[id])
end
```

Pour les variantes, conserver un marqueur géométrique propre à chaque espèce, par exemple une collerette pour le renard polaire. Vérifier la planche en vue de face, en silhouette et en doré avant de valider F2.

### Important 9 — Coût mobile et durée de vie des objets

**[Mesure hors Studio](#essais)** avec `default.project.json:21–24`, chargement progressif désactivé. Le comptage porte sur les `BasePart` y compris les racines invisibles. Débits nominaux en particules/s, avant réduction par le moteur.

| Objet et code | Mesure ou borne | Conséquence à mesurer |
|---|---|---|
| `Monde:38–57,902–910,988–995`, `Terrains:220–258,302–339` | Monde 4 632 pièces, 99 lumières, 31 émetteurs à 92/s au total. Six terrains avec un avion exposé, 364 pièces et 6 émetteurs à 180/s. | La mesure de 4 632 couvre le monde seul. Mesurer aussi mémoire initiale et délai d’apparition de la première dalle. |
| `EnclosClient:117–139,188–202` et `Bestiaire:1178–1225` | Modèles détaillés 13 à 31 pièces, allégés 7 à 13. Jusqu’à 30 × 31 + 150 × 13 = 2 880 pièces de créatures sur un client pour six enclos pleins. | Jusqu’à 30 racines réanimées à chaque battement, même pendant un vol lointain, en plus des soudures. Les voisins perdent bien leurs lumières et émetteurs. |
| `Interface:453–497,509–586,643–688,1065–1075`, `UI:274–288` | Jusqu’à 70 `ViewportFrame` pour les animaux, au plus 2 170 pièces, ou 59 cadres et 1 152 pièces pour l’index. Un clic sur une carte reconstruit toute la grille. | `Principal.server:418–436` envoie l’état complet chaque seconde d’entraînement. À panneau ouvert, cela peut reproduire toute la liste chaque seconde, remettre le défilement en haut ou détruire la saisie de code (`Interface:1019`). |
| `VolClient:95–122,173–186,252–296`, `Formules:36–40` | 1 racine et 14 segments × 12 anneaux au plus, soit 180 pièces locales. Jusqu’à 14 animations par anneau pris. | Masquer les anneaux lointains. Limiter les déplacements aux centres qui ont changé, puis réutiliser les segments. |
| `Hangar:167–178,241–252`, `Terrains:325–338`, `Eclosion:131–149` et `Effets:128–159,234–257` | `legende` porte 3 émetteurs, 98/s. Seules les traînées de l’avion exposé sont désactivées. Six expositions représentent jusqu’à 588/s. L’ouverture ajoute 24, 50 ou 90 particules, une lumière et, aux niveaux supérieurs, des confettis. | Couper les émetteurs d’exposition. Tester le pic sur six terrains, un événement et une éclosion simultanés. |

Les panneaux sont exclusifs. Additionner les deux maxima de vignettes serait trompeur. [Essai charge](#essais) — 144 vols, six profils libérés, 7 190 descendants du `Workspace` au début et à la fin de 600 s virtuelles, zéro erreur du moteur simulé. **Les descendants ne sont pas un nombre de pièces ou une mesure mémoire.** Cette expérience n’exécute aucun rendu. Aucun verdict sur 60 images/s ou les fuites client.

```lua
-- Terrains, lignes 330–332, miniature statique
elseif d:IsA("Trail") or d:IsA("ParticleEmitter") then
    d.Enabled = false
end

-- Interface, lignes 1069–1073, stocker une signature du contenu réellement affiché
if ouvert and not Etat.enVol then
    if contenuModifie(ouvert, ancienProfil, Etat.profil) then
        actualiserCartesVisibles(ouvert) -- réutiliser les cadres, conserver CanvasPosition
    end
    actualiserPrixEtBoutons(ouvert) -- laisser le TextBox et sa sélection en place
end

-- EnclosClient, ligne 191, retenir le terrain visible et limiter le mouvement décoratif
if etat.mien and procheDeLaCamera(terrain) and t - (etat.dernier or 0) >= 1/30 then
    etat.dernier = t
    -- animer les racines visibles, en gardant terrain comme clé de la boucle
end
```

**Retrait et rafraîchissement.** `EnclosClient:24–28,73–77,92–95,103–139,161–186` conserve des clés fortes et des modèles locaux sous un autre dossier. Le serveur réutilise normalement les six terrains (`Terrains:278–299`), donc aucune fuite par départ ordinaire n’est établie. Si un terrain est remplacé, les références restent. Si les socles arrivent après le premier dessin, il n’y a aucun nouvel essai avant un changement d’attribut. La signature de créature omet les bonus. Une renaissance ou un index complété peut donc laisser le revenu affiché antérieur (`Formules:89–94`). Déconnecter par terrain et réécrire seulement les étiquettes quand le multiplicateur change ou quand le premier profil devient disponible.

```lua
-- EnclosClient, lignes 165–186. Conserver aussi les connexions lors de suivre.
local function oublier(terrain)
    local e = terrains[terrain]
    if not e then return end
    terrains[terrain] = nil
    for _, c in e.connexions do c:Disconnect() end
    for _, entree in e.creatures do entree.modele:Destroy() end
end
racine.ChildRemoved:Connect(oublier)
-- Dans suivre, ajouter chaque résultat de Connect à e.connexions et écouter DescendantAdded
-- pour les socles. Rappeler dessiner via task.defer si le terrain appartient encore à racine.
```

### Important 10 — Intégration et faux positifs de l’essai de démarrage

**`essais/demarrage.luau:25–53,80–94,110–114,149–157,225–230,251–268`.** Le test neutralise notamment le siège, la mise à l’échelle et la propriété réseau. Il supprime les scripts client. L’absence d’erreur moteur suffit pour valider l’entraînement et l’encaissement. L’achat est simplement imprimé. Une fiche avec verrou et sans données suffirait à la ligne 263. La fonction `etat()` lit `remote` ou `[1]` alors que le moteur stocke `{joueur, args}` (`../pipeline/lib/moteur.luau:417`). L’essai siège a bien zéro erreur moteur malgré le blocage. Ajouter les contrôles suivants, puis les scénarios de l’annexe en régression.

```lua
-- demarrage, dans etat(), lignes 151–155
local p = evenement.args[1]
if evenement.joueur == joueur and type(p) == "table" and p.quetes then dernier = p end
-- Lignes 225–230, mémoriser local soldeAvant = etat().argent avant d'entrer, puis vérifier
assert(etat().puissance > 0, "Aucun entraînement")
assert(etat().argent > soldeAvant, "Aucun gain encaissé")
-- Ligne 253
assert(okPlace and placeOuRaison == 7, "Septième place absente")
-- Ligne 263
assert(enregistrement and not enregistrement.verrou, "Verrou encore actif")
local p = enregistrement.donnees
assert(p and p.lancers == 1 and p.puissance > 0 and p.emplacements == 7, "Profil incomplet")
assert(p.argentTotal > 0 and not p.vol, "États transitoires ou gains incohérents")
```

**Initialisation à vérifier (Studio).** `Principal.server:33–40,358–383,467–471` publie les canaux avant la construction, laquelle cède la main huit fois (`Monde:988–995`). `Principal.client:11–25` branche `Etat` avant les consommateurs. `Etat:44–57` ignore les messages légers tant que le profil manque. Rien ne garantit ici qu’un premier résumé manqué soit récupéré par un client immobile. Pour chaque branchement tardif relire le cache et offrir une demande de synchronisation bornée après un délai raisonnable. Ne pas déclencher deux chargements d’un même joueur.

```lua
-- Interface.demarrer après le branchement, pour un état déjà reçu
if Etat.pret then majHUD() end
-- Principal.server avant la ligne 358, nouvelle action sans argument limitée par les jetons
function ACTIONS.synchroniser()
    return true, true -- envoyerEtat est déjà appelé sur succès
end
-- Principal.client après le démarrage
task.delay(5, function()
    if not Etat.pret then Etat.action("synchroniser") end
end)
```

### Important 11 — Effets et sons de la version 2

**Son de zone relancé à chaque image.** `VolClient:219–221,323–337` appelle `Sons.jouer("zone")` en dehors de la condition « zone changée ». Au changement, il appelle en plus le son d’anneau à hauteur 0,7. [Sonde audio sans lecture sonore](#audio) — sur 210 passages par le bloc, un trajet de 86 studs demande **210** sons de zone et **0** son d’anneau. À 200 studs, le même bloc en demande **210 et 1** alors qu’il n’évalue aucun anneau. `Sons:33–49` réutilise le même objet. [Sound:Play](#api) repositionne la lecture au temps spécifié ou à 0. Le défaut d’appel est certain. Son effet audible est à vérifier (Studio) avec `EssaiMuet` désactivé.

```lua
-- VolClient, lignes 329–336. Conserver les deux appels visuels de transition.
if zoneSurvolee and zoneSurvolee ~= zone.id then
    Effets.texte(zone.nom, Ambiances.de(zone.id).accent, Vector2.new(0.5, 0.24), 48, 1.3)
    Effets.eclair(Ambiances.de(zone.id).accent, 0.2, 0.45)
    Sons.jouer("zone")
end
zoneSurvolee = zone.id
```

**Retours des huit actions de G1.** Lancer et parfait ont un son et une animation (`VolClient:196–204,377–393`), l’anneau aussi (263–274). L’atterrissage a d’abord de la poussière (347–352), son bruit attend la réponse et la chute de l’œuf (`Eclosion:100–108`). Ouverture sonore et visuelle aux lignes 127–149. L’encaissement sur dalle est annoncé (`Principal.server:423–429`, `Interface:1079–1083`), le retour automatique est surtout visible dans le compteur. L’achat passe par `Interface:44–55`. L’entraînement déclenche texte et rebond (262–273), **aucun son dédié à cet endroit**. La secousse lancée par une renaissance (764–766) n’a pas de lecteur pendant le jeu à pied. Seuls `VolClient:317` et `Eclosion:89` lisent `Effets.camera()`. Mesurer l’instant perçu, surtout pendant un retour lent.

```lua
-- Interface, ligne 263. Retenir un son autorisé et validé pour le début d'entraînement.
if enTrain and not enTrainAvant then Sons.jouer("entrainement") end
enTrainAvant = enTrain
-- Déduire enTrain de la hausse de puissance et le remettre à faux au premier Maj stable.
-- Eclosion, ligne 105, déplacer le son au contact dans VolClient:347, une seule fois.
-- À pied, remplacer la secousse sans lecteur par le rebond du compteur.
Effets.rebond(textePuissance, 0.15)
```

**Mode réduit et séquences différées.** `Effets:30–31,53–75,128–159,234–257,368–405,414–435,439–447`, `Eclosion:118–149,166–167` et `Interface:996–1009`. L’option réduit les quantités, garde les lumières, les secousses, les éclairs, 18 lignes de vitesse et les 12 rayons. Au niveau 3, les trois salves de confettis émettent 123 + 87 + 87 = **297** particules (6 couleurs, arrondi supérieur et +1 sur 3 couleurs) ou 63 + 45 + 45 = **153** en mode réduit. Ajouter les 90 ou 45 de l’ouverture, la poussière et les étincelles. Les trois rappels différés peuvent jouer après un saut. `EnclosClient:134–137` ajoute jusqu’à 30 éclats de 16 et 30 ondes lors d’une réorganisation complète. Cela peut être un tri des mêmes animaux. Suivre les UID pour ne célébrer que les nouveaux.

```lua
-- Effets, ligne 153, juste après Emit
if Effets.reduit then return end -- ne pas ajouter de lumière
-- Effets, lignes 83 et 90, limiter aussi la secousse et le zoom
if Effets.reduit then return end
-- Eclosion, lignes 146–149, même garde sur les trois rappels
task.delay(0.5, function()
    if scene.Parent and not passe and not Effets.reduit then
        Effets.confettis(sol + Vector3.new(6, 0, 4), 80)
    end
end)
-- Effets, ligne 439, ne pas retenir un compteur après destruction de son écran
local defilements = setmetatable({}, { __mode = "k" })
```

Le dossier des effets est créé une fois (`Principal.client:11–13`, `Effets:34–76`). Les ancres ont un délai de destruction et les ondes, colonnes et pièces utilisent `Completed:Once` (`Effets:111–125,200–203,227–230,338–351`). La boucle des rayons sort quand le cadre perd son parent. `defilements` ne reçoit actuellement qu’un compteur durable. Le risque en cas de reconstruction mérite une garde. Aucune fuite croissante n’est démontrée par ces seuls motifs.

### Mineurs et écarts de contrat

**Vente et classement.** `Eclosion:229–232` affiche `encaisse` comme prix de vente (`Textes:64`). Mon résultat `Regles:206–217` agrégeait aussi la tirelire. Sur le 47ᵉ vol du test `tests/Jeu.luau:191–206`, 110 inclut 60 de tirelire et 50 de vente. D86 fournit `vente` séparément, déjà comprise dans `encaisse`. `Principal.server:138–142,193–199` crée `Best` et `Rebirths`. Il manque le cumul promis par `CONCEPTION.md:85`. Le record de cycle et celui à vie sont bien séparés dans `Interface:276,747–750`.

```lua
-- Eclosion, ligne 232
table.insert(ligne, Textes.t("sac_plein", Formules.abreger(resultat.vente or 0)))
-- Principal.server, ajouter "Earned" à la liste de la ligne 195 et mettre à jour ligne 141
stats.Earned.Value = session.profil.argentTotal
```

**Travail à vide.** `Tutoriel:36–47,89–96,138–155` recherche le terrain même pour masquer une flèche et continue toutes les 0,3 s après la dernière étape. `AmbianceClient:22–37` écrit cinq propriétés visuelles chaque image et conserve l’ancienne caméra si elle est remplacée. `Terrains:308–315` recrée le JSON même pour un simple changement de tirelire. Ces coûts sont déduits des boucles. Leur importance reste à profiler.

```lua
-- Tutoriel, début de viser
if not nomPiece then
    fleche.Enabled, fleche.Adornee = false, nil
    return
end
-- Arrêter la boucle et l'animation une fois l'étape 3 confirmée par le serveur.
-- AmbianceClient, en tête du rappel
local camera = workspace.CurrentCamera
if not camera then return end
-- Suspendre les interpolations une fois la cible atteinte, les rouvrir au changement de zone.
-- Terrains.maj, déplacer les lignes 308–315 sous cette condition
if inventaireModifie then publierEnclos(modele, profil.enclos) end
```

**Suivi audio à mettre à jour.** `PROGRESS.md:8` et `essais/ESSAI-STUDIO.md:15` datent d’avant les douze sons référencés (`Sons:14–28,33–38,52–56`, `SONS.md:3–7`). La musique est encore vide. Le drapeau `EssaiMuet` supprime les lectures. Avec ce drapeau retiré et les ressources autorisées, vérifier que les quatre sons se chargent, la pertinence à l’oreille, puis l’arrêt de la musique conservé à la reconnexion. L’assertion suivante ne prouve que la présence des références.

```lua
for _, nom in { "lancer", "anneau", "eclosion", "achat", "musique" } do
    assert(Sons.IDS[nom] and Sons.IDS[nom] ~= "", "Son absent " .. nom)
end
```

**Marché et cohérence des textes.** `ETUDE-MARCHE.md:84–98,106–116,129–133,165–175,187–189`, `REPONSE-CLAUDE.md:19–25`, `CONCEPTION.md:13–24`, `GRILLE-CRITIQUE.md:25,36,40`. [Recalcul](#marche) — 30 Tycoon et 33 Incremental récents à 5 000 joueurs, 17 et 9 Tycoon parmi les classements de revenus et retours sur cinq appareils. En reprenant les deux exclusions de Claude, 13/15 et médiane de 96,44 %. Le filtre documente geste, acquisition et terrain. Il ne suffit pas pour conclure que les treize ont aussi une jauge, des zones et un entraînement. Les fiches archivées n’ont pas de champ `description`. L’API publique a répondu 403. Attribution détaillée **à vérifier**. La ligne 167 appelle « animals » un des mots les mieux notés malgré 92 % contre 94 % pour « throw » et « roll », 96 % pour « egg » et « snipe ». Une mesure instantanée à 48 joueurs ne mesure pas la rétention de PAPER PLANES! La prudence du § 8 doit aussi s’appliquer à la réponse I3. Les sources externes de marché non reproduites restent à vérifier.

**Vitesse.** `REPONSE-CLAUDE.md:23` annonce 430 studs/s. `VolClient:125–127,210–215,313`, `Vol:96` et `Ambiances:134–135` donnent, à 6 400 sans déplacement latéral depuis Z = −4, 6 404 studs en 13,99 s, soit 458/s en moyenne et environ 664/s au départ. C’est une vitesse de trajectoire théorique. Les performances sont à mesurer sur ce cas.

```text
Proposition pour l’étude § 8 et la conception § 2
13 des 15 descriptions retenues par Claude satisfont le filtre de collection.
Jauge, pilotage et zones restent des choix à vérifier jeu par jeu.
Le retour des joueurs et le bénéfice du palier de 20 min restent des hypothèses.
« egg » et « animals » décrivent le thème retenu.
Pour la grille B et C
Remplacer « douze » par le périmètre du filtre. Retirer la chute supposée à deux mois.
Compter huit points de jalons, le dernier couvrant le remplissage et l’accès à une place.
Pour I4
Essayer un vol de 6 400 studs, avec une pointe longitudinale théorique de 664 studs/s.
```

<a id="notes"></a>

## 3. Note sur la grille commune

**Feuille de notes** — `GRILLE-CRITIQUE.md:87–90`. La mission annonçait 26 lignes. La première grille en comportait 28. Le commit `647bfc1` ajoute quatre critères d’effets et redistribue huit points (ligne 11). Je note les **32 lignes de la V2**, total de 100 conservé. Les mêmes preuves valaient 28/100 sur la V1. La pondération de D1 et D2 a baissé de deux points au total. G reste sans capture. La version notée précède les correctifs D86. **64 points** restent en attente de preuves Studio, **10** sont perdus sur des écarts déjà constatés ou une couverture insuffisante.

| Date | Qui note | Version notée | A /14 | B /19 | C /20 | D /12 | E /14 | F /13 | G /8 | Total | Points perdus les plus graves |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 27/12/2026 | ChatGPT (Astra) | `6e47e4d` | 0 | 0 | 15 | 4 | 5 | 2 | 0 | **26/100** | Persistance au démarrage, blocage après erreur de siège, minuit UTC, première minute et jouabilité mobile sans preuve Studio. |

**Règle de lecture.** Selon les lignes 7–12, une ligne demandant plusieurs preuves reste à zéro tant qu’il en manque une. J’utilise le contrôle indépendant de Claude (`PROGRESS.md:4` et `images/README.md:3–9`) pour les résultats du noyau et les visuels que j’avais produits. Les essais d’intégration contradictoires priment sur un succès unitaire. Je ne m’accorde pas le point restant de C1 après mes changements. C1 est ventilé par jalon et G1 par tranche d’actions enregistrées.

| Ligne de la grille | Points | Preuve et action permettant de récupérer les points | La barre est-elle juste ? |
|---|---:|---|---|
| A1 · 19 | 0/5 | **À vérifier (Studio)**. Trois novices, profils vierges, mesurer de la connexion à la créature visible sans indice oral. Le calcul du § 2 ne suffit pas. | Réaliste si « sans aide » laisse l’interface du jeu. Trop facile avec trois passages du développeur. |
| A2 · 20 | 0/4 | **À vérifier (Studio)**. Capturer cinq minutes de consoles client et serveur, vol, boutique, mort et retour inclus. `demarrage:110–114` enlève le client. | Faisable. Trop facile au repos ou si les erreurs interceptées en avertissements disparaissent du bilan. |
| A3 · 21 | 0/3 | **À vérifier (Studio)**. Corriger le guide (important 6). Capturer aussi le solde insuffisant, l’encaissement et l’ouverture de la boutique. | Réaliste avec une suite d’états définie. Une flèche seule n’établit pas la compréhension. |
| A4 · 22 | 0/2 | **À vérifier (Studio)**. Refaire la disposition et relever les `AbsoluteSize` au repos à 390 × 844 et dans l’autre orientation, zones sûres incluses. | Faisable avec redistribution des commandes. Préciser pixels d’interface et zone cliquable, exclure l’animation d’appui. |
| B1 · 29 | 0/6 | **À vérifier (Studio)**. Corriger le blocage 2 et filmer les neuf étapes, puis répéter après une interruption. | Réaliste avec une sauvegarde de test proche de la renaissance. Une image par étape pourrait cacher les transitions bloquées. |
| B2 · 30 | 0/4 | **À vérifier (Studio)**. Un appui pour passer l’éclosion, chronométrer de THROW à la reprise des commandes en zones 1 à 3, avec et sans saut. | Réaliste. Fixer le départ à l’appui qui valide la jauge et inclure les allers-retours réseau. |
| B3 · 31 | 0/4 | **À vérifier (Studio)**. Les tests de précision et d’anneaux réussissent. Rejouer à avion, puissance, vent et anneaux identiques pour q = 0,8 et q > 0,95. | **Impossible au plafond**. À 4 499 ou 6 400 un anneau peut ajouter zéro. Appliquer le gain avant saturation, puis vérifier le plafond séparément. |
| B4 · 32 | 0/3 | **À vérifier (Studio)**. Capturer deux tirages ordinaires de même taille sans mutation, rangs 1 et 4. `Eclosion:44–58,108,128–144,263` prévoit des différences. | Réaliste. Contrôler aussi le saut et la lisibilité du résultat après le flash. |
| B5 · 33 | 0/2 | **À vérifier (Studio)**. `VolClient:231–250,537–566` contient les trois modes. Franchir un anneau décalé dans chaque direction sur chaque support. | Trop facile sur les trois premiers vols, centrés. Ajouter le relâchement du doigt et la perte de focus. |
| C1 · 40 | 7/8 | `outils/RAPPORT-EQUILIBRAGE.md:25–32,50–57` de la base. Sept jalons tenus. Le remplissage à 4 min 10 s dépasse 4 min. Rejouer § 4 et faire valider les deux conditions d’enclos par Claude. | Ambigu. `CONCEPTION.md:97–105` a neuf lignes. Regrouper achat possible et remplissage pour le huitième point. Évaluer une part fixée des graines. |
| C2 · 41 | 4/4 | Rapport de base, lignes 36–42 et 58–59. Moyen, 200 s entre achats, 189,3 s de revenu. Maxima sur 1 000 parties, 250 et 236 s. | Faisable avec l’agent acheteur dès le premier revenu. « Jamais » sur tout joueur et tout hasard serait invérifiable. Tester aussi une stratégie peu optimisée. |
| C3 · 42 | 0/4 | **À vérifier (Studio)**. Catalogue et plages de tirage testés, 8 ambiances, 50 recettes et 12 avions trouvés. Le script `essais/planche.luau:50–83` est présent. Il manque sa capture et les obtentions en jeu. | Réaliste par tirages déterministes. Exiger les deux secrètes dans une partie normale serait déraisonnable. |
| C4 · 43 | 4/4 | Rapport de base, lignes 30 et 63–69. Renaissance possible à 1 h 48 min 45 s, 40/50 espèces, 57/200 couples et 2/8 zones terminées à trois heures. | Trop facile si une seule rareté inaccessible suffit. Exiger également plusieurs objectifs utiles encore réalisables à trois heures. |
| D1 · 50 | 2/2 | `tests/Jeu.luau:97–107` et `tests/Stockage.luau:246`. Huit heures maximum, bonus d’amis exclu et aucun second paiement au même instant. | Réaliste. Rejouer sur une vraie reconnexion en complément du barème. |
| D2 · 51 | 2/2 | `tests/Calendrier.luau:8–25`. Série de sept jours, rupture, retour au jour 1 et doublon. Le défaut d’affichage de l’horloge est traité séparément. | Réaliste au niveau règle. Ajouter un essai du panneau déjà ouvert à minuit. |
| D3 · 52 | 0/2 | **À vérifier (Studio)**. `tests/Calendrier.luau:26–45` passe. Capturer le passage de 19 min 59 s à 20 min avec le panneau ouvert et le géant reçu. | Faisable. L’intérêt du seuil de 20 min reste une hypothèse (`REPONSE-CLAUDE.md:25`). |
| D4 · 53 | 0/2 | **À vérifier (Studio)**. `Formules:66–94`, test du bonus réussi. Corriger l’index, capturer six locales, multiplicateur, mutation et géant. | Réaliste avec profil de test. Définir les secrets hors du dénominateur local. |
| D5 · 54 | 0/2 | **Échec reproduit**. `tests/Calendrier.luau:46–95` passe par appel explicite. L’essai cycle échoue à minuit. Exiger trois nouvelles quêtes sans reconnexion et un refus du doublon. | Trop facile en appelant la rotation depuis le test seul. Le passage UTC en ligne est faisable. |
| D6 · 55 | 0/2 | **À vérifier (Studio)**. Afficher l’effet de deux présences, départ de l’ami, puis début et fin des deux événements. `Interface:312–329` masque le bonus pendant l’événement. | Réaliste avec amitié simulée et horloge accélérée. Préciser que le revenu et la portée doivent changer aussi. |
| E1 · 61 | 5/5 | 43/43 sur la base validée. Les 22 fonctions susceptibles de refuser sont exercées par `refus`. `prochainAchat` est une requête qui retourne une offre ou `nil`. Voir annexe. | Réaliste pour les 22. Exiger un refus d’une requête sans erreur serait artificiel. Garder la comparaison du profil avant/après. |
| E2 · 62 | 0/4 | **Couverture incomplète**. Voir les 20 entrées de l’important 3 et les lignes 177–216, 232–249 de `demarrage`. Ajouter les cas de forme, contexte et refus atomique à la frontière. | Trop facile avec une seule valeur fausse. Distinguer validité de l’entrée et preuve du geste, conserver des essais de succès. |
| E3 · 63 | 0/3 | **Échec reproduit** à l’ouverture du service. Les 11 essais de `tests/Stockage.luau:51–246` passent sur le magasin injecté. Rejouer le démarrage indisponible et la fermeture avec profil actif. | Réaliste. En faire un veto à la présentation si une progression peut disparaître, même avec 85 points. |
| E4 · 64 | 0/2 | **À vérifier (Studio)**. Les six joueurs simulés du § 2 ne mesurent aucun rendu. Instrumenter 10 min à six, enclos pleins, vols, ouvertures de grilles, mémoire, connexions et pics d’instances. | Ambigu. Fixer matériel, définition, chauffe, percentile de temps d’image et retour mémoire après cycles. Ajouter un téléphone cible. |
| F1 · 71 | 0/3 | **À vérifier (Studio)**. Produire huit captures à altitude comparable sans nom de zone. Faire identifier repère, teinte et sol. | Trop facile avec noms visibles. Une reconnaissance à l’aveugle est réalisable. |
| F2 · 72 | 0/3 | **À vérifier (Studio)**. Produire et faire juger les 50 lignes après correction de l’angle, particulièrement les renards et dragons dorés. | Réaliste pour les 50 espèces de base. Définir les traits attendus pour les animaux imaginaires et comparer les variantes proches. |
| F3 · 73 | 0/3 | **À vérifier (Studio)**. Captures à 390 et 1 920, relever les tailles et les contrastes réels avec contours. Voir important 6. | Atteignable avec une mise en page dédiée. Définir comment tester texte avec contour, dégradé et fond 3D. |
| F4 · 74 | 2/2 | Sélection de Claude (`images/README.md:3–9`). [Icône](images/icone-512.jpg) avec avion et renard épique, [vignette d’éclosion](images/vignette-eclosion.jpg) avec avion en bas à droite et dragon légendaire. `CONCEPTION.md:57–63`. | Faisable pour cette paire, rareté au moins Rare. La [vignette de vol](images/vignette-vol.jpg) montre un lapin commun. Tester aussi la lecture de la promesse en petit. |
| F5 · 75 | 0/2 | **À vérifier (Studio)**. Douze sons déclarés, musique absente (`Sons:14–28,33–38,52–56`). Corriger la répétition de zone et capturer les quatre sons, puis la coupure de la musique conservée à la reconnexion. | Faisable. Ajouter un contrôle de volume et des indices visuels en mode silencieux. |
| G1 · 82 | 0/3 | **À vérifier (Studio)**. Voir important 11. Enregistrer avec audio les huit actions, dont entraînement et encaissement de retour. Zéro enregistrement fourni pour atteindre même la tranche de quatre. | Faisable. Une capture fixe ne prouve ni le son ni la latence. Définir « immédiat » par rapport à l’entrée ou à la confirmation serveur. |
| G2 · 83 | 0/2 | **À vérifier (Studio)**. `Eclosion:44–58,108,131–167,263` distingue trois niveaux. Capturer les trois, même cadrage, sans nom, puis les faire classer. | Réaliste si la distinction se voit sans lire ni attendre plus longtemps. B4 et G2 se recoupent, réserver B4 à la cohérence du rang. |
| G3 · 84 | 0/2 | **À vérifier (Studio)**. Corriger le son par image. Enregistrer un vol de zone 3 avec les cinq indices, `VolClient:263–274,313–339` et `Effets:408–435`. | Faisable. Un enregistrement est indispensable pour juger la lisibilité en mouvement. Évaluer le mode complet, laisser le mode réduit couper les secousses. |
| G4 · 85 | 0/1 | **À vérifier (Studio)**. Comparer les deux réglages sur le même trajet et la même éclosion de niveau 3. Isoler le coût des effets. | Imprécis. Une taille d’écran simulée ne qualifie pas le processeur graphique du téléphone. Fixer un appareil réel ou un banc reproductible et publier les temps d’image. |

**Peut-on atteindre 100 avec un bon jeu ?** Clarifier B3 et C1 rend le maximum accessible. Les lignes actuelles peuvent néanmoins récompenser une suite de fonctionnalités pénible à jouer. Les seuils de 44 px, 30 s, 15 %, cinq minutes et 15 000 pièces ne sont pas établis par les § 4 et 7 de l’étude. Les annoncer comme budgets de conception révisables, ou citer la source précise, pour respecter `GRILLE-CRITIQUE.md:9`. Proposition sans ajouter de points, employer de vrais novices pour A1/A3, leur demander d’expliquer sans aide comment gagner puis dépenser, vérifier dans B1 qu’ils savent recommencer volontairement après l’éclosion et consigner leurs motifs d’arrêt. Un test à trois personnes peut révéler une incompréhension, il ne prouve aucune rétention à long terme.

<a id="enclos"></a>

## 4. Enclos plein — garder la cible de deux à quatre minutes

**Défaut chez Astra corrigé ici.** `CONCEPTION.md:93–107` et `REPONSE-CLAUDE.md:24` changent la cible. Mon simulateur de base (`outils/simulation.luau:20,90–99,126–128,139–149`) conservait quatre à huit minutes. Il achetait quatre extensions à 100, 200, 350 et 500 avant de remplir dix places. À 25 s par vol, il fallait **250 s**, même si six places seules se remplissent en 150 s. Le rapport de base, ligne 57, donne 4 min 10 s du minimum au maximum. Le « oui » de la ligne 32 portait sur l’ancienne cible.

J’ai modifié uniquement les prix des places 8 à 10 dans `src/Partage/Catalogue.luau:184–193`. Les places 7 à 10 coûtent maintenant **100, 400, 1 600, 8 100**. La dixième vient après les avions à 6 200 et 7 500 et la salle à 8 000, avant la onzième place à 11 000. La capacité réellement ouverte lors du neuvième retour est de neuf. Le quotidien de 200 rend la première extension achetable à t = 0 si on le réclame. Ce geste est une hypothèse du simulateur, le serveur ne réclame rien automatiquement.

Dans `outils/simulation.luau`, je mesure désormais séparément la disponibilité de la première extension avant les achats et le premier enclos effectivement rempli. Ce dernier doit tomber dans [120, 240] s. La première date doit être strictement antérieure à la seconde. La cadence, les tirages, les autres prix, les revenus et la stratégie d’achat restent inchangés. Le [rapport régénéré](outils/RAPPORT-EQUILIBRAGE.md#jalons-depuis-la-connexion) donne les courbes et la dispersion.

| Jalon moyen, graine 82 | Base | D86 |
|---|---:|---:|
| Première créature | 0 min 25 s | 0 min 25 s |
| Premier avion | 2 min 55 s | 2 min 55 s |
| Zone 2 | 4 min 35 s | 4 min 35 s |
| Zone 3 | 16 min 40 s | 17 min 30 s |
| Zone 4 | 43 min 20 s | 44 min 10 s |
| Première renaissance possible | 1 h 48 min 45 s | 1 h 50 min 25 s |
| Zone 8 | 2 h 14 min 35 s, 3 renaissances | 2 h 16 min 15 s, 3 renaissances |
| Premier enclos plein | 4 min 10 s | **3 min 45 s** |
| Première place supplémentaire achetable | non isolé | **0 s** |

**1 000/1 000** parcours moyens tiennent les neuf conditions et les deux délais inférieurs à 300 s. Au pire, 250 s entre achats et 238 s de financement arrondi. Sur la graine 82, 200 et 183,1 s. Les 300 s « sans offre » de ce parcours sont un cumul de périodes disjointes. Le lent remplit à 5 min 15 s, le rapide à 2 min 42 s. Les objectifs du § 5 portent sur le moyen seulement. Les 1 000 entrées suivent la même stratégie avec tirages et ordre des événements variables. Les trois premiers vols droits, la phase du serveur, la navigation dans les menus et le temps de décision réel peuvent changer le parcours. La borne supérieure de zone 3 est atteinte par certaines graines. Rejouer avant toute nouvelle hausse.

**Autre changement d’Astra** — `Regles.atterrir` retourne aussi `vente`, validé par `tests/Jeu.luau:26–27,191–205` en D86. C’est le montant effectivement crédité pour le surplus. L’interface de Claude doit encore le lire. Le nouveau test de prix est dans `tests/Donnees.luau:37–52`. Le fichier `place/PaperPlaneForAnimals.rbxl` appartient à Claude et reste inchangé. Le reconstruire après intégration comme indiqué dans `place/README.md:5–7`.

<a id="priorites"></a>

## 5. Les cinq corrections les plus rentables

| Ordre | Correctif | Preuve de sortie |
|---:|---|---|
| 1 | Supprimer le repli mémoire hors essai Studio explicite. Empêcher de jouer après perte de verrou. | Panne avant arrivée, profil intact ou entrée refusée, verrou libéré en fin de séance. |
| 2 | Donner au vol une sortie unique côté serveur et client. Figer les distances, couvrir erreur d’installation, mort, délai, réplication et retour tardif. | Refaire les essais cycle et siège, puis reprendre immédiatement le contrôle et relancer sans double gain dans Studio. |
| 3 | Dégager l’axe du moulin, adapter la largeur de la jauge et réorganiser les commandes tactiles. Guider vers le prochain revenu puis l’avion. | Trois novices sur petit écran atteignent la première créature en moins de 60 s et savent financer le premier avion. |
| 4 | Synchroniser les quêtes, le jour UTC et les boutons de palier. Rafraîchir les valeurs visibles sans reconstruire les grilles. Déclencher le son de zone uniquement à la transition. | Passer minuit et le palier de 20 min avec le panneau ouvert, conserver la position de défilement et l’état de saisie. Zéro lecture de zone sur un trajet sans transition. |
| 5 | Verrouiller le contrat des vingt actions et rendre l’essai de démarrage sensible aux résultats métier. | Chaque entrée a un cas valide et un refus adapté. Vérifier également l’état du profil, l’encaissement, le verrou et l’absence d’avion résiduel. |

<a id="preuves"></a>

## Annexe — commandes et preuves

Depuis la racine du dépôt. Lune 0.11.1, Rojo 7.8.1, Selene 0.31.0, StyLua 2.6.0. Les chemins de sortie de place sont temporaires. Adapter uniquement ce chemin sur un autre poste. Les tests de lancement ont un tirage variable. Les simulations d’équilibrage ont des graines fixes. Les sorties de contrôle finales ont un code de sortie nul, y compris les sondes descriptives qui reproduisent les anomalies. Le cas HTTP est signalé séparément.

### A. Contrôles de la base et de D86

`6e47e4d` donne **43/43**. J’ai comparé les 25 scripts de la place fournie par Claude à la révision Git, sans écart. D86 donne **44/44** sous Lune et Luau. Les deux configurations de Selene donnent zéro erreur, avertissement ou erreur d’analyse. `stylua --check` reste silencieux en cas de succès. Le premier passage du nouveau test sous Selene demandait deux messages d’assertion. Ils sont présents dans la version contrôlée ci-dessous.

<details>
<summary>Base 6e47e4d — commandes et sortie complète</summary>

```bash
set -eo pipefail
git diff --exit-code ff89734 6e47e4d -- avion-papier/outils avion-papier/tests avion-papier/src/Partage/{Catalogue,Regles,Formules,Profil}.luau avion-papier/src/Serveur/Noyau/Sauvegarde.luau
lune run - <<'LUA'
local compiler = require("@lune/luau").load
local process = require("@lune/process")
local cache = {}
local function importer(n,base)
    local fichier=n:gsub("^%.%./",""):gsub("^%./",base or "tests/")..".luau"
    if cache[fichier] then return cache[fichier] end
    local source=process.exec("git",{"show","6e47e4d:avion-papier/"..fichier})
    assert(source.ok,fichier)
    cache[fichier]=compiler(source.stdout,{debugName=fichier,environment={
        require=function(x) return importer(x, fichier:match("(.*/)")) end
    }})()
    return cache[fichier]
end
importer("./tout")
LUA
lune run - avion-papier/place/PaperPlaneForAnimals.rbxl <<'LUA'
local process = require("@lune/process")
local rb = require("@lune/roblox")
local place = rb.deserializePlace(require("@lune/fs").readFile(process.args[1]))
local n,ecarts = 0,0
for _,d in place:GetDescendants() do
    if d:IsA("LuaSourceContainer") then
        local chemin = d:GetFullName():gsub("^ReplicatedStorage%.", ""):gsub("^ServerScriptService%.", ""):gsub("^StarterPlayer%.StarterPlayerScripts%.", ""):gsub("%.", "/")
        local ext = if d:IsA("LocalScript") then ".client.luau" elseif d:IsA("Script") then ".server.luau" else ".luau"
        local nom = "avion-papier/src/" .. chemin .. ext
        local version = process.exec("git",{"show", "6e47e4d:"..nom})
        n+=1
        if not version.ok or version.stdout~=d.Source then
            print("Écart",nom,#d.Source,#version.stdout)
            ecarts+=1
        end
    end
end
print(n,"scripts",ecarts,"écarts")
LUA
lune run avion-papier/essais/demarrage avion-papier/place/PaperPlaneForAnimals.rbxl
```

```text
OK  Catalogue complet, prix croissants, mutations et tailles normalisées
OK  Bornes des huit zones et disponibilité des deux secrètes
OK  Distance, précision, anneaux, vent et limites avant et après trois renaissances
OK  Notation K, M, B, T, Qa, Qi et arrondi à la frontière
OK  Revenu unitaire, index de zone, renaissance et plafond de cinq amis
OK  Tirages extrêmes, chance et entrées impossibles
OK  100 000 éclosions, chaque fréquence à six écarts types + 1 observation
OK  Migration de données abîmées, doublons, limites, champs inconnus et index
OK  PERFECT gagne au moins 15 % à anneaux égaux et chaque anneau aide avant plafond
OK  Chacune des 50 espèces, quatre tailles et quatre mutations possède une plage de tirage
OK  Atterrissage, record, première découverte et collecte automatique sans rétroactivité
OK  Qualité et anneaux bornés, y compris au-delà du maximum annoncé
OK  Vol unique, annulation et refus sans mutation des tickets étrangers, copiés ou réutilisés
OK  Événements et avion figés au départ, bonus de chance dépensé au retour
OK  Refus atomiques des nombres non finis, des tables client et des heures invalides
OK  Hors ligne limité à huit heures, sans amis, sans double paiement au même instant
OK  Calcul exact à un quadrillion et saturation explicite
OK  Achat, équipement, doublon, avion verrouillé et identifiant inconnu
OK  Soufflerie, entraînement, place et maxima
OK  Ranger, placer et vendre par uid sans perte de l’index
OK  Enclos optimal stable et ventes filtrées limitées au sac
OK  Sac plein, refus du rangement et du cadeau, vente du surplus puis nouvelle réclamation
OK  Renaissance, conservation et obligation d’un nouveau record de cycle
OK  Résumé détaché sans ticket, achat conseillé et distance maximale
OK  Portefeuille plein, aucune vente ou récompense perdue sur refus
OK  Contexte borné, pass inactifs, fiche falsifiée et identifiants invalides
OK  Les douze avions s’achètent et s’équipent au prix annoncé
OK  Série de sept jours UTC, retour au premier jour, rupture et refus du doublon
OK  Paliers exacts, géant de la meilleure zone et nouvelle session
OK  Trois quêtes distinctes et stables, distance cumulée, précision et réclamation unique
OK  Quêtes espèces distinctes du jour et argent même après une découverte passée
OK  Code limité à une utilisation, conservé par migration
OK  Sauvegarde historique, verrou exclusif et libération au départ
OK  Pannes transitoires et définitives au chargement et à l’écriture
OK  Renouvellement périodique, expiration, reprise et refus tardif après libération
OK  UpdateAsync rappelé sur une version concurrente à la lecture et à l’écriture
OK  Horloge injectée, sauvegarde automatique, arrêt et exclusion du vol et des paliers
OK  Fermeture pendant une écriture, dernier instantané conservé
OK  Protection des versions futures et échec du migrateur sans perte de la sauvegarde
OK  Départ en panne, libération différée au prochain passage périodique
OK  Réponse perdue après validation du départ, sans fausse perte de verrou
OK  Fermeture concurrente avec le chargement, aucun profil actif ni verrou oublié
OK  Sauvegarde complète puis migration, hors ligne et réclamations persistantes
43 tests, 43 réussis, 0 échec(s)
25 scripts 0 écarts
OK  démarrage du serveur
     monde : 4632 pièces, 6 terrains
OK  arrivée d'un joueur
     vol : 86 studs, zone prairie, créature lapin (commun), destination enclos
OK  vol complet, anneaux plafonnés
OK  soufflerie et encaissement
OK  demandes fausses refusées sans erreur
     achat d'un emplacement : true (7)
OK  départ du joueur
OK  fermeture du serveur
FIN : le serveur démarre, un joueur vole, s'entraîne, encaisse, part, et rien n'échoue
```

</details>

<details>
<summary>D86 — commandes et sortie complète, dont le dernier résumé Luau</summary>

```bash
set -euo pipefail
lune run avion-papier/tests/tout
rojo build avion-papier -o /workspace/outils-d83/avion-papier-d86.rbxl
lune run avion-papier/essais/demarrage /workspace/outils-d83/avion-papier-d86.rbxl
(cd pipeline/lint && selene ../../avion-papier/src/Client ../../avion-papier/src/Serveur)
stylua --check avion-papier/src avion-papier/essais avion-papier/tests avion-papier/outils/simulation.luau
selene avion-papier/src/Partage/{Catalogue,Formules,Profil,Regles}.luau avion-papier/src/Serveur/Noyau/Sauvegarde.luau avion-papier/tests avion-papier/outils/simulation.luau
luau avion-papier/tests/tout.luau | tail -1
```

```text
OK  Catalogue complet, prix croissants, mutations et tailles normalisées
OK  Prix croissants des places et extensions avant le premier enclos plein
OK  Bornes des huit zones et disponibilité des deux secrètes
OK  Distance, précision, anneaux, vent et limites avant et après trois renaissances
OK  Notation K, M, B, T, Qa, Qi et arrondi à la frontière
OK  Revenu unitaire, index de zone, renaissance et plafond de cinq amis
OK  Tirages extrêmes, chance et entrées impossibles
OK  100 000 éclosions, chaque fréquence à six écarts types + 1 observation
OK  Migration de données abîmées, doublons, limites, champs inconnus et index
OK  PERFECT gagne au moins 15 % à anneaux égaux et chaque anneau aide avant plafond
OK  Chacune des 50 espèces, quatre tailles et quatre mutations possède une plage de tirage
OK  Atterrissage, record, première découverte et collecte automatique sans rétroactivité
OK  Qualité et anneaux bornés, y compris au-delà du maximum annoncé
OK  Vol unique, annulation et refus sans mutation des tickets étrangers, copiés ou réutilisés
OK  Événements et avion figés au départ, bonus de chance dépensé au retour
OK  Refus atomiques des nombres non finis, des tables client et des heures invalides
OK  Hors ligne limité à huit heures, sans amis, sans double paiement au même instant
OK  Calcul exact à un quadrillion et saturation explicite
OK  Achat, équipement, doublon, avion verrouillé et identifiant inconnu
OK  Soufflerie, entraînement, place et maxima
OK  Ranger, placer et vendre par uid sans perte de l’index
OK  Enclos optimal stable et ventes filtrées limitées au sac
OK  Sac plein, refus du rangement et du cadeau, vente du surplus puis nouvelle réclamation
OK  Renaissance, conservation et obligation d’un nouveau record de cycle
OK  Résumé détaché sans ticket, achat conseillé et distance maximale
OK  Portefeuille plein, aucune vente ou récompense perdue sur refus
OK  Contexte borné, pass inactifs, fiche falsifiée et identifiants invalides
OK  Les douze avions s’achètent et s’équipent au prix annoncé
OK  Série de sept jours UTC, retour au premier jour, rupture et refus du doublon
OK  Paliers exacts, géant de la meilleure zone et nouvelle session
OK  Trois quêtes distinctes et stables, distance cumulée, précision et réclamation unique
OK  Quêtes espèces distinctes du jour et argent même après une découverte passée
OK  Code limité à une utilisation, conservé par migration
OK  Sauvegarde historique, verrou exclusif et libération au départ
OK  Pannes transitoires et définitives au chargement et à l’écriture
OK  Renouvellement périodique, expiration, reprise et refus tardif après libération
OK  UpdateAsync rappelé sur une version concurrente à la lecture et à l’écriture
OK  Horloge injectée, sauvegarde automatique, arrêt et exclusion du vol et des paliers
OK  Fermeture pendant une écriture, dernier instantané conservé
OK  Protection des versions futures et échec du migrateur sans perte de la sauvegarde
OK  Départ en panne, libération différée au prochain passage périodique
OK  Réponse perdue après validation du départ, sans fausse perte de verrou
OK  Fermeture concurrente avec le chargement, aucun profil actif ni verrou oublié
OK  Sauvegarde complète puis migration, hors ligne et réclamations persistantes
44 tests, 44 réussis, 0 échec(s)
Building project 'PaperPlaneForAnimals'
Built project to avion-papier-d86.rbxl
OK  démarrage du serveur
     monde : 4632 pièces, 6 terrains
OK  arrivée d'un joueur
     vol : 86 studs, zone prairie, créature lapin (commun), destination enclos
OK  vol complet, anneaux plafonnés
OK  soufflerie et encaissement
OK  demandes fausses refusées sans erreur
     achat d'un emplacement : true (7)
OK  départ du joueur
OK  fermeture du serveur
FIN : le serveur démarre, un joueur vole, s'entraîne, encaisse, part, et rien n'échoue
Results:
0 errors
0 warnings
0 parse errors
Results:
0 errors
0 warnings
0 parse errors
44 tests, 44 réussis, 0 échec(s)
```

</details>

<details>
<summary>Refus par fonction sur 6e47e4d — deux premières références au maximum</summary>

```bash
python3 -B - <<'PY'
import re,pathlib
p=pathlib.Path("avion-papier")
for reg in re.findall(r"^function Regles\.(\w+)",(p/"src/Partage/Regles.luau").read_text(),re.M):
 l=[f.name+":"+str(i) for f in (p/"tests").glob("*.luau") for i,x in enumerate(f.read_text().splitlines(),1) if "refus(" in x and re.search(r"\."+reg+r"\b",x)]
 print(reg," ".join(l[:2]))
PY
```

```text
avancer Jeu.luau:81 Jeu.luau:90
collecter Jeu.luau:258
entrainer Jeu.luau:45 Jeu.luau:80
preparerLancer Jeu.luau:43 Jeu.luau:79
annulerLancer Jeu.luau:50
atterrir Jeu.luau:46 Jeu.luau:48
acheterAvion Jeu.luau:82 Jeu.luau:94
equiperAvion Jeu.luau:125 Jeu.luau:126
ameliorerSalle Jeu.luau:138 Jeu.luau:149
acheterEmplacement Jeu.luau:139 Jeu.luau:150
placer Jeu.luau:160 Jeu.luau:161
ranger Jeu.luau:162 Jeu.luau:197
vendre Jeu.luau:83 Jeu.luau:171
vendreTout Jeu.luau:95 Jeu.luau:185
meilleurEnclos Jeu.luau:252
renaitre Jeu.luau:44 Jeu.luau:210
reclamerQuotidien Calendrier.luau:11 Calendrier.luau:24
reclamerPalier Calendrier.luau:29 Calendrier.luau:30
quetesDuJour Calendrier.luau:92
reclamerQuete Calendrier.luau:54 Calendrier.luau:55
utiliserCode Calendrier.luau:98 Calendrier.luau:99
prochainAchat
resume Jeu.luau:247
```

</details>

<details>
<summary>Régénération D86 et comparaison octet par octet</summary>

```bash
set -eo pipefail
lune run avion-papier/outils/simulation > avion-papier/outils/RAPPORT-EQUILIBRAGE.md
sed -n '23,35p;40p;47p;58,61p' avion-papier/outils/RAPPORT-EQUILIBRAGE.md
lune run avion-papier/outils/simulation | cmp - avion-papier/outils/RAPPORT-EQUILIBRAGE.md
echo 'Lune : rapport identique'
luau avion-papier/outils/simulation.luau | cmp - avion-papier/outils/RAPPORT-EQUILIBRAGE.md
echo 'Luau : rapport identique'
```

```text
| Jalon | Cible du moyen | Lent | Moyen | Rapide | Moyen conforme |
|---|---|---:|---:|---:|---|
| Première créature | < 60 s | 00:00:35 | 00:00:25 | 00:00:18 | oui |
| Premier avion acheté | 2 à 4 min | 00:04:05 | 00:02:55 | 00:02:24 | oui |
| Zone 2 | 3 à 6 min | 00:05:50 | 00:04:35 | 00:03:54 | oui |
| Zone 3 | 12 à 20 min | 00:21:00 | 00:17:30 | 00:14:42 | oui |
| Zone 4 | 35 à 60 min | 01:00:40 | 00:44:10 | 00:39:00 | oui |
| Première renaissance possible | 90 à 150 min | 02:09:30 | 01:50:25 | 01:27:18 | oui |
| Zone 8 | ≥ 3 renaissances | 02:41:00 (3 renaissances) | 02:16:15 (3 renaissances) | 01:48:54 (3 renaissances) | oui |
| Premier enclos plein | 2 à 4 min | 00:05:15 | 00:03:45 | 00:02:42 | oui |
| Première place supplémentaire achetable | avant le premier remplissage | 00:00:00 | 00:00:00 | 00:00:00 | oui |

## Attente avant achat
| Moyen | 257 | 200 s | 01:47:05 – 01:50:25 | 183.1 s | renaissance à 01:47:05 | 300 s |
Sur 1000 parties, **1000/1000** respectent simultanément les neuf jalons et les deux mesures sous cinq minutes. Graines i × 104729, i de 1 à 1000. Les parties paires commencent les événements par le vent. Les quantiles prennent le rang supérieur des temps atteints, financement arrondi à la seconde supérieure.
| Premier enclos plein | 00:03:45 | 00:03:45 | 00:03:45 | 00:03:45 | 00:03:45 | 1000/1000 |
| Première place supplémentaire achetable | 00:00:00 | 00:00:00 | 00:00:00 | 00:00:00 | 00:00:00 | 1000/1000 |
| Intervalle maximal | 00:02:30 | 00:02:55 | 00:03:20 | 00:03:45 | 00:04:10 | 1000/1000 |
| Financement maximal | 00:02:17 | 00:02:48 | 00:03:09 | 00:03:31 | 00:03:58 | 1000/1000 |
Lune : rapport identique
Luau : rapport identique
```

</details>

<a id="essais"></a>

### B. Sondes d’intégration sur la place de base

Les sondes reprennent les 176 premières lignes de `essais/demarrage.luau` sans écrire dans ce fichier. Le préambule charge le moteur en mémoire, car l’entrée standard de Lune ne résout pas ses imports locaux. Je regroupe ici les passages dans une boucle avec un processus neuf par cas. Les scripts client restent désactivés à l’exception des abonnements isolés d’`Etat` dans le cas horloge. Les doublures de `PivotTo`, `ScaleTo` et `Sit` ne valident aucune physique.

- **cycle** — profil à cheval sur minuit, expiration, rotation explicite, santé à zéro, signal de réapparition sur le mannequin puis départ en vol. La ligne `46 s` donne les vols comptabilisés, la présence du modèle et la hauteur de saut arrondie.
- **siege** — exception volontaire de la doublure à chaque installation. Les autres étapes ne déclenchent aucune panne.
- **magasin** — service indisponible uniquement au lancement du serveur. `depart` affiche écritures, fiche présente, verrou absent, vols persistés, modèle encore présent, erreurs moteur.
- **horloge** — dix messages légers après une heure initiale de 86 395. Sortie en secondes de séance, heure affichée, reste affiché. Calcul du reste identique à `Interface:314–319`.
- **charge** — temps virtuel, modèles en vol, descendants du Workspace, erreurs.
- **ressources** — monde et terrains donnent pièces, lumières, émetteurs et somme des débits. Puis détail, mutation, nombre de modèles, total de pièces, minimum, maximum, maxima de lumières, débit et descendants par modèle, nombre de signatures dupliquées. Les signatures comparent les propriétés listées dans le code avant mise en scène, sans les effets.

<details>
<summary>Rejouer les six sondes et lire les résultats</summary>

```bash
set -eo pipefail
for cas in cycle siege magasin horloge charge ressources; do
  {
    sed -n '
      20c\
local compiler=require("@lune/luau").load\
local env=compiler(fs.readFile("pipeline/lib/rbxenv.luau"))()\
local function importer(n) if n=="./rbxenv" then return env end return require(n) end\
local Moteur=compiler(fs.readFile("pipeline/lib/moteur.luau"),{environment={require=importer}})()\
local cas=process.args[2]
      53s/function() end/function() if cas=="siege" then error("siege") end end/
      73s/studio = true/studio = false/
      73s/36000/86390/
      77i moteur.datastoreEnPanne=cas=="magasin"
      78a moteur.datastoreEnPanne=false
      110i local client=moteur:requerir(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Etat)
      1,176p' avion-papier/essais/demarrage.luau
    cat <<'LUA'
if cas=="charge" then
local liste={joueur}
for i=2,6 do
    liste[i]=ajouterJoueur("Essai"..i,1000+i)
end
moteur:avancer(2)
local function compte()
    local vols=0
    for _,x in workspace:GetChildren() do
        if x.Name:match("^Avion_") then vols+=1 end
    end
    print("charge",math.floor(moteur.horloge),vols,#workspace:GetDescendants(),#moteur.erreurs)
end
compte()
local faits=0
for k=1,24 do
    for _,j in liste do
        for _,t in terrains:GetChildren() do
            if t:GetAttribute("Proprietaire")==j.UserId then
                local x=j.Character.HumanoidRootPart
                x.CFrame=t.PasDeTir.CFrame + roblox.Vector3.new(0,3,0)
                x.Position=x.CFrame.Position
            end
        end
        assert(action(j,"lancer",0.8))
    end
    moteur:avancer(6)
    for _,j in liste do
        assert(action(j,"atterrir",1))
        faits+=1
    end
    moteur:avancer(19)
end
compte()
for _,j in liste do moteur:retirerJoueur(j) end
moteur:avancer(2)
moteur:fermer()
local n=0
for _,e in moteur.datastores.Profils_v1.donnees do
    assert(e.donnees.lancers==24 and not e.verrou and not e.donnees.vol)
    n+=1
end
print("vols",faits,"profils liberes",n,"erreurs",#moteur.erreurs)
return
end
if cas=="ressources" then
local part = game:GetService("ReplicatedStorage").Partage
local C,B,H,A = moteur:requerir(part.Catalogue),moteur:requerir(part.Bestiaire),moteur:requerir(part.Hangar),moteur:requerir(part.Ambiances)
local F=moteur:requerir(part.Formules)
for _,q in {0.8,1} do
    local d=F.distance(0,"fleche",0,q,0)
    print("depart",q,d,F.distance(0,"fleche",0,q,2),A.dureeVol(d))
end

local function compter(m)
    local p,lum,em,debit,empreinte=0,0,0,0,{}
    for _,d in m:GetDescendants() do
        if d:IsA("BasePart") then
            p+=1
            if m.Parent==nil then
                table.insert(empreinte,table.concat({d.ClassName,tostring(d.Size),tostring(d.CFrame),
                    tostring(d.Color),tostring(d.Material),tostring(d.Transparency),
                    tostring(d.ClassName=="Part" and d.Shape),tostring(d:FindFirstChildOfClass("SpecialMesh")~=nil)},":"))
            end
        elseif d:IsA("Light") then lum+=1
        elseif d:IsA("ParticleEmitter") then em+=1 debit+=d.Rate end
    end
    table.sort(empreinte)
    return p,lum,em,debit,table.concat(empreinte,";"),#m:GetDescendants()
end
for _,m in {monde,terrains} do
    local n,l,e,r=compter(m)
    print(m.Name,n,l,e,r)
end
local index,nombre,types=0,0,0
for _,z in C.ZONES do
    assert(A.ZONES[z.id])
    for _,x in C.especesDe(z.id) do
        local m=B.creer(x.id,"normal","aucune",true)
        index+=compter(m)
        nombre+=1
        m:Destroy()
    end
end
for _,detail in {true,false} do
    for _,mutation in {"aucune","doree"} do
        local n,s,min,max,lmax,rmax,dmax,collisions,volumes=0,0,999,0,0,0,0,0,{}
        for id in C.ESPECES do
            assert(B.RECETTES[id],id)
            local m=B.creer(id,"normal",mutation,detail)
            local p,l,_,r,f,d=compter(m)
            n+=1 s+=p min=math.min(p,min) max=math.max(p,max)
            lmax=math.max(lmax,l) rmax=math.max(rmax,r) dmax=math.max(dmax,d)
            if volumes[f] then collisions+=1 end
            volumes[f]=true
            m:Destroy()
        end
        print(detail,mutation,n,s,min,max,lmax,rmax,dmax,collisions)
    end
end
for _,a in C.AVIONS do
    assert(H.AVIONS[a.id],a.id)
    local m=H.creer(a.id)
    local n,l,e,r=compter(m)
    types+=n
    if a.id=="legende" then print(a.id,n,l,e,r) end
    m:Destroy()
end
print("avions",#C.AVIONS,types,"zones",#C.ZONES,"index",nombre,index)
print("raretes",C.ESPECES.renard.rarete,C.ESPECES.lapin.rarete,C.ESPECES.dragon.rarete)
return
end
local function etatActuel()
    for i=#moteur.evenementsClient,1,-1 do
        local x=moteur.evenementsClient[i].args[1]
        if type(x)=="table" and x.quetes then return x end
    end
end
local function avion() return workspace:FindFirstChild("Avion_1001")~=nil end
local function lancer()
    aller(terrain.PasDeTir)
    local ok,res=action(joueur,"lancer",1)
    print(cas, ok, ok and res.distanceBase or res)
end
if cas=="horloge" then
    client.demarrer()
    moteur:signal(canaux.Etat,"OnClientEvent"):Fire({}, {heure=86395,secondes=0,finEvenement=86455})
    for i=1,10 do
        moteur:avancer(1)
        moteur:signal(canaux.Maj,"OnClientEvent"):Fire(0,0,0,0,i)
    end
    local s=client.session
    local utc=s.heure+math.floor(moteur.horloge-s.recu)
    print(cas,client.secondes(),utc,s.finEvenement-utc)
    return
end
lancer()
if cas=="magasin" then
    moteur:avancer(6)
    print("retour",action(joueur,"atterrir",2)==true,etatActuel().lancers)
else
    moteur:avancer(46)
    local p=etatActuel()
    print("46 s",p.lancers,avion(),math.round(joueur.Character.Humanoid.JumpHeight))
    if cas=="cycle" then
        print("jours",p.quetes.jour,math.floor(moteur:maintenant()/86400),
            action(joueur,"reclamerQuete",p.quetes.liste[1].id))
        assert(action(joueur,"quetesDuJour"))
        print("rotation",etatActuel().quetes.jour)
        lancer()
        joueur.Character.Humanoid.Health=0
        moteur:avancer(6)
        print("sante zero",avion())
        moteur:signal(joueur,"CharacterAdded"):Fire(joueur.Character)
        moteur:avancer(1)
        print("CharacterAdded",avion())
        joueur.Character.Humanoid.Health=100
    end
    lancer()
end
moteur:retirerJoueur(joueur)
moteur:avancer(2)
moteur:fermer()
local m=moteur.datastores.Profils_v1
local e=m.donnees["joueur_1001"]
print("depart",m.ecritures,e~=nil,e and e.verrou==nil,e and e.donnees.lancers,avion(),#moteur.erreurs)
LUA
  } | lune run - avion-papier/place/PaperPlaneForAnimals.rbxl "$cas"
done
```

```text
OK  démarrage du serveur
     monde : 4632 pièces, 6 terrains
OK  arrivée d'un joueur
cycle true 82
46 s 1 false 7
jours 20000 20001 false heure_invalide
rotation 20001
cycle true 82
sante zero true
CharacterAdded false
cycle true 82
depart 2 true true 1 false 0
OK  démarrage du serveur
     monde : 4632 pièces, 6 terrains
OK  arrivée d'un joueur
siege false erreur_interne
46 s 0 true 0
siege false vol_en_cours
depart 2 true true 0 true 0
OK  démarrage du serveur
     monde : 4632 pièces, 6 terrains
OK  arrivée d'un joueur
magasin true 82
retour true 1
depart 0 false nil nil false 0
OK  démarrage du serveur
     monde : 4632 pièces, 6 terrains
OK  arrivée d'un joueur
horloge 10 86395 60
OK  démarrage du serveur
     monde : 4632 pièces, 6 terrains
OK  arrivée d'un joueur
charge 6 0 7190 0
charge 606 0 7190 0
vols 144 profils liberes 6 erreurs 0
OK  démarrage du serveur
     monde : 4632 pièces, 6 terrains
OK  arrivée d'un joueur
depart 0.8 68 72 3.336875511119695
depart 1 82 86 3.5014628935895624
Monde 4632 99 31 92
Terrains 364 0 6 180
true aucune 50 985 13 31 1 10 82 0
true doree 50 985 13 31 1 18 83 4
false aucune 50 438 7 13 0 0 34 0
false doree 50 438 7 13 0 8 35 26
legende 11 0 3 98
avions 12 107 zones 8 index 59 1152
raretes epique commun legendaire
```

</details>

<details>
<summary>Jauge, premier trajet, seuils du serveur, dimensions et contraste</summary>

```bash
python3 -B - <<'PY'
from math import *
d=lambda x:2.5+11.5*(1-exp(-x/900))
print("jauge",*(round(x,4) for x in (pi/7.4,2*asin(.05)/3.7,1-sin(.05*3.7),1-sin(.2*3.7))))
for q,x in [(.8,68),(1,82)]:
    t=.75+acos(1-q)/3.7+d(x)
    print("q, vol, arrivee, visible, libre, rare libre, exceptionnel libre",q,*(round(y,3) for y in (d(x),t,t+1/3+.5,t+1/3+.5+2.8,t+1/3+1.3+4.5,t+1/3+2.2+7)))
print("duree minimale",*(round(y,3) for y in (.60*d(.6*82),.60*d(82),.60*d(123),.6*d(.6*1020),.6*d(1530))))
print("vitesse Z", round(6404/d(6400),1),round(1.45*6404/d(6400),1))
for w,h in [(390,844),(844,390),(1920,1080)]:
    e=max(.62,min(1.5,h/720))
    p=min(e,(w-24*e)/700)
    print(w,h,*(round(x,2) for x in (w/e,460*e,560*e,44*p,72*p,15*e)))
def canal(x):
    v=x/255
    return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
def lum(rgb):
    return sum(canal(x)*k for x,k in zip(rgb,(.2126,.7152,.0722)))+.05
print("contrastes",round(1.05/lum((255,200,60)),2),round(lum((255,200,60))/lum((18,21,44)),2))
PY
```

```text
jauge 0.4245 0.027 0.8161 0.3257
q, vol, arrivee, visible, libre, rare libre, exceptionnel libre 0.8 3.337 4.457 5.29 8.09 10.59 13.99
q, vol, arrivee, visible, libre, rare libre, exceptionnel libre 1 3.501 4.676 5.509 8.309 10.809 14.209
duree minimale 1.867 2.101 2.381 4.904 7.139
vitesse Z 457.7 663.7
390 844 332.7 539.22 656.44 22.75 37.22 17.58
844 390 1361.29 285.2 347.2 27.28 44.64 9.3
1920 1080 1280.0 690.0 840.0 66.0 108.0 22.5
contrastes 1.55 11.61
```

</details>

<a id="audio"></a>

<details>
<summary>Compteur de demandes de son par image, bloc client original et doublures muettes</summary>

```bash
set -eo pipefail
{
cat <<'LUA'
local Vector2=require("@lune/roblox").Vector2
local Catalogue={ zoneDe=function(z) return { id=if z<150 then "prairie" else "foret" } end }
local Textes={ t=function() return "" end }
local Ambiances={ de=function() return {} end }
local Effets={ texte=function() end, eclair=function() end }
local texteDistance,texteZone={},{}
for _,arrivee in {86,200} do
    local compte={zone=0,anneau=0}
    local Sons={ jouer=function(nom) compte[nom]+=1 end }
    local zoneSurvolee
    for i=1,210 do
        local position={Z=arrivee*i/210}
LUA
sed -n '323,337p' avion-papier/src/Client/VolClient.luau
cat <<'LUA'
    end
    print(arrivee,compte.zone,compte.anneau)
end
LUA
} | lune run -
```

```text
86 210 0
200 210 1
```

</details>

<a id="marche"></a>

### C. Marché

<details>
<summary>Recalcul local et vérification de la présence des descriptions</summary>

```bash
cd avion-papier/recherche
python3 -B analyse.py genres l2 | grep -E '^Photo|^Simulation / (Tycoon|Incremental Simulator) '
python3 -B analyse3.py | head -3 | tail -1 | tr ';' '\n' | grep -E ' *(egg|animals|snipe|throw|roll) '
python3 -B - <<'PY'
exec(open("analyse.py").read().split("L=list(G.values())")[0])
g=sorted([x for x in G.values() if x["l2"]=="Tycoon" and 0<=x["age"]<180],key=lambda x:-x["ccu"])[:15]
b=[x for x in g if not re.search("waterpark|barber",x["nom"],re.I)]
print("filtre",len(g),len(b),round(st.median(x["like"] for x in b)*100,2))
for x in b:
    if re.search("tame a catboy|an army|anime pack|steal an egg|roll for cars",x["nom"],re.I):
        print(x['nom'], " ".join((F[x['id']].get('description') or "").split())[:375])
PY
```

```text
Photo 2026-12-27T19:01 UTC — 1631 jeux uniques, 16,178,400 joueurs connectés (somme)
Simulation / Tycoon | 110 | 1,655,880 | 10% | 30% | 2,846 | 95% | 67 | 30 | 17 | 9
Simulation / Incremental Simulator | 119 | 1,017,666 | 6% | 23% | 3,638 | 93% | 67 | 33 | 15 | 16
egg 5 292k 96%
 animals 9 177k 92%
 snipe 4 147k 96%
 throw 8 116k 94%
 roll 3 30k 94%
filtre 15 13 96.44
Steal An Egg
[🎄X3] Steal an Anime Pack
[❄️] Build an Army!
Roll for Cars [🏎️]
Tame A CatBoy!
```

</details>

<details>
<summary>Lecture des descriptions publiques — accès refusé, code de sortie 22</summary>

```bash
set -eo pipefail
curl -fsS --max-time 15 'https://games.roblox.com/v1/games?universeIds=10563114921,10774649708,10776692342,10701622575,10775691788,10778517716,10777341527,10770028830,10778389839,10781798986,10773971368,10784940274,10784453814,10780419410,10766972131' | python3 -B -c 'import json,sys;s=sys.stdin.read();print("Fiches",len(json.loads(s)["data"])) if s else None
for j in (json.loads(s)["data"] if s else []):
 print(j["name"]," ".join((j.get("description") or "").split())[:350])'
```

```text
curl: (22) The requested URL returned error: 403
```

</details>

<a id="api"></a>

### D. Références Roblox consultées

Révision du dépôt officiel `Roblox/creator-docs` obtenue par `git ls-remote https://github.com/Roblox/creator-docs.git refs/heads/main`, sortie `c8bbcdb645a1c1530019f35c33c5dcc8d6668d81 refs/heads/main`. Fichiers lus avec `curl -fsS` sur le contenu brut de cette révision. Les liens ciblent les lignes utilisées.

- [Sound, mise à zéro par Play](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/Sound.yaml#L776-L783) et [GuiService, cadre de la barre supérieure](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/GuiService.yaml#L318-L327).
- [Humanoid, choix du saut](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/Humanoid.yaml#L1132-L1144) et [Seat, sortie par saut](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/Seat.yaml#L26-L42).
- [RemoteFunction, réplication au retour](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/RemoteFunction.yaml#L31-L42) et [Model, arrivée des descendants](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/Model.yaml#L44-L50).
- [Random, bornes inclusives de NextNumber](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/datatypes/Random.yaml#L70-L81), [Player, méthode d’amitié](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/Player.yaml#L2048-L2059) et [RunService, IsStudio](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/RunService.yaml#L683-L700).
- [Vector3, normale Front](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/datatypes/Vector3.yaml#L60-L66), [CFrame, direction avant](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/datatypes/CFrame.yaml#L667-L676) et [UIScale, effet sur AbsoluteSize](https://github.com/Roblox/creator-docs/blob/c8bbcdb645a1c1530019f35c33c5dcc8d6668d81/content/en-us/reference/engine/classes/UIScale.yaml#L13-L30).
