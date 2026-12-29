#!/bin/sh
# Essai de mutation de l'essai de démarrage : sur une COPIE du jeu, on casse une règle à la
# fois ; l'essai de démarrage doit échouer à chaque fois, puis réussir sur le jeu intact.
# Rien n'est modifié dans le dépôt : la copie vit dans un dossier temporaire, retiré à la fin.
# Usage (depuis la racine du dépôt) : sh avion-papier/essais/mutation-demarrage.sh
set -u
racine=$(mktemp -d)
trap 'rm -rf "$racine"' EXIT
defauts=0
total=0

preparer() {
	rm -rf "$racine/depot"
	mkdir -p "$racine/depot/pipeline" "$racine/depot/avion-papier"
	cp -r pipeline/lib "$racine/depot/pipeline/lib"
	cp -r avion-papier/src avion-papier/essais avion-papier/default.project.json "$racine/depot/avion-papier/"
}

# $1 = nom ; $2 = fichier (dans avion-papier/src) ; $3 = expression sed ; $4 = message attendu ;
# $5 = mode de l'essai (« public » : serveur hors Studio), facultatif
muter() {
	total=$((total + 1))
	preparer
	fichier="$racine/depot/avion-papier/src/$2"
	cp "$fichier" "$racine/avant"
	sed -i "$3" "$fichier"
	if cmp -s "$fichier" "$racine/avant"; then
		echo "NON APPLIQUÉE  $1 (la ligne visée a changé : mutation à revoir)"
		defauts=$((defauts + 1))
		return
	fi
	sortie=$(cd "$racine/depot" && rojo build avion-papier -o "$racine/mutant.rbxl" 2>&1 \
		&& lune run avion-papier/essais/demarrage "$racine/mutant.rbxl" ${5:-} 2>&1)
	code=$?
	if [ "$code" -ne 0 ] && echo "$sortie" | grep -q "$4"; then
		echo "DÉTECTÉE       $1 → « $4 »"
	else
		echo "NON DÉTECTÉE   $1 (code $code)"
		echo "$sortie" | tail -3
		defauts=$((defauts + 1))
	fi
}

muter "distances annoncées décalées d'un anneau" "Serveur/Vol.luau" \
	's#^\t\t\tanneaux,$#\t\t\tanneaux + 1,#' "un anneau de plus doit allonger le vol"
muter "la soufflerie ne donne plus de puissance" "Partage/Regles.luau" \
	's#p.puissance += gain#p.puissance += 0#' "la soufflerie n'a pas augmenté la puissance"
muter "l'encaissement ne crédite plus rien" "Partage/Regles.luau" \
	's#p.argent += recu#p.argent += 0#' "l'encaissement n'a rien rapporté"
muter "le lancer n'est plus compté" "Partage/Regles.luau" \
	's#p.lancers += 1#p.lancers += 0#' "le lancer n'est pas compté"
muter "un anneau déclaré est crédité comme deux" "Serveur/Vol.luau" \
	's#Regles.atterrir(profil, vol.lancer, anneaux,#Regles.atterrir(profil, vol.lancer, anneaux + 1,#' "différente de la distance annoncée pour un anneau"
muter "le serveur rappelle la méthode d'amitié dépréciée" "Serveur/Principal.server.luau" \
	's#IsFriendsWithAsync(b.UserId)#IsFriendsWith(b.UserId)#' "l'ami présent n'est pas compté"
muter "les amitiés connues ne sont plus gardées" "Serveur/Principal.server.luau" \
	's#^\t\t\t\t\tamities\[cle\] = reponse$#\t\t\t\t\tamities[cle] = nil#' "une panne passagère a fait perdre l'ami présent"
muter "les paires inconnues ne sont plus redemandées" "Serveur/Principal.server.luau" \
	's#^local RAPPELS_AMIS_MAX = 3#local RAPPELS_AMIS_MAX = 0#' "les paires inconnues ne sont jamais redemandées"
muter "le rappel d'amitié ne s'arrête plus" "Serveur/Principal.server.luau" \
	's#if inconnues > 0 and suivant <= RAPPELS_AMIS_MAX then#if true then#' "le rappel d'amitié ne s'arrête jamais"
muter "le nombre d'arguments n'est plus contrôlé" "Serveur/Principal.server.luau" \
	's/^\tif select("#", ...) ~= (ARITES\[nom\] or 0) then$/\tif false then/' "au lieu de « arguments_invalides »"
muter "l'encaissement public ne demande plus la dalle" "Serveur/Principal.server.luau" \
	's#^\tif Vol.enCours(joueur) or not Terrains.surEncaissement(joueur) then$#\tif false then#' "collecter"
muter "la réserve de demandes ne freine plus" "Serveur/Principal.server.luau" \
	's#^\tif session.jetons < 1 then$#\tif session.jetons < -1e9 then#' "rafale de 40 demandes"
muter "une action nouvelle sans contrôle de frontière" "Serveur/Principal.server.luau" \
	's#^local ARITES = {$#function ACTIONS.cadeauGratuit()\n\treturn true\nend\nlocal ARITES = {#' "action du serveur sans contrôle de frontière"
muter "le numéro de vol n'est plus contrôlé" "Serveur/Vol.luau" \
	's#^\tif numero ~= vol.numero then$#\tif false then#' "numéro de vol périmé a été accepté"
muter "le vol sans retour n'est plus posé par le serveur" "Serveur/Principal.server.luau" \
	's/^\tlocal numero = Vol.numeroDe(joueur)$/\tlocal numero = nil/' "posé une fois par le serveur"
muter "l'action synchroniser disparaît" "Serveur/Principal.server.luau" \
	's#^function ACTIONS.synchroniser()#function ACTIONS.synchroniserAbsente()#' "l'action synchroniser est refusée"
muter "les gains ne passent plus par les fenêtres d'événement" "Serveur/Principal.server.luau" \
	's/return fenetres:avancer(session.profil, session.amis, maintenant)/return Regles.avancer(session.profil, maintenant, contexteDe(session))/' \
	"gain sur la période"
muter "l'annonce ne précède plus l'événement de quinze secondes" "Serveur/Principal.server.luau" \
	's/^local ANNONCE_EVENEMENT = 15/local ANNONCE_EVENEMENT = 10/' "15 attendues"
muter "les attributs d'essai sont ignorés dans Studio" "Serveur/Principal.server.luau" \
	's/return workspace:GetAttribute(nom)/return workspace:GetAttribute("Autre" .. nom)/' \
	"jamais reçu\|tirage sans résultat\|période d'essai"
muter "le tirage rend toujours le même événement" "Serveur/Principal.server.luau" \
	's/local valeur = attributEssai("EssaiTirage")$/local valeur = attributEssai("EssaiTirage") and 0/' "jamais reçu"
muter "un tirage sans résultat lance quand même un événement" "Serveur/Principal.server.luau" \
	's/local prochain = prochainEvenement()$/local prochain = prochainEvenement() or "tailwind"/' "tirage sans résultat"
muter "l'état complet ne porte plus l'annonce en attente" "Serveur/Principal.server.luau" \
	's/annonce = prevu and prevu.id,/annonce = nil,/' "ne porte pas l'annonce en attente"
muter "une récompense ne solde plus les gains avant d'ajouter sa créature" "Serveur/Principal.server.luau" \
	'/^function ACTIONS.reclamerPalier/,/^end/s/if not avancer(session, os.time()) then/if false then/' \
	"récompense : gain"
muter "le contexte de l'instant garde un événement expiré" "Serveur/Principal.server.luau" \
	's/return Fenetres.contexte(session.amis, fenetres:active(maintenant or os.time()))/return Fenetres.contexte(session.amis, fenetres.liste[#fenetres.liste])/' \
	"lancer à l'heure de fin\|ne revient pas à l'ordinaire"
muter "l'atterrissage ne solde plus les gains avant d'ajouter sa créature" "Serveur/Principal.server.luau" \
	'/^function ACTIONS.atterrir/,/^end/s/^\tavancer(session, maintenant)$/\tlocal _ = maintenant/' \
	"atterrissage à l'heure de fin"
muter "une action passe malgré un solde refusé" "Serveur/Principal.server.luau" \
	'/^for nom, regle in SIMPLES do/,/^end/s/if not avancer(session, os.time()) then/if avancer(session, os.time()) == nil then/' \
	"solde refusé : l'action meilleurEnclos"
muter "la période d'essai est lue hors de Studio" "Serveur/Principal.server.luau" \
	's/local essai = attributEssai("EssaiPeriode")/local essai = workspace:GetAttribute("EssaiPeriode")/' \
	"les attributs sont lus hors Studio" public
muter "l'événement forcé est lu hors de Studio" "Serveur/Principal.server.luau" \
	's/local force = attributEssai("EssaiEvenement")/local force = workspace:GetAttribute("EssaiEvenement")/' \
	"au lieu de lucky_skies" public
muter "l'annonce de pose d'office part sans numéro de vol" "Serveur/Principal.server.luau" \
	's/Annonce:FireClient(joueur, "atterrissage_force", resultat, numero)/Annonce:FireClient(joueur, "atterrissage_force", resultat)/' \
	"ne porte pas le numéro du vol"
muter "un identifiant forcé inconnu ouvre un événement" "Serveur/Principal.server.luau" \
	's/if type(force) == "string" and Catalogue.EVENEMENTS.parId\[force\] then/if type(force) == "string" then/' \
	"tirage sans résultat"
muter "le tirage fixé est lu hors de Studio" "Serveur/Principal.server.luau" \
	's/local valeur = attributEssai("EssaiTirage")$/local valeur = workspace:GetAttribute("EssaiTirage")/' \
	"au lieu de lucky_skies" public
muter "les attributs d'essai sont lus hors de Studio" "Serveur/Principal.server.luau" \
	'/^local function attributEssai/,/^end/s/if DANS_STUDIO then/if true then/' \
	"les attributs sont lus hors Studio" public

echo "--- jeu intact (réussite attendue)"
preparer
sortie=$(cd "$racine/depot" && rojo build avion-papier -o "$racine/intact.rbxl" 2>&1 \
	&& lune run avion-papier/essais/demarrage "$racine/intact.rbxl" 2>&1)
code=$?
echo "$sortie" | tail -1
if [ "$code" -ne 0 ]; then
	defauts=$((defauts + 1))
fi
if [ "$defauts" -eq 0 ]; then
	echo "MUTATIONS : $total détectées sur $total, jeu intact réussi"
	exit 0
fi
echo "MUTATIONS : $defauts défaut(s) sur $total"
exit 1
