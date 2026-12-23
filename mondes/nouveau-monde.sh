#!/usr/bin/env bash
# Fabrique un nouveau monde de bout en bout : un mode que les joueurs réclament dans un paysage peu
# vu, la plus belle graine sur douze, les tests, la place Roblox, des images contrôlées, et sa page
# en français et en anglais.
#
#   ./mondes/nouveau-monde.sh                                 la fabrique choisit
#   ./mondes/nouveau-monde.sh --mode=peche --paysage=karst    options de mondes/fabriquer.luau
#   ./mondes/nouveau-monde.sh --nombre=3                      trois mondes à la suite
#   ./mondes/nouveau-monde.sh --photo                         relit d'abord les classements Roblox
#   ./mondes/nouveau-monde.sh --sans-images                   ni Node ni Chromium requis
#
# Un monde refusé (test en échec, image sombre ou bouchée) est refait avec d'autres graines, trois
# essais au plus, puis abandonné sans laisser de fichiers ; un monde qu'on refaisait revient comme il
# était, même après Ctrl+C. Rien n'est publié sur Roblox.
set -euo pipefail
cd "$(dirname "$0")/.."

nombre=1
images=1
photo=0
essais=3
demande="" # --nom : un monde précis, que l'on refait s'il existe déjà
options=()
for a in "$@"; do
	case "$a" in
	--nombre=*) nombre="${a#*=}" ;;
	--sans-images) images=0 ;;
	--photo) photo=1 ;;
	--nom=*) demande="${a#*=}" && options+=("$a") ;;
	--graine=*) essais=1 && options+=("$a") ;; # une graine donne toujours le même monde
	*) options+=("$a") ;;
	esac
done
case "$nombre" in '' | *[!0-9]* | 0) echo "✖ --nombre attend un nombre entier" && exit 2 ;; esac
if [ -n "$demande" ] && [ "$nombre" != 1 ]; then echo "✖ --nom et --nombre ne vont pas ensemble" && exit 2; fi

if [ "$images" = 1 ]; then ./fabrique/apercu/outils.sh; fi # un outil absent n'est pas un monde raté

fichiers() { # tout ce qu'un monde laisse derrière lui
	printf '%s\n' "build/$1.rbxl" "mondes/definitions/$1.luau" "mondes/lancement/$1.md" "mondes/apercus/$1.jpg" \
		"mondes/affiches/$1-icone.png" "mondes/affiches/$1-miniature.jpg" "reports/$1.json" "reports/$1.md"
}
copie="$(mktemp -d)"
nom=""
garde=1
rendre() { # efface un monde refusé, ou remet celui qu'on refaisait
	if [ "$garde" = 1 ] || [ -z "$nom" ]; then return 0; fi
	fichiers "$nom" | while read -r f; do
		rm -f "$f"
		if [ -e "$copie/${f//\//_}" ]; then cp "$copie/${f//\//_}" "$f"; fi
	done
}
trap 'rendre; rm -rf "$copie"' EXIT
trap 'exit 130' INT TERM
if [ -n "$demande" ]; then
	fichiers "$demande" | while read -r f; do if [ -e "$f" ]; then cp "$f" "$copie/${f//\//_}"; fi; done
fi

finir() { # échoue si le monde ne vaut pas d'être gardé
	stylua "mondes/definitions/$1.luau" || return 1
	echo "═══ $1 : tests, construction, validation"
	./mondes/verifier.sh "$1" || return 1
	if [ "$images" = 1 ]; then
		echo "═══ $1 : images"
		./mondes/apercu/apercu.sh --affiches "$1" || return 1
		node mondes/apercu/beaute.mjs "$1" || return 1
	fi
	echo "═══ $1 : page Roblox"
	lune run mondes/fiches || return 1
	if [ "$images" = 1 ]; then lune run pipeline/test lancement "$1" || return 1; fi
}

if [ "$photo" = 1 ]; then
	echo "═══ Photo des classements Roblox"
	python3 recherche/niche.py
fi

for _ in $(seq "$nombre"); do
	nom="$demande"
	garde=0
	for essai in $(seq "$essais"); do
		echo "═══ Choix et composition (essai $essai sur $essais)"
		if lune run mondes/fabriquer "${options[@]}" ${nom:+"--nom=$nom"} | tee "$copie/journal"; then
			nom="$(tail -n 1 "$copie/journal")"
			if finir "$nom"; then
				garde=1
				break
			fi
			echo "✖ $nom refusé"
		fi
	done
	if [ "$garde" = 0 ]; then
		echo "✖ Aucun monde gardé"
		exit 1
	fi
	echo "✔ $nom : place build/$nom.rbxl · page mondes/lancement/$nom.md · images mondes/affiches/$nom-*"
	echo "NOM=$nom"
done
echo "  Suite : l'essayer dans Roblox Studio, puis suivre sa page dans mondes/lancement/"
