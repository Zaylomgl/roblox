#!/bin/sh
# Essai de mutation du vol côté joueur : sur une COPIE du jeu, on retire une correction à la
# fois ; l'essai concerné doit échouer à chaque fois, puis tout doit réussir sur le jeu intact.
# Rien n'est modifié dans le dépôt : la copie vit dans un dossier temporaire, retiré à la fin.
# Usage (depuis la racine du dépôt) : sh avion-papier/essais/mutation-client.sh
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

# $1 = essai (client, menage ou decollage) : écrit la sortie dans $sortie, le code dans $code
lancer() {
	if [ "$1" = "client" ]; then
		sortie=$(cd "$racine/depot" && rojo build avion-papier -o "$racine/place.rbxl" 2>&1 \
			&& lune run avion-papier/essais/client "$racine/place.rbxl" 2>&1)
	else
		sortie=$(cd "$racine/depot" && lune run "avion-papier/essais/$1" 2>&1)
	fi
	code=$?
}

# $1 = nom ; $2 = essai ; $3 = fichier (dans avion-papier/src) ; $4 = expression sed ; $5 = message attendu
muter() {
	total=$((total + 1))
	preparer
	fichier="$racine/depot/avion-papier/src/$3"
	cp "$fichier" "$racine/avant"
	sed -i "$4" "$fichier"
	if cmp -s "$fichier" "$racine/avant"; then
		echo "NON APPLIQUÉE  $1 (la ligne visée a changé : mutation à revoir)"
		defauts=$((defauts + 1))
		return
	fi
	lancer "$2"
	if [ "$code" -ne 0 ] && echo "$sortie" | grep -q "$5"; then
		echo "DÉTECTÉE       $1 → « $5 »"
	else
		echo "NON DÉTECTÉE   $1 (code $code)"
		echo "$sortie" | tail -4
		defauts=$((defauts + 1))
	fi
}

muter "les anneaux du vol ne sont plus suivis" client "Client/VolClient.luau" \
	's#local scene = menageVol:suivre(Instance.new("Folder"))#local scene = Instance.new("Folder")#' \
	"anneaux du vol détruits"
muter "les flèches tactiles ne sont plus relâchées" client "Client/VolClient.luau" \
	's#^\ttoucheG, toucheD = false, false$#\t-- retiré pour la mutation#' \
	"l'avion ne dérive pas tout seul"
muter "les traits de vitesse ne sont plus remis à zéro" client "Client/VolClient.luau" \
	's#^\t\tEffets.vitesse(0)$#\t\tEffets.vitesse(1)#' \
	"traits de vitesse remis à zéro"
muter "l'écoute de l'appui n'est plus suivie" client "Client/Eclosion.luau" \
	's#^\tsuivre(UserInputService.InputBegan:Connect(function(entree, traite)$#\tlocal _appui = (UserInputService.InputBegan:Connect(function(entree, traite)#' \
	"écoute de l'appui débranchée"
muter "une réapparition coupe l'éclosion en deux" client "Client/VolClient.luau" \
	's#^\t\tif VolClient.phase == "vol" or VolClient.phase == "envoi" then$#\t\tif VolClient.phase ~= "repos" then#' \
	"pendant l'éclosion : la phase ne change pas"
muter "une étape en échec arrête la restauration" client "Client/VolClient.luau" \
	's#^\tlocal reussi, erreur = pcall(etape)$#\tlocal reussi, erreur = true, etape()#' \
	"phase au repos"
muter "le décollage touche à la caméra après une réapparition" client "Client/VolClient.luau" \
	's#^\t\tif VolClient.phase ~= "vol" or tour ~= monTour then$#\t\tif false then#' \
	"6. réapparition du personnage pendant le décollage"
muter "le registre de ménage n'est plus vidé" menage "Partage/Menage.luau" \
	's#^\tself._aRendre = {}$#\t-- retiré pour la mutation#' \
	"une seule fois"
muter "une panne arrête le ménage" menage "Partage/Menage.luau" \
	's#if not pcall(rendre, aRendre\[rang\]) then#rendre(aRendre[rang]); if false then#' \
	"le nettoyage ne lève pas d'erreur"
muter "le décollage ne ramène pas l'avion à son point de départ" decollage "Partage/Decollage.luau" \
	's#return { recul = 0, cabre = 0, tremblement = 0, serrage = 0, detente = 1, finie = true }#return { recul = 0.2, cabre = 0, tremblement = 0, serrage = 0, detente = 1, finie = true }#' \
	"recul nul"
muter "la détente du décollage fait un saut" decollage "Partage/Decollage.luau" \
	's#^\tlocal parti = k \* k \* k$#\tlocal parti = if k > 0.5 then 1 else 0#' \
	"aucun saut"

muter "la réponse tardive d'un ancien atterrissage finit le vol en cours" client "Client/VolClient.luau" \
	's#if tour ~= monTour and VolClient.phase ~= "repos" then#if false then#' \
	"l'ancienne réponse ne touche pas au vol en cours"
muter "la réponse tardive d'un ancien lancer démarre un vol" client "Client/VolClient.luau" \
	's#^\t\tif tour ~= monTour then$#\t\tif false then#' \
	"l'ancienne réponse ne démarre pas un vol dans la jauge"
muter "rendre la main ne change plus de tour" client "Client/VolClient.luau" \
	's#^\ttour += 1$#\t-- retiré pour la mutation#' \
	"l'ancienne réponse ne"

muter "l'annonce de pose d'office d'un autre vol finit le vol en cours" client "Client/VolClient.luau" \
	's#if VolClient.phase ~= "vol" or numero == nil or numero ~= volEnCours then#if VolClient.phase ~= "vol" then#' \
	"l'annonce de l'ancien vol ne finit pas le nouveau"
muter "la suite différée de l'annonce agit sur un joueur occupé" client "Client/VolClient.luau" \
	's#if VolClient.phase ~= "repos" and tour ~= monTour then#if false then#' \
	"la suite différée n'agit pas sur un joueur occupé"
muter "une ancienne boucle de vol continue dans le tour suivant" client "Client/VolClient.luau" \
	's#if VolClient.phase ~= "vol" or tour ~= monTour then#if VolClient.phase ~= "vol" then#' \
	"18. une ancienne boucle de vol ne continue pas dans le tour suivant"
muter "une ancienne coroutine de vol poursuit après sa boucle" client "Client/VolClient.luau" \
	's#^\t\treturn -- ancien tour : rien ici ne lui appartient plus$#\t\ttour = tour#' \
	"elle n'a pas demandé d'atterrissage"

muter "le vol reprend pendant l'éclosion après la réplication" client "Client/VolClient.luau" \
	's#if tour ~= monTour or VolClient.phase ~= "vol" then#if tour ~= monTour then#' \
	"l'affichage du vol reste caché"
muter "le vol reprend au tour suivant après la réplication" client "Client/VolClient.luau" \
	's#if tour ~= monTour or VolClient.phase ~= "vol" then#if VolClient.phase ~= "vol" then#' \
	"seul le nouveau vol coupe les commandes"
muter "une erreur tardive interrompt le vol suivant" client "Client/VolClient.luau" \
	's#^\t\t\t\tif tour == monTour then$#\t\t\t\tif true then#' \
	"la panne laisse le second vol actif"

echo "--- jeu intact (réussite attendue pour les trois essais)"
preparer
for essai in menage decollage client; do
	lancer "$essai"
	echo "$sortie" | tail -1
	if [ "$code" -ne 0 ]; then
		defauts=$((defauts + 1))
	fi
done
if [ "$defauts" -eq 0 ]; then
	echo "MUTATIONS : $total détectées sur $total, jeu intact réussi"
	exit 0
fi
echo "MUTATIONS : $defauts défaut(s) sur $total"
exit 1
