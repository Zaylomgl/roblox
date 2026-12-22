// Icône (512 × 512) et miniature (1920 × 1080) d'un monde, pour sa page Roblox :
//   node mondes/apercu/affiches.mjs <nom>
// → mondes/affiches/<nom>-icone.png et <nom>-miniature.jpg
//
// MAQUETTES dessinées hors de Roblox : l'image de la page doit montrer le vrai jeu. Refaire la
// même photo dans Roblox Studio avant de publier (cadrages : affiche.luau), puis y poser le titre.
import { execFileSync } from "node:child_process";
import { mkdir, readFile } from "node:fs/promises";
import { existsSync } from "node:fs";
import { createRequire } from "node:module";

const require = createRequire(new URL("../../fabrique/apercu/", import.meta.url)); // là où les outils sont installés
const { chromium } = require("playwright");
const nom = process.argv[2];
const lance = (cmd, ...a) => execFileSync(cmd, a, { encoding: "utf8", maxBuffer: 1e8 }).trim();
const definition = await readFile(`mondes/definitions/${nom}.luau`, "utf8");
const titre = definition.match(/^\ttitre = "(.+)"/m)[1];

// Un monde fabriqué (mondes/fabrique/) écrit les siennes : titres = { "#ffffff", "#ff7fb0" }.
function couleursDuTitre(texte) {
	const [, haut, bas] = texte.match(/titres = \{ "(#\w{6})", "(#\w{6})" \}/);
	return [haut, bas, ""];
}

// Deux couleurs du titre, et l'ambiance de l'image.
const STYLE = {
	dinos: ["#fff36b", "#ff9d2e", ""],
	mine: ["#ffe9a8", "#ff8a3c", ""],
	peche: ["#e6fdff", "#3fc6ff", ""],
	nuits: ["#ffd98a", "#ff5a2a", "brightness(.8) saturate(1.1) hue-rotate(8deg)"],
	ville: ["#ffffff", "#ff7fb0", ""],
	fjord: ["#ffffff", "#8fd4ff", ""],
	canyon: ["#fff0c9", "#ff8246", ""],
	jungle: ["#eaffb0", "#43d66b", ""],
	automne: ["#fff0b8", "#ff6a3a", ""],
	volcan: ["#ffe2a0", "#ff4d2a", ""],
}[nom] ?? couleursDuTitre(definition);

const police = (await readFile("fabrique/apercu/node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2")).toString("base64");
await mkdir("mondes/affiches", { recursive: true });
if (!existsSync(`build/mondes/${nom}-pieces.json`)) lance("lune", "run", "mondes/construire", nom, "--pieces");
if (!existsSync(`build/mondes/${nom}.bin`)) lance("lune", "run", "mondes/apercu/exporter", nom);

const nav = await chromium.launch();
for (const [vue, large, haut, dessin, sortie] of [
	["miniature", 1920, 1080, "1920x1080", `mondes/affiches/${nom}-miniature.jpg`],
	["icone", 512, 512, "1024x1024", `mondes/affiches/${nom}-icone.png`],
]) {
	const camera = lance("lune", "run", "mondes/apercu/affiche", nom, vue).split("\n").pop();
	const fond = `build/mondes/${nom}-${vue}.jpg`;
	lance("node", "mondes/apercu/rendre.mjs", nom, fond, `--taille=${dessin}`, `--finesse=${vue === "icone" ? 1 : 1.25}`, `--camera=${camera}`, `--pieces=build/mondes/${nom}-${vue}.json`);
	const image = (await readFile(fond)).toString("base64");
	const page = await nav.newPage({ viewport: { width: large, height: haut } });
	const texte = titre.replace(/&/g, "&amp;");
	const corps = vue === "icone" ? 0 : Math.min(190, 1750 / (titre.length * 0.5));
	await page.setContent(`<!doctype html><style>
@font-face{font-family:T;src:url(data:font/woff2;base64,${police})}
body{margin:0;width:${large}px;height:${haut}px;overflow:hidden;position:relative}
img{position:absolute;inset:0;width:100%;height:100%;filter:saturate(1.22) contrast(1.06) ${STYLE[2]}}
.ombre{position:absolute;inset:0;background:radial-gradient(ellipse at 50% 55%,transparent 55%,rgba(0,0,20,.42)),linear-gradient(rgba(0,0,25,${vue === "icone" ? 0 : 0.38}),transparent 34%)}
h1{position:absolute;left:0;right:0;top:36px;margin:0;text-align:center;font:400 ${corps}px/1.05 T;white-space:nowrap}
h1 span{position:absolute;left:0;right:0;-webkit-text-stroke:${corps * 0.16}px #1c1430;filter:drop-shadow(0 ${corps * 0.06}px 0 #1c1430)}
h1 b{position:relative;font-weight:400;background:linear-gradient(${STYLE[0]} 30%,${STYLE[1]} 85%);-webkit-background-clip:text;color:transparent}
.cadre{position:absolute;inset:0;box-shadow:inset 0 0 0 14px ${STYLE[1]},inset 0 0 0 19px #1c1430}
</style><img src="data:image/jpeg;base64,${image}"><div class="ombre"></div>${vue === "icone" ? '<div class="cadre"></div>' : `<h1><span>${texte}</span><b>${texte}</b></h1>`}`);
	await page.evaluate(() => Promise.all([document.fonts.ready, ...[...document.images].map((i) => i.decode())]));
	await page.screenshot({ path: sortie, ...(sortie.endsWith("jpg") ? { type: "jpeg", quality: 90 } : {}) });
	await page.close();
	console.log(`✔ ${sortie}`);
}
await nav.close();
