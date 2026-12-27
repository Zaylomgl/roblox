#!/bin/sh
# Tous les contrôles hors Roblox du jeu « avion en papier », dans l'ordre. S'arrête au
# premier échec (code de sortie ≠ 0). Rien ici ne remplace un essai dans Roblox Studio.
# Usage (depuis la racine du dépôt) : sh avion-papier/essais/tout.sh [--mutations]
#   --mutations : lance aussi l'essai de mutation de l'essai de démarrage (plus long).
set -eu
cd "$(dirname "$0")/../.."

echo "═══ 1/6 Règles du jeu (tests d'Astra)"
lune run avion-papier/tests/tout

echo "═══ 2/6 Guide du premier lancer"
lune run avion-papier/essais/guide

echo "═══ 3/6 Pose du pilote, puis sa mutation (signe inversé sur une copie)"
lune run avion-papier/essais/pilote
sh avion-papier/essais/mutation-pilote.sh

echo "═══ 4/6 Lint et formatage des scripts du jeu"
(cd pipeline/lint && selene ../../avion-papier/src)
stylua --check avion-papier/src avion-papier/essais

if ! command -v rojo >/dev/null; then
	echo "✖ rojo introuvable : la place n'est pas construite et l'essai de démarrage n'est PAS lancé"
	exit 2
fi

echo "═══ 5/6 Construction de la place (Rojo)"
place="${TMPDIR:-/tmp}/avion-papier-controle.rbxl"
rojo build avion-papier -o "$place"

echo "═══ 6/6 Essai de démarrage dans le moteur simulé"
lune run avion-papier/essais/demarrage "$place"

if [ "${1:-}" = "--mutations" ]; then
	echo "═══ En plus : mutations de l'essai de démarrage"
	sh avion-papier/essais/mutation-demarrage.sh
fi
echo "✔ Contrôles hors Roblox du jeu avion en papier : tous réussis"
