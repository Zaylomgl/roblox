#!/usr/bin/env bash
# Outils des aperçus en images : installe three.js s'il manque, puis ouvre et referme Chromium.
# Sans lui, s'arrête tout de suite avec la marche à suivre (code 2).
set -euo pipefail
cd "$(dirname "$0")"
[ -d node_modules/three ] || npm ci --silent --no-audit --no-fund
node -e "require('playwright').chromium.launch().then((n) => n.close())" >/dev/null 2>&1 || {
	echo "✖ Playwright introuvable : dans fabrique/apercu/, lancer « npm install --no-save playwright » puis « npx playwright install chromium »"
	exit 2
}
