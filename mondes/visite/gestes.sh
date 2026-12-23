#!/usr/bin/env bash
# La visite bouge-t-elle et compte-t-elle comme le jeu ? ./mondes/visite/gestes.sh [monde…] (tous par défaut)
# Compare les gestes et les règles recopiés en JavaScript à ceux du jeu, sans rien dessiner.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/visite
if [ "$#" -eq 0 ]; then set -- $(basename -s .luau mondes/definitions/*.luau); fi
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'lune run mondes/visite/exporter "$1" >/dev/null && node mondes/visite/verifier.mjs "$1"' _ {}
