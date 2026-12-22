#!/usr/bin/env bash
# Aperçu d'un ou plusieurs mondes : ./mondes/apercu/apercu.sh fjord canyon …
# Avec --affiches en premier, dessine aussi l'icône et la miniature de leur page Roblox.
set -euo pipefail
cd "$(dirname "$0")/../.."
affiches=0
if [ "${1:-}" = "--affiches" ]; then affiches=1 && shift; fi
[ -d fabrique/apercu/node_modules/three ] || (cd fabrique/apercu && npm ci --silent)
for nom in "$@"; do
	lune run mondes/construire "$nom" --pieces
	lune run mondes/apercu/exporter "$nom"
	node mondes/apercu/rendre.mjs "$nom" "mondes/apercus/$nom.jpg"
	if [ "$affiches" = 1 ]; then node mondes/apercu/affiches.mjs "$nom"; fi
	[ -n "${GARDER:-}" ] || rm -f "build/mondes/$nom.bin" # plus de 100 Mo, inutile une fois l'image faite
done
