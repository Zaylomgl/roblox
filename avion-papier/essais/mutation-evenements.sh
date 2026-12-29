#!/bin/sh
# Essai de mutation des événements de serveur : sur une COPIE de src, on casse une règle à la
# fois dans Serveur/Fenetres.luau ou Partage/Bandeau.luau ; l'essai « evenements » doit échouer
# SUR SES CONTRÔLES à chaque fois, puis réussir sur les modules du jeu. La copie vit dans un
# dossier temporaire à côté de l'essai (Lune n'accepte que des chemins relatifs), retiré à la fin.
# Usage (depuis la racine du dépôt) : sh avion-papier/essais/mutation-evenements.sh
set -u
# Dossier unique, créé ici et seul nettoyé à la fin : deux lancements ne se gênent pas et rien
# de préexistant n'est effacé. Il reste à côté de l'essai, Lune voulant un chemin relatif.
dossier=$(mktemp -d avion-papier/essais/.mutation-XXXXXX) || exit 2
relatif="./${dossier##*/}/src"
trap 'rm -rf "$dossier"' EXIT
defauts=0
total=0

# $1 = nom ; $2 = fichier (dans src) ; $3 = expression sed ; $4 = contrôle attendu en échec
muter() {
	total=$((total + 1))
	rm -rf "$dossier/src" "$dossier/avant"; mkdir -p "$dossier/src/Serveur"
	cp -r avion-papier/src/Partage "$dossier/src/Partage"
	cp avion-papier/src/Serveur/Fenetres.luau "$dossier/src/Serveur/Fenetres.luau"
	cp "$dossier/src/$2" "$dossier/avant"
	sed -i "$3" "$dossier/src/$2"
	if cmp -s "$dossier/src/$2" "$dossier/avant"; then
		echo "NON APPLIQUÉE  $1 (la ligne visée a changé : mutation à revoir)"
		defauts=$((defauts + 1))
		return
	fi
	sortie=$(lune run avion-papier/essais/evenements "$relatif" 2>&1)
	code=$?
	if [ "$code" -ne 0 ] && echo "$sortie" | grep -q "échec(s) sur" && echo "$sortie" | grep -q "ÉCHEC $4"; then
		echo "DÉTECTÉE       $1 → « $4 »"
	else
		echo "NON DÉTECTÉE   $1 (code $code)"
		echo "$sortie" | tail -3
		defauts=$((defauts + 1))
	fi
}

muter "un lancer à l'heure de fin garde le bonus" "Serveur/Fenetres.luau" \
	's/maintenant >= fenetre.debut and maintenant < fenetre.fin/maintenant >= fenetre.debut and maintenant <= fenetre.fin/' \
	"plus active à l'heure de fin"
muter "le bonus n'est plus dû après la fin de la fenêtre" "Serveur/Fenetres.luau" \
	's/if profil.dernierPassage < fenetre.fin then/if maintenant < fenetre.fin then/' \
	"un seul calcul après la fin"
muter "la dernière seconde est perdue après un calcul en échec" "Serveur/Fenetres.luau" \
	's/if profil.dernierPassage < fenetre.fin then/if not fenetre.close then/' \
	"dernière seconde payée au tarif de l'événement après un échec"
muter "une fenêtre finie est oubliée alors qu'un profil ne l'a pas dépassée" "Serveur/Fenetres.luau" \
	's/if not fenetre.close or fenetre.fin > plusAncien then/if not fenetre.close then/' \
	"quatre fenêtres gardées"
muter "une fenêtre dont la fin n'est pas annoncée est oubliée" "Serveur/Fenetres.luau" \
	's/if not fenetre.close or fenetre.fin > plusAncien then/if fenetre.fin > plusAncien then/' \
	"fenêtre non close gardée"
muter "l'ouverture ne garde que deux fenêtres" "Serveur/Fenetres.luau" \
	's/^\tself.annonce = nil$/\tself.annonce = nil\n\tif #self.liste > 2 then table.remove(self.liste, 1) end/' \
	"quatre fenêtres gardées"
muter "le saut à la fenêtre suivante est oublié" "Serveur/Fenetres.luau" \
	's/if suivante and suivante.debut < maintenant then suivante.debut else maintenant/maintenant/' "deux fenêtres"
muter "la fin est annoncée à chaque battement" "Serveur/Fenetres.luau" \
	's/^\t\tfenetre.close = true$/\t\tfenetre.close = false/' "fin annoncée une seule fois"
muter "une annonce périmée reste affichée aux arrivants" "Serveur/Fenetres.luau" \
	's/if annonce and annonce.heure > maintenant then/if annonce then/' "annonce périmée à son heure"
muter "l'ouverture garde l'annonce" "Serveur/Fenetres.luau" \
	's/^\tself.annonce = nil$/\tself.annonce = self.annonce/' "l'ouverture efface l'annonce"
muter "le contexte oublie les bornes de l'événement" "Serveur/Fenetres.luau" \
	's/^\t\tcontexte.debutEvenement = fenetre.debut$/\t\tcontexte.debutEvenement = nil/' "contexte complet pendant l'événement"
muter "le bandeau reste à zéro seconde" "Partage/Bandeau.luau" \
	'0,/if reste > 0 then/s//if reste >= 0 then/' "masqué à l'heure de fin"
muter "un identifiant inconnu est affiché" "Partage/Bandeau.luau" \
	's/return type(id) == "string" and Catalogue.EVENEMENTS.parId\[id\] ~= nil/return type(id) == "string"/' \
	"identifiant inconnu ignoré"
muter "la fin d'un événement efface l'annonce du suivant" "Partage/Bandeau.luau" \
	's/^\t\tsession.finEvenement = 0$/\t\tsession.finEvenement = 0\n\t\tsession.annonce = nil/' \
	"la fin garde l'annonce du suivant"
muter "un début efface l'annonce d'un autre événement" "Partage/Bandeau.luau" \
	's/if session.annonce == id then/if true then/' "autre événement : l'annonce en attente reste"
muter "un début inconnu efface l'événement en cours" "Partage/Bandeau.luau" \
	's/if message == "evenement" and id == nil then/if message == "evenement" and not Bandeau.connu(id) then/' \
	"début inconnu : l'événement en cours reste"
muter "un début périmé est signalé au joueur" "Partage/Bandeau.luau" \
	's/nouveau = Bandeau.choisir(session, maintenant).genre == "evenement"/nouveau = true/' \
	"début déjà échu"
muter "une annonce périmée reste au bandeau" "Partage/Bandeau.luau" \
	's/local reste = math.floor(nombre(session.heureAnnonce) - maintenant)/local reste = 1 + 0 * maintenant/' \
	"annonce périmée masquée"

echo "--- modules du jeu (réussite attendue)"
lune run avion-papier/essais/evenements
if [ "$?" -ne 0 ]; then
	defauts=$((defauts + 1))
fi
if [ "$defauts" -eq 0 ]; then
	echo "MUTATIONS : $total détectées sur $total, modules du jeu réussis"
	exit 0
fi
echo "MUTATIONS : $defauts défaut(s) sur $total"
exit 1
