#!/usr/bin/env bash
# Aperçu d'un ou plusieurs mondes : ./mondes/apercu/apercu.sh fjord canyon …
set -euo pipefail
cd "$(dirname "$0")/../.."
[ -d fabrique/apercu/node_modules/three ] || (cd fabrique/apercu && npm ci --silent)
for nom in "$@"; do
	lune run mondes/construire "$nom" --pieces
	lune run mondes/apercu/exporter "$nom"
	node mondes/apercu/rendre.mjs "$nom" "mondes/apercus/$nom.jpg"
	[ -n "${GARDER:-}" ] || rm -f "build/mondes/$nom.bin" # plus de 100 Mo, inutile une fois l'image faite
done
