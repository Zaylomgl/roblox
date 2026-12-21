#!/usr/bin/env bash
# Teste, construit et valide des mondes, quatre à la fois.
#   ./mondes/verifier.sh            tous
#   ./mondes/verifier.sh fjord mine ceux-là
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build reports
if [ "$#" -eq 0 ]; then set -- $(basename -s .luau mondes/definitions/*.luau); fi

un() { # la sortie n'est affichée qu'à la fin, pour ne pas mélanger les mondes
	local nom="$1" sortie
	if sortie=$({
		MONDES="$nom" lune run pipeline/test mondes &&
			lune run mondes/construire "$nom" &&
			lune run pipeline/validate "build/$nom.rbxl" reports &&
			(cd pipeline/lint && selene "../../build/$nom/scripts/")
	} 2>&1); then
		echo "✔ $nom : $(grep -c '✔ '"$nom" <<<"$sortie") contrôles réussis"
	else
		echo "✖ $nom"
		echo "$sortie"
		return 1
	fi
}
export -f un
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'un "$1"' _ {}
