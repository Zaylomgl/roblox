#!/usr/bin/env bash
# Lance tout le pipeline : tests du validateur, lint, construction et validation
# de chaque map de maps/, mondes, contrôle de types. S'arrête au premier échec (code de sortie ≠ 0).
#
# Usage : ./pipeline/run.sh            (toutes les maps)
#         ./pipeline/run.sh maps/x.lua (une seule map, sans les mondes ni les types)
set -euo pipefail
cd "$(dirname "$0")/.."

for outil in lune selene stylua; do
	command -v "$outil" >/dev/null || { echo "✖ $outil introuvable (voir pipeline/README.md, section Installation)"; exit 2; }
done

echo "═══ 1/6 Tests du validateur, du noyau, de la Fabrique et des boutiques (4 parts à la fois)"
mkdir -p build
une_part() { # la sortie n'est affichée qu'à la fin, pour ne pas mélanger les parts
	local sortie code=0
	sortie=$(PART="$1/4" lune run pipeline/test -mondes 2>&1) || code=1
	echo "$sortie"
	return "$code"
}
export -f une_part
seq 4 | xargs -P 4 -I{} bash -c 'une_part "$1"' _ {}
python3 pipeline/tests/opencloud_test.py

echo "═══ 2/6 Lint et formatage (pipeline + scripts du jeu)"
selene pipeline/ fabrique/creer.luau fabrique/qualite.luau fabrique/formats.luau fabrique/formes.luau fabrique/themes.luau fabrique/lib/ fabrique/apercu/exporter.luau
(cd pipeline/lint && selene ../../src ../reel ../../mondes)
# fabrique/gabarits/ : fragments, vérifiés une fois assemblés dans maps/ (étape 3/6)
# stylua doit être compilé avec la syntaxe Luau (--features luau) : sans elle, il ignore
# en silence les fichiers qui utilisent des chaînes entre accents graves.
if ! printf 'local _x = `a{1}`\n' | stylua --check - >/dev/null 2>&1; then
	echo "✖ stylua ne comprend pas la syntaxe Luau : réinstaller avec « cargo install --locked stylua@2.6.0 --features luau »"
	exit 2
fi
stylua --check pipeline/ src/ mondes/ fabrique/creer.luau fabrique/qualite.luau fabrique/formats.luau fabrique/formes.luau fabrique/themes.luau fabrique/lib/ fabrique/apercu/exporter.luau

if [ "$#" -gt 0 ]; then maps=("$@"); else maps=(maps/*.lua); fi

echo "═══ 3/6 Lint des scripts de map"
(cd pipeline/lint && selene "${maps[@]/#/../../}")

echo "═══ 4/6 Construction + validation"
echec=0
for map in "${maps[@]}"; do
	nom="$(basename "$map" .lua)"
	lune run pipeline/build "$map" "build/$nom.rbxl" --silencieux --src src
	if ! lune run pipeline/validate "build/$nom.rbxl" reports; then echec=1; fi
	# Lint des scripts embarqués (extraits par le validateur)
	if compgen -G "build/$nom/scripts/*.luau" >/dev/null; then
		(cd pipeline/lint && selene "../../build/$nom/scripts/")
	fi
done

if [ "$#" -eq 0 ]; then
	echo "═══ 5/6 Mondes ouverts : tests, construction, validation (4 à la fois)"
	./mondes/verifier.sh || echec=1
	./mondes/visite/gestes.sh || echec=1 # la visite du navigateur suit-elle toujours le jeu ?
	echo "═══ 6/6 Types : chaque script confronté à l'API officielle de Roblox"
	./pipeline/types/controler.sh || echec=1
fi

if [ "$echec" -ne 0 ]; then
	echo "✖ Au moins une map a des erreurs : voir reports/*.md"
	exit 1
fi
echo "✔ Pipeline terminé sans erreur. Rapports : reports/*.md"
