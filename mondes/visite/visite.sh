#!/usr/bin/env bash
# Prépare la visite sur téléphone : ./mondes/visite/visite.sh [monde…] (tous par défaut, ceux de la
# fabrique compris ; un seul nom suffit pour juger un nouveau monde)
# → build/visite/site, à publier tel quel. Demande Lune, Node et Python avec NumPy et Pillow.
set -euo pipefail
cd "$(dirname "$0")/../.."
[ -d fabrique/apercu/node_modules/meshoptimizer ] || (cd fabrique/apercu && npm ci --silent)
mondes=("$@")
[ ${#mondes[@]} -gt 0 ] || mapfile -t mondes < <(basename -s .luau -a mondes/definitions/*.luau)
un() {
	mkdir -p build/visite
	lune run mondes/construire "$1" --pieces >/dev/null
	lune run mondes/apercu/exporter "$1" >/dev/null
	lune run mondes/visite/exporter "$1"
	lune run mondes/apercu/nature "$1" tout
	node mondes/visite/verifier.mjs "$1"
	node mondes/visite/emballer.mjs "$1"
	rm -f "build/mondes/$1.bin" # très lourd, refait à chaque fois
}
export -f un
mkdir -p build/visite/site
[ build/visite/site/matieres.webp -nt mondes/visite/matieres.py ] || python3 mondes/visite/matieres.py
printf '%s\n' "${mondes[@]}" | xargs -P "${JOBS:-2}" -I{} bash -euo pipefail -c 'un {}'
node mondes/visite/site.mjs
