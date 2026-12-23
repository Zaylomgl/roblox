#!/usr/bin/env bash
# Aperçu d'un ou plusieurs mondes : ./mondes/apercu/apercu.sh fjord canyon …
# Avec --affiches en premier, dessine aussi l'icône et la miniature de leur page Roblox.
set -euo pipefail
cd "$(dirname "$0")/../.."
affiches=0
if [ "${1:-}" = "--affiches" ]; then affiches=1 && shift; fi
./fabrique/apercu/outils.sh
for nom in "$@"; do
	lune run mondes/construire "$nom" --pieces
	lune run mondes/apercu/exporter "$nom"
	node mondes/apercu/rendre.mjs "$nom" "mondes/apercus/$nom.jpg"
	node mondes/apercu/comparer.mjs "$nom" # avant / après, pour voir ce que le changement a fait
	if [ "$affiches" = 1 ]; then node mondes/apercu/affiches.mjs "$nom"; fi
	[ -n "${GARDER:-}" ] || rm -f "build/mondes/$nom.bin" # plus de 100 Mo, inutile une fois l'image faite
done
