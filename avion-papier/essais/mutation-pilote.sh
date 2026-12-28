#!/bin/sh
# Essai de mutation de la pose du pilote : on inverse le signe de la bascule sur une COPIE
# du module ; l'essai doit échouer SUR SES CONTRÔLES (pas sur un chargement raté), puis
# réussir sur le module du jeu. La copie vit dans un dossier temporaire à côté de l'essai
# (Lune n'accepte que des chemins relatifs) et elle est retirée à la fin.
# Usage (depuis la racine du dépôt) : sh avion-papier/essais/mutation-pilote.sh
set -u
dossier="avion-papier/essais/.mutation-tmp"
rm -rf "$dossier"; mkdir -p "$dossier"
trap 'rm -rf "$dossier"' EXIT
sed 's#bascule = -math.pi / 2#bascule = math.pi / 2#' avion-papier/src/Partage/Pose.luau > "$dossier/Pose.luau"
if cmp -s "$dossier/Pose.luau" avion-papier/src/Partage/Pose.luau; then
	echo "MUTATION NON APPLIQUÉE : la ligne du signe a changé, l'essai de mutation est à revoir"
	exit 2
fi
echo "--- copie au signe inversé (échec attendu sur les contrôles)"
sortie=$(lune run avion-papier/essais/pilote ./.mutation-tmp/Pose 2>&1)
code_mutation=$?
echo "$sortie"
echo "code de sortie : $code_mutation"
echo "--- module du jeu (réussite attendue)"
lune run avion-papier/essais/pilote
code_jeu=$?
echo "code de sortie : $code_jeu"
# La copie doit avoir été chargée et jugée : la ligne de bilan « échec(s) sur » le prouve.
if [ "$code_mutation" -ne 0 ] && echo "$sortie" | grep -q "échec(s) sur" && [ "$code_jeu" -eq 0 ]; then
	echo "MUTATION DÉTECTÉE : les contrôles échouent sur le signe inversé et réussissent sur le module du jeu"
	exit 0
fi
echo "ESSAI DE MUTATION EN DÉFAUT (copie non chargée, non détectée, ou module du jeu en échec)"
exit 1
