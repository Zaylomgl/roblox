// Aperçu en images d'un monde ouvert : node mondes/apercu/rendre.mjs <nom> [sortie.jpg] [options]
//   --vue=2                une seule vue, plein cadre (sinon quatre vues)
//   --taille=3840x2160     taille de l'image
//   --finesse=2            points calculés par pixel (contours plus doux)
//   --pieces=fichier       autres constructions (scènes des affiches)
//   --camera=x,h,z,x,h,z,champ   vue libre ; h = hauteur au-dessus du sol
//
// Lit build/mondes/<nom>.bin/.json (relief) et build/mondes/<nom>-pieces.json (constructions).
//
// RENDU APPROXIMATIF, dessiné hors de Roblox (three.js) : relief, couleurs, proportions,
// arbres et constructions sont ceux du jeu. Les textures, l'herbe animée, les reflets de
// l'eau, les nuages et l'éclairage sont imités : seul Roblox Studio montre le vrai rendu.
import { createServer } from "node:http";
import { readFile, mkdir } from "node:fs/promises";
import { existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";
import { execFileSync } from "node:child_process";
import { charger } from "./relief.mjs";

const require = createRequire(new URL("../../fabrique/apercu/", import.meta.url)); // là où les outils sont installés
const { chromium } = require("playwright");
const ici = dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2).filter((a) => !a.startsWith("--"));
const option = (n) => process.argv.find((a) => a.startsWith(`--${n}=`))?.split("=")[1];
const [LARGEUR, HAUTEUR] = (option("taille") ?? "1920x1080").split("x").map(Number);
const nom = args[0];
const sortie = args[1] ?? `mondes/apercus/${nom}.jpg`;
const R = await charger(nom);
const infos = R.infos;
const cheminPieces = option("pieces") ?? `build/mondes/${nom}-pieces.json`;
const cheminPeaux = cheminPieces.replace(/\.json$/, "-peaux.json");
const pieces = existsSync(cheminPieces) ? await readFile(cheminPieces, "utf8") : "[]";

const { V, demi, L, S, nuit, sommet, blocs, mailler } = R;
const morceaux = [...blocs.values()].map(mailler);
// un seul tampon binaire pour la page
const total = { pos: 0, tri: 0, eau: 0 };
for (const m of morceaux) { total.pos += m.pos.length / 3; total.tri += m.tri.length; total.eau += m.eau.length / 4; }
const Pp = new Float32Array(total.pos * 3), Pn = new Float32Array(total.pos * 3), Pc = new Float32Array(total.pos * 4), Pg = new Float32Array(total.pos * 2), Pt = new Uint32Array(total.tri), Pe = new Float32Array(total.eau * 4);
{ let v = 0, t = 0, e = 0;
	for (const m of morceaux) { Pp.set(m.pos, v * 3); Pn.set(m.nor, v * 3); Pc.set(m.col, v * 4); Pg.set(m.gen, v * 2); for (let q = 0; q < m.tri.length; q++) Pt[t + q] = m.tri[q] + v; v += m.pos.length / 3; t += m.tri.length; Pe.set(m.eau, e * 4); e += m.eau.length / 4; } }
console.log(`${nom} : ${(total.tri / 3e6).toFixed(2)} M triangles de relief`);
const donnees = { "/pos": Pp, "/nor": Pn, "/col": Pc, "/gen": Pg, "/tri": Pt, "/eau": Pe };

// hauteur des constructions et des arbres en pièces : pour ne pas placer la caméra dedans
const dessus = Float32Array.from(sommet);
for (const p of JSON.parse(pieces)) {
	const r = Math.max(4, Math.max(p.s[0], p.s[2]) / 2);
	for (let x = p.c[0] - r; x <= p.c[0] + r; x += V) for (let z = p.c[2] - r; z <= p.c[2] + r; z += V) {
		const a = Math.round(x / V) + demi, c = Math.round(z / V) + demi;
		if (a >= 0 && c >= 0 && a < L && c < L) dessus[a * L + c] = Math.max(dessus[a * L + c], p.c[1] + p.s[1] / 2);
	}
}
// ---------------------------------------------------------------- vues
const encombre = (x, z) => { const a = Math.round(x / V) + demi, c = Math.round(z / V) + demi; return a < 0 || c < 0 || a >= L || c >= L ? 0 : dessus[a * L + c]; };
const hauteur = (x, z) => { const a = Math.round(x / V) + demi, c = Math.round(z / V) + demi; return a < 0 || c < 0 || a >= L || c >= L ? 0 : Math.max(sommet[a * L + c], infos.mer ?? -500); };
const lieu = (cle) => infos.lieux.find((l) => l.cle === cle);
// Meilleur angle pour photographier un lieu : vue dégagée, horizon lointain, soleil de côté.
function angle(l, recul, haut) {
	let mieux = 0, note = -1e9;
	for (let cap = 0; cap < 360; cap += 15) {
		const a = (cap * Math.PI) / 180, dx = Math.sin(a), dz = Math.cos(a);
		const cx = l.x + dx * recul, cz = l.z + dz * recul, cy = Math.max(l.y + haut, hauteur(cx, cz) + 7);
		let n = -Math.max(0, hauteur(cx, cz) - l.y - haut) * 4;
		for (let t = 0; t < 0.55; t += 0.06) for (const e of [-8, 0, 8]) n -= Math.min(30, Math.max(0, encombre(cx + (l.x - cx) * t + dz * e, cz + (l.z - cz) * t - dx * e) + 3 - (cy + (l.y + 8 - cy) * t))) * 5;
		for (const e of [-0.4, 0, 0.4]) { let m = -9, d = 60; for (; d < 1700; d += 40) { const x = cx - Math.sin(a + e) * d, z = cz - Math.cos(a + e) * d; m = Math.max(m, (hauteur(x, z) - cy) / d); if (m > 0.22) break; } n += d * 0.05 + Math.min(m, 0.3) * 60; }
		n -= Math.abs(dx * S[0] + dz * S[2] - 0.25) * 22;
		if (n > note) { note = n; mieux = cap; }
	}
	return mieux;
}
const cote = (l) => { const recul = l.r * 1.1 + 26, haut = 15 + l.r * 0.24; return { lieu: l.cle, recul, haut, cap: angle(l, recul, haut) }; };
const demandes = [...(infos.vues ?? [])];
for (const l of infos.lieux) if (demandes.length < 4 && !demandes.some((v) => v.lieu === l.cle)) demandes.push(cote(l));
const libre = option("camera")?.split(";").map((c) => c.split(",").map(Number));
const photos = (infos.photos ?? []).map((v) => ({ ...v }));
const choisie = option("vue");
let retenues = photos.length ? [...photos, ...demandes].slice(0, 4) : demandes;
if (choisie) retenues = [retenues[Number(choisie) - 1]];
if (libre) retenues = libre.map((photo) => ({ photo }));
const vues = retenues.map((v) => {
	if (v.photo) { // hauteurs comptées depuis le sol (ou l'eau)
		const [x, h, z, a, g, b, champ] = v.photo;
		return { de: [x, hauteur(x, z) + h, z], vers: [a, hauteur(a, b) + g, b], champ: champ ?? 50 };
	}
	if (v.lieu && v.cap === undefined) v = { ...cote(lieu(v.lieu)), ...v };
	if (v.de) for (let t = 0; t < 0.5; t += 0.02) { // caméra relevée si une colline bouche la vue
		const sol = hauteur(v.de[0] + (v.vers[0] - v.de[0]) * t, v.de[2] + (v.vers[2] - v.de[2]) * t);
		if (!v.sol) v.de[1] = Math.max(v.de[1], sol + 14 + (1 - 2 * t) * 26);
	}
	if (v.de) return { de: v.sol ? [v.de[0], hauteur(v.de[0], v.de[2]) + v.de[1], v.de[2]] : v.de, vers: v.vers, champ: v.champ ?? 62 };
	const l = lieu(v.lieu), a = (v.cap * Math.PI) / 180;
	const x = l.x + Math.sin(a) * v.recul, z = l.z + Math.cos(a) * v.recul;
	return { de: [x, Math.max(l.y + v.haut, hauteur(x, z) + 7), z], vers: [l.x, l.y + (v.vise ?? 10), l.z], champ: v.champ ?? 62 };
});

// Nature : mêmes modèles et mêmes emplacements que dans le jeu
const points = vues.flatMap((v) => { const dx = v.vers[0] - v.de[0], dz = v.vers[2] - v.de[2], n = Math.hypot(dx, dz) || 1; return [[v.de[0], v.de[2]], [v.de[0] + dx / n * Math.min(n, 170), v.de[2] + dz / n * Math.min(n, 170)], [v.vers[0], v.vers[2]]]; });
execFileSync("lune", ["run", "mondes/apercu/nature", nom, points.map((p) => p.map(Math.round).join(",")).join(";")], { stdio: "inherit" });
const natureInfos = await readFile(`build/mondes/${nom}-nature.json`, "utf8");
const natureBin = await readFile(`build/mondes/${nom}-nature.bin`);

const config = JSON.stringify({ lumiere: infos.lumiere, eau: infos.eau, S, nuit, vues, mer: infos.mer, taille: infos.taille, finesse: Number(option("finesse") ?? 1.5) });
const PAGE = `<!doctype html><meta charset="utf-8"><style>html,body{margin:0;overflow:hidden}</style>
<script type="importmap">{"imports":{"three":"/three.module.min.js"}}</script><script type="module" src="/page.js"></script>`;

const serveur = createServer(async (q, s) => {
	if (q.url === "/") { s.setHeader("content-type", "text/html"); return s.end(PAGE); }
	if (q.url === "/config.json") return s.end(config);
	if (q.url === "/page.js") { s.setHeader("content-type", "text/javascript"); return s.end(await readFile(join(ici, "page.js"))); }
	if (q.url === "/pieces") return s.end(pieces);
	if (q.url === "/peaux") return s.end(existsSync(cheminPeaux) ? await readFile(cheminPeaux) : "[]");
	if (q.url === "/nature.json") return s.end(natureInfos);
	if (q.url === "/nature.bin") return s.end(natureBin);
	if (q.url.startsWith("/three")) { s.setHeader("content-type", "text/javascript"); return s.end(await readFile(join(ici, "../../fabrique/apercu/node_modules/three/build", q.url.slice(1)))); }
	const d = donnees[q.url];
	if (d) return s.end(Buffer.from(d.buffer, d.byteOffset, d.byteLength));
	s.statusCode = 404; s.end();
}).listen(0);
const nav = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"] });
const page = await nav.newPage({ viewport: { width: LARGEUR, height: HAUTEUR } });
page.on("console", (m) => { if (m.type() === "info") console.log(m.text()); if (m.type() === "error" && !m.text().includes("404")) { console.error(m.text().slice(0, 1500)); process.exit(1); } });
page.on("pageerror", (e) => { console.error(e.message); process.exit(1); });
await page.goto(`http://127.0.0.1:${serveur.address().port}/`);
await page.waitForFunction(() => document.title === "fini", null, { timeout: 560000 });
await mkdir(dirname(sortie), { recursive: true });
await page.screenshot({ path: sortie, quality: 90, type: "jpeg", timeout: 200000 });
await nav.close(); serveur.close();
console.log(`✔ ${sortie}`);
