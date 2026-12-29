#!/bin/sh
# Tous les contrôles hors Roblox du jeu « avion en papier », dans l'ordre. S'arrête au
# premier échec (code de sortie ≠ 0). Rien ici ne remplace un essai dans Roblox Studio
# (procédure : avion-papier/essais/PROCEDURE-STUDIO.md).
# Usage (depuis la racine du dépôt) : sh avion-papier/essais/tout.sh [--mutations]
#   --mutations : lance aussi les essais de mutation (plus longs).
# Lire le CODE DE SORTIE, pas la dernière ligne affichée.
set -eu
cd "$(dirname "$0")/../.."

echo "═══ 1/10 Règles du jeu (tests d'Astra)"
lune run avion-papier/tests/tout

echo "═══ 2/10 Guide du premier lancer"
lune run avion-papier/essais/guide

echo "═══ 3/10 Pose du pilote, puis sa mutation (signe inversé sur une copie)"
lune run avion-papier/essais/pilote
sh avion-papier/essais/mutation-pilote.sh

echo "═══ 4/10 Registre de ménage et courbes du décollage"
lune run avion-papier/essais/menage
lune run avion-papier/essais/decollage

echo "═══ 5/10 Événements de serveur : fenêtres, bonus de revenu, bandeau"
lune run avion-papier/essais/evenements

echo "═══ 6/10 Lint et formatage des scripts du jeu"
(cd pipeline/lint && selene ../../avion-papier/src)
stylua --check avion-papier/src avion-papier/essais

if ! command -v rojo >/dev/null; then
	echo "✖ rojo introuvable : la place n'est pas construite, ni l'essai de démarrage ni celui du joueur ne sont lancés"
	exit 2
fi

echo "═══ 7/10 Construction de la place (Rojo)"
place="${TMPDIR:-/tmp}/avion-papier-controle.rbxl"
rojo build avion-papier -o "$place"

echo "═══ 8/10 Essai de démarrage du serveur dans le moteur simulé"
lune run avion-papier/essais/demarrage "$place"
lune run avion-papier/essais/demarrage "$place" public

echo "═══ 9/10 Vol côté joueur dans le moteur simulé (erreurs, réapparitions, décollage)"
lune run avion-papier/essais/client "$place"

echo "═══ 10/10 Bestiaire : une recette par espèce, finitions et tailles"
lune run avion-papier/essais/bestiaire "$place"

if [ "${1:-}" = "--mutations" ]; then
	echo "═══ En plus : mutations de l'essai de démarrage"
	sh avion-papier/essais/mutation-demarrage.sh
	echo "═══ En plus : mutations du vol côté joueur, du ménage et du décollage"
	sh avion-papier/essais/mutation-client.sh
	echo "═══ En plus : mutations des événements de serveur (fenêtres et bandeau)"
	sh avion-papier/essais/mutation-evenements.sh
fi
echo "✔ Contrôles hors Roblox du jeu avion en papier : tous réussis"
