// Affiches de l'accueil, prises dans la visite elle-même : node mondes/visite/affiches.mjs [monde…]
// (Playwright installé globalement : NODE_PATH=$(npm root -g)). Écrit mondes/visite/affiches/<monde>.webp.
import { createRequire } from "node:module";
import { createServer } from "node:http";
import { readFile, mkdir } from "node:fs/promises";
import { execFileSync } from "node:child_process";

const { chromium } = createRequire(import.meta.url)("playwright");
// lieu montré, angle ajouté à celui de la visite guidée, distance et hauteur (1 : comme la visite)
const VUES = { "lavande-jardin": [0, 0.35, 0.75, 0.6], "pastel-jardin": [0, 0, 0.7, 0.45], "savane-refuge": [1, 0, 0.7, 0.4], "oasis-refuge": [4, 0, 0.7, 0.4], automne: [4, 0, 0.8, 0.5], dinos: [4, 0, 0.62, 0.3], mine: [4, 0, 0.9, 0.7], peche: [2, 0, 0.9, 0.7], nuits: [0, 0, 0.8, 0.6], ville: [0, 0, 1, 1], fjord: [0, 0, 0.9, 0.7], canyon: [3, 0, 0.8, 0.5], jungle: [1, 0, 1, 0.8], volcan: [0, 0, 0.9, 0.6] };
const TYPES = { html: "text/html", js: "text/javascript", mjs: "text/javascript", css: "text/css", json: "application/json", webp: "image/webp" };
const serveur = createServer(async (q, r) => {
	try { const f = q.url.split("?")[0].slice(1) || "index.html"; r.setHeader("content-type", TYPES[f.split(".").pop()] ?? "application/octet-stream"); r.end(await readFile(`build/visite/site/${f}`)); } catch { r.statusCode = 404; r.end(); }
}).listen(0);
const navigateur = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"] });
await mkdir("mondes/visite/affiches", { recursive: true });
const voulus = process.argv.slice(2);
for (const nom of voulus.length ? voulus : Object.keys(VUES)) {
	const page = await navigateur.newPage({ viewport: { width: 1280, height: 720 } });
	page.on("pageerror", (e) => { throw e; });
	await page.goto(`http://127.0.0.1:${serveur.address().port}/#${nom}`);
	await page.waitForFunction(() => globalThis.visite, null, { timeout: 120000 });
	await page.evaluate(([k, tour, loin, haut]) => {
		const v = globalThis.visite;
		v.fini = true; v.auto = 2; v.regler(2);
		document.body.classList.add("photo"); document.getElementById("aide").hidden = true;
		v.guide = { k, t: 5.5 }; v.guider(0); v.guide.a += tour; v.guide.R *= loin; v.guide.h *= haut;
		v.sale = true; v.ombreVue = null;
		for (let q = 0; q < 3; q++) v.image(v.dernier + 20);
	}, VUES[nom]);
	await page.screenshot({ path: `build/visite/${nom}-affiche.png`, timeout: 120000 });
	execFileSync("python3", ["-I", "-c", "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').resize((960,540), Image.LANCZOS).save(sys.argv[2],'WEBP',quality=80)", `build/visite/${nom}-affiche.png`, `mondes/visite/affiches/${nom}.webp`]);
	await page.close();
	console.log(`✔ affiche ${nom}`);
}
await navigateur.close(); serveur.close();
