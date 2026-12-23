#!/usr/bin/env bash
# Contrôle de types de tous les scripts du jeu, avec le vérificateur du langage de Roblox (Luau) et
# la description officielle de son API : propriété absente de cet objet, valeur du mauvais type,
# écriture interdite, mauvais nombre d'arguments, fonction abandonnée par Roblox.
#   ./pipeline/types/controler.sh             tous les scripts
#   ./pipeline/types/controler.sh a.luau …    ceux-là
# Demande cargo, un compilateur C++ et Node.js. La première fois, l'outil se compile (2 à 3 minutes).
set -euo pipefail
cd "$(dirname "$0")/../.."
ici=pipeline/types
sortie=build/types
api=$sortie/roblox.d.luau
mkdir -p "$sortie"

cargo build --quiet --release --locked --manifest-path "$ici/Cargo.toml" --target-dir "$sortie/outil"
outil=$sortie/outil/release/controle-types
if [ ! -d "$ici/node_modules/@rbxts/types" ]; then
	npm ci --silent --ignore-scripts --prefix "$ici"
fi
if [ "$ici/generer.mjs" -nt "$api" ] || [ "$ici/package-lock.json" -nt "$api" ]; then
	node "$ici/generer.mjs" >"$api.nouveau"
	mv "$api.nouveau" "$api"
fi

# L'outil se contrôle d'abord lui-même : il doit trouver chaque faute volontaire, et rien d'autre.
if ! diff <(grep -n -- '-- FAUTE' "$ici/essai.luau" | cut -d: -f1) \
	<("$outil" "$api" "$ici/essai.luau" | cut -d: -f2 | cut -d' ' -f1 | sort -nu); then
	echo "✖ Le contrôle de types ne trouve plus les fautes volontaires de $ici/essai.luau"
	exit 1
fi

if [ "$#" -eq 0 ]; then
	mapfile -t scripts < <(find src mondes/moteur mondes/studio pipeline/reel -name '*.luau' | sort)
	for map in maps/*.lua; do # scripts des petits jeux, sortis des places construites par le validateur
		dossier="build/$(basename "$map" .lua)/scripts"
		if [ -d "$dossier" ]; then scripts+=("$dossier"/*.luau); fi
	done
	absentes=$(for map in maps/*.lua; do [ -d "build/$(basename "$map" .lua)/scripts" ] || echo x; done | wc -l)
	if [ "$absentes" -gt 0 ]; then echo "  ($absentes petits jeux non construits, donc non lus : ./pipeline/run.sh les construit)"; fi
	set -- "${scripts[@]}"
fi
if ! printf '%s\0' "$@" | xargs -0 -P 4 -n 12 "$outil" "$api"; then
	echo "✖ Contrôle de types : voir les lignes ci-dessus"
	exit 1
fi
echo "✔ Types vérifiés dans $# scripts"
