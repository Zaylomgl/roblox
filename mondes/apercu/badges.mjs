// Images des cinq badges d'un monde (512 × 512), prêtes à envoyer sur le Creator Hub :
//   node mondes/apercu/badges.mjs <nom>
// → build/badges/<nom>/1-Welcome.png … L'icône du monde fait le fond, l'anneau dit le rang du badge.
import { execFileSync } from "node:child_process";
import { mkdir, readFile } from "node:fs/promises";
import { createRequire } from "node:module";

const require = createRequire(new URL("../../fabrique/apercu/", import.meta.url)); // là où les outils sont installés
const { chromium } = require("playwright");
const nom = process.argv[2];
if (!nom) { console.error("Usage : node mondes/apercu/badges.mjs <nom>"); process.exit(2); }
const { BADGES_A_CREER: badges } = JSON.parse(execFileSync("lune", ["run", "pipeline/configuration", nom], { encoding: "utf8" }));
const fond = (await readFile(`mondes/affiches/${nom}-icone.png`)).toString("base64");
const police = (await readFile("fabrique/apercu/node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2")).toString("base64");
const ANNEAUX = { Palier1: ["#e8b083", "#a4622f"], Palier2: ["#f4f7fb", "#97a4b5"], Palier3: ["#ffe89a", "#dd9a1c"] };
const dossier = `build/badges/${nom}`;
await mkdir(dossier, { recursive: true });
const nav = await chromium.launch();
const page = await nav.newPage({ viewport: { width: 512, height: 512 } });
for (const [k, b] of badges.entries()) {
	const [clair, sombre] = ANNEAUX[b.cle] ?? ["#9fe6ff", "#2c7fc4"];
	await page.setContent(`<style>
		@font-face { font-family: L; src: url(data:font/woff2;base64,${police}); }
		body { margin: 0; width: 512px; height: 512px; position: relative; overflow: hidden; background: transparent; }
		.anneau { position: absolute; inset: 6px; border-radius: 50%; background: linear-gradient(160deg, ${clair}, ${sombre}); }
		.image { position: absolute; inset: 34px; border-radius: 50%; background: url(data:image/png;base64,${fond}) center / 118%; box-shadow: inset 0 0 70px 26px rgba(16, 10, 34, .75); }
		.signe { position: absolute; top: 92px; width: 512px; text-align: center; font-size: 190px; line-height: 1.1; filter: drop-shadow(0 8px 10px rgba(0, 0, 0, .55)); }
		.nom { position: absolute; bottom: 66px; left: 56px; width: 400px; text-align: center; font: 46px/1 L; color: #fff; -webkit-text-stroke: 12px #1d1233; paint-order: stroke fill; }
	</style><div class="anneau"></div><div class="image"></div><div class="signe">${b.icone}</div><div class="nom">${b.en}</div>`);
	await page.evaluate(() => document.fonts.ready);
	await page.screenshot({ path: `${dossier}/${k + 1}-${b.en.replace(/[^A-Za-z]+/g, "-").replace(/-$/, "")}.png`, omitBackground: true });
}
await nav.close();
console.log(`✔ ${badges.length} images dans ${dossier}/`);
