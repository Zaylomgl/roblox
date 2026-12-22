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

const require = createRequire(new URL("../../fabrique/apercu/", import.meta.url)); // là où les outils sont installés
const { chromium } = require("playwright");
const ici = dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2).filter((a) => !a.startsWith("--"));
const option = (n) => process.argv.find((a) => a.startsWith(`--${n}=`))?.split("=")[1];
const [LARGEUR, HAUTEUR] = (option("taille") ?? "1920x1080").split("x").map(Number);
const nom = args[0];
const sortie = args[1] ?? `mondes/apercus/${nom}.jpg`;
const infos = JSON.parse(await readFile(`build/mondes/${nom}.json`, "utf8"));
const bin = await readFile(`build/mondes/${nom}.bin`);
const cheminPieces = option("pieces") ?? `build/mondes/${nom}-pieces.json`;
const cheminPeaux = cheminPieces.replace(/\.json$/, "-peaux.json");
const pieces = existsSync(cheminPieces) ? await readFile(cheminPieces, "utf8") : "[]";

// ---------------------------------------------------------------- lecture du relief
const COTE = 32, V = 4;
const blocs = new Map();
for (let p = 0; p < bin.length; ) {
	const i = bin.readInt32LE(p), j = bin.readInt32LE(p + 4), y0 = bin.readInt32LE(p + 8), ny = bin.readInt32LE(p + 12);
	const n = COTE * COTE * ny * 2;
	blocs.set(i * 4096 + j, { i, j, y0, ny, d: bin.subarray(p + 16, p + 16 + n) });
	p += 16 + n;
}
const demi = infos.taille / 2 / V; // en voxels
const L = demi * 2;
const sommet = new Float32Array(L * L).fill(-500); // plus haut solide, pour les ombres portées
for (const b of blocs.values())
	for (let a = 0; a < COTE; a++)
		for (let k = 0; k < b.ny; k++)
			for (let c = 0; c < COTE; c++) {
				const q = (a * b.ny * COTE + k * COTE + c) * 2;
				if (b.d[q + 1] > 1 && b.d[q] > 60) sommet[(b.i * COTE + a + demi) * L + b.j * COTE + c + demi] = (b.y0 + k + b.d[q] / 255) * V;
			}

const nomsMat = infos.matieres;
const defauts = { Grass: [106, 127, 63], Slate: [63, 127, 107], Concrete: [127, 102, 63], Brick: [138, 86, 62], Sand: [143, 126, 95], WoodPlanks: [139, 109, 79], Rock: [102, 108, 111], Glacier: [101, 176, 234], Snow: [195, 199, 218], Sandstone: [137, 90, 71], Mud: [58, 46, 36], Basalt: [30, 30, 37], Ground: [102, 92, 59], CrackedLava: [232, 156, 74], Asphalt: [115, 123, 107], Cobblestone: [132, 123, 90], Ice: [129, 194, 224], LeafyGrass: [115, 132, 74], Salt: [198, 189, 181], Limestone: [206, 173, 148], Pavement: [148, 148, 140] };
const lin = (v) => Math.pow(v / 255, 2.2);
const couleurs = nomsMat.map((n) => (infos.couleurs?.[n] ?? defauts[n] ?? [0, 0, 0]).map(lin));
// genre de texture : 0 roche, 1 herbe, 2 neige/sable, 3 feuillage, 4 lave, 5 pavés (écrit -1 : jamais mêlé à la lave au bord)
const genres = nomsMat.map((n) => ({ Grass: 1, LeafyGrass: 3, Snow: 2, Sand: 2, Salt: 2, Ice: 2, Glacier: 2, CrackedLava: 4, Cobblestone: 5 })[n] ?? 0);

function lire(x, k, z) {
	const b = blocs.get(Math.floor(x / COTE) * 4096 + Math.floor(z / COTE));
	if (!b) return [0, 0];
	const kk = k - b.y0;
	if (kk < 0) return [1, 0];
	if (kk >= b.ny) return [0, 0];
	const q = ((((x % COTE) + COTE) % COTE) * b.ny * COTE + kk * COTE + (((z % COTE) + COTE) % COTE)) * 2;
	const m = b.d[q + 1];
	return m > 1 ? [b.d[q] / 255, m] : [0, 0];
}

const H = infos.lumiere.heure;
const ang = ((H - 6) / 12) * Math.PI;
const nuit = H < 5.6 || H > 18.7;
let S = nuit ? [0.35, 0.75, 0.45] : [Math.cos(ang), Math.max(0.16, Math.sin(ang)), 0.5 * (infos.lumiere.latitude ?? 20) / 40 + 0.15];
{ const n = Math.hypot(...S); S = S.map((v) => v / n); }

function ombre(x, y, z) { // 1 au soleil, 0 à l'ombre
	let clair = 1;
	for (let t = 2; t < 260; t *= 1.13) {
		const ix = Math.round(x + (S[0] * t)) + demi, iz = Math.round(z + (S[2] * t)) + demi;
		if (ix < 0 || iz < 0 || ix >= L || iz >= L) break;
		const h = sommet[ix * L + iz], yy = y + S[1] * t * V;
		if (h > yy) clair = Math.min(clair, 1 - Math.min(1, (h - yy) / (3 + t * 0.35)));
		if (clair <= 0) return 0;
	}
	return clair;
}
function occlusion(x, y, z) {
	let o = 0;
	for (let n = 0; n < 8; n++) {
		const a = n * 0.785;
		for (const r of [2, 6]) {
			const ix = Math.round(x + Math.cos(a) * r) + demi, iz = Math.round(z + Math.sin(a) * r) + demi;
			if (ix < 0 || iz < 0 || ix >= L || iz >= L) continue;
			o += Math.min(1, Math.max(0, (sommet[ix * L + iz] - y) / (r * V * 1.4)));
		}
	}
	return 1 - 0.62 * o / 16;
}

// ---------------------------------------------------------------- maillage (surface nets)
const morceaux = [];
for (const b of blocs.values()) {
	const nx = COTE + 1, ny = b.ny + 1, nz = COTE + 1;
	const X0 = b.i * COTE - 1, Z0 = b.j * COTE - 1, K0 = b.y0;
	const D = new Float32Array((nx + 1) * (ny + 1) * (nz + 1)), Mt = new Uint8Array(D.length);
	const ix = (a, k, c) => (a * (ny + 1) + k) * (nz + 1) + c;
	let plein = 0;
	for (let a = 0; a <= nx; a++) for (let c = 0; c <= nz; c++) {
		const dedans = a > 0 && a <= COTE && c > 0 && c <= COTE;
		for (let k = 0; k <= ny; k++) {
			const q = ix(a, k, c);
			if (dedans && k < b.ny) {
				const r = ((a - 1) * b.ny * COTE + k * COTE + c - 1) * 2, m = b.d[r + 1];
				if (m > 1) { D[q] = b.d[r] / 255; Mt[q] = m; plein++; }
			} else {
				const [o, m] = lire(X0 + a, K0 + k, Z0 + c);
				D[q] = o; Mt[q] = m;
			}
		}
	}
	const idx = new Int32Array(D.length).fill(-1);
	const pos = [], nor = [], col = [], gen = [], tri = [];
	for (let a = 0; a < nx; a++) for (let k = 0; k < ny; k++) for (let c = 0; c < nz; c++) {
		let masque = 0, sx = 0, sy = 0, sz = 0, n = 0;
		const v = [];
		for (let e = 0; e < 8; e++) { const d = D[ix(a + (e & 1), k + ((e >> 1) & 1), c + (e >> 2))]; v[e] = d; if (d > 0.5) masque |= 1 << e; }
		if (masque === 0 || masque === 255) continue;
		for (let e = 0; e < 8; e++) for (const bit of [1, 2, 4]) {
			if (e & bit) continue;
			const f = e | bit;
			if (((masque >> e) & 1) === ((masque >> f) & 1)) continue;
			const t = (0.5 - v[e]) / (v[f] - v[e]);
			sx += (e & 1) + (bit === 1 ? t : 0); sy += ((e >> 1) & 1) + (bit === 2 ? t : 0); sz += (e >> 2) + (bit === 4 ? t : 0); n++;
		}
		const px = X0 + a + sx / n + 0.5, py = (K0 + k + sy / n + 0.5) * V, pz = Z0 + c + sz / n + 0.5;
		let gx = 0, gy = 0, gz = 0; const cc = [0, 0, 0]; let poids = 0; const gg = [0, 0, 0, 0, 0, 0];
		for (let e = 0; e < 8; e++) {
			gx += v[e] * (e & 1 ? -1 : 1); gy += v[e] * ((e >> 1) & 1 ? -1 : 1); gz += v[e] * (e >> 2 ? -1 : 1);
			const m = Mt[ix(a + (e & 1), k + ((e >> 1) & 1), c + (e >> 2))];
			if (m > 1) { const w = v[e] * ((e >> 1) & 1 ? 2 : 1); poids += w; for (let q = 0; q < 3; q++) cc[q] += couleurs[m][q] * w; gg[genres[m]] += w; }
		}
		const g = Math.hypot(gx, gy, gz) || 1;
		const nn = [gx / g, gy / g, gz / g];
		idx[ix(a, k, c)] = pos.length / 3;
		pos.push(px * V, py, pz * V); nor.push(...nn);
		const o = ombre(px + nn[0], py + nn[1] * V + 1, pz + nn[2]), ao = occlusion(px, py, pz);
		col.push(cc[0] / poids, cc[1] / poids, cc[2] / poids, o);
		let gm = 0; for (let q = 1; q < 6; q++) if (gg[q] > gg[gm]) gm = q;
		gen.push(gm === 5 ? -1 : gm, ao);
	}
	for (let a = 0; a < nx; a++) for (let k = 0; k < ny; k++) for (let c = 0; c < nz; c++) {
		const s = D[ix(a, k, c)] > 0.5;
		const face = (p, q, r, t, inverse) => {
			const A = idx[p], B = idx[q], C = idx[r], E = idx[t];
			if (A < 0 || B < 0 || C < 0 || E < 0) return;
			if (inverse) tri.push(A, C, B, A, E, C); else tri.push(A, B, C, A, C, E);
		};
		if (k && c && a < nx && s !== D[ix(a + 1, k, c)] > 0.5) face(ix(a, k - 1, c - 1), ix(a, k, c - 1), ix(a, k, c), ix(a, k - 1, c), !s);
		if (a && c && k < ny && s !== D[ix(a, k + 1, c)] > 0.5) face(ix(a - 1, k, c - 1), ix(a - 1, k, c), ix(a, k, c), ix(a, k, c - 1), !s);
		if (a && k && c < nz && s !== D[ix(a, k, c + 1)] > 0.5) face(ix(a - 1, k - 1, c), ix(a, k - 1, c), ix(a, k, c), ix(a - 1, k, c), !s);
	}
	// surface de l'eau
	const eau = [];
	for (let a = 0; a < COTE; a++) for (let c = 0; c < COTE; c++) {
		for (let k = b.ny - 1; k >= 0; k--) {
			const q = (a * b.ny * COTE + k * COTE + c) * 2;
			if (b.d[q + 1] === 1) {
				const y = (b.y0 + k + b.d[q] / 255) * V;
				let fond = k; while (fond >= 0 && b.d[(a * b.ny * COTE + fond * COTE + c) * 2 + 1] === 1) fond--;
				eau.push((b.i * COTE + a) * V, y, (b.j * COTE + c) * V, y - (b.y0 + fond + 1) * V);
				break;
			}
		}
	}
	morceaux.push({ pos: new Float32Array(pos), nor: new Float32Array(nor), col: new Float32Array(col), gen: new Float32Array(gen), tri: new Uint32Array(tri), eau: new Float32Array(eau) });
}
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
