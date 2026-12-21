// Aperçu en images d'un monde ouvert : node mondes/apercu/rendre.mjs <nom> [sortie.jpg] [--vue n]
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

const require = createRequire(import.meta.url);
const { chromium } = require("playwright");
const ici = dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2).filter((a) => !a.startsWith("--"));
const nom = args[0];
const sortie = args[1] ?? `mondes/apercus/${nom}.jpg`;
const infos = JSON.parse(await readFile(`build/mondes/${nom}.json`, "utf8"));
const bin = await readFile(`build/mondes/${nom}.bin`);
const cheminPieces = `build/mondes/${nom}-pieces.json`;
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
// genre de texture : 0 roche, 1 herbe, 2 neige/sable, 3 feuillage, 4 lave
const genres = nomsMat.map((n) => ({ Grass: 1, LeafyGrass: 3, Snow: 2, Sand: 2, Salt: 2, Ice: 2, Glacier: 2, CrackedLava: 4 })[n] ?? 0);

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
		let gx = 0, gy = 0, gz = 0; const cc = [0, 0, 0]; let poids = 0; const gg = [0, 0, 0, 0, 0];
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
		let gm = 0; for (let q = 1; q < 5; q++) if (gg[q] > gg[gm]) gm = q;
		gen.push(gm, ao);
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
const vues = demandes.map((v) => {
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

const PAGE = `<!doctype html><meta charset="utf-8"><style>html,body{margin:0;overflow:hidden}</style>
<script type="importmap">{"imports":{"three":"/three.module.min.js"}}</script><script type="module">
import * as THREE from "three";
const I = ${JSON.stringify({ lumiere: infos.lumiere, eau: infos.eau, S, nuit, vues, mer: infos.mer, taille: infos.taille })};
const lire = async (u, T) => new T(await (await fetch(u)).arrayBuffer());
const [pos, nor, col, gen, tri, eau] = await Promise.all([lire("/pos", Float32Array), lire("/nor", Float32Array), lire("/col", Float32Array), lire("/gen", Float32Array), lire("/tri", Uint32Array), lire("/eau", Float32Array)]);
const pieces = await (await fetch("/pieces")).json();
const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true, logarithmicDepthBuffer: false });
r.setSize(innerWidth, innerHeight); r.setPixelRatio(1); r.autoClear = false; r.setScissorTest(true);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
document.body.appendChild(r.domElement);
const c3 = (c) => new THREE.Vector3(...c.map((v) => Math.pow(v / 255, 2.2)));
const A = I.lumiere.atmosphere;
const E = I.lumiere.etalonnage;
const communs = {
	S: { value: new THREE.Vector3(...I.S) }, brume: { value: c3(A.couleur) }, declin: { value: c3(A.declin) },
	densite: { value: 0.00006 + A.densite * A.densite * 0.0021 + A.brume * 0.00006 }, eblouissement: { value: A.eblouissement },
	amb: { value: c3(I.lumiere.exterieur).multiplyScalar(1.45) }, nuit: { value: I.nuit ? 1 : 0 }, haut: { value: Math.max(0, I.S[1]) },
	force: { value: I.lumiere.luminosite * (I.nuit ? 0.2 : 0.46) }, nuage: { value: I.lumiere.nuages.couverture }, cNuage: { value: c3(I.lumiere.nuages.couleur) },
	expo: { value: I.lumiere.exposition ?? 1 }, sat: { value: 1 + E.saturation }, contraste: { value: 1 + E.contraste }, teinte: { value: c3(E.teinte) },
};
const OUTILS = \`
uniform vec3 S, brume, declin, amb, cNuage, teinte; uniform float densite, eblouissement, nuit, haut, force, nuage, expo, sat, contraste;
float ha(vec3 p){ p = fract(p * .3183099 + .1); p *= 17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float br(vec3 x){ vec3 i=floor(x), f=fract(x); f=f*f*(3.-2.*f); return mix(mix(mix(ha(i),ha(i+vec3(1,0,0)),f.x),mix(ha(i+vec3(0,1,0)),ha(i+vec3(1,1,0)),f.x),f.y),mix(mix(ha(i+vec3(0,0,1)),ha(i+vec3(1,0,1)),f.x),mix(ha(i+vec3(0,1,1)),ha(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fb(vec3 p){ float t=0., a=.5; for(int i=0;i<5;i++){ t+=br(p)*a; p=p*2.03+1.7; a*=.5; } return t; }
vec3 teinteSoleil(){ return mix(vec3(1.,.62,.36), vec3(1.,.95,.86), smoothstep(.12,.6,haut)) * mix(1., .55, nuit) * mix(vec3(1.), vec3(.6,.75,1.2), nuit); }
vec3 ciel(vec3 d){
	float h = max(d.y, 0.);
	vec3 zenith = mix(vec3(.10,.26,.58), vec3(.004,.008,.022), nuit);
	zenith = mix(zenith, zenith * vec3(1.1,.8,.8) + declin*.12, 1.-smoothstep(.1,.5,haut));
	vec3 bas = mix(brume, declin, .35) * mix(1., .12, nuit);
	vec3 c = mix(bas, zenith, 1.-exp(-h*3.6));
	float s = max(dot(d,S),0.);
	c += teinteSoleil() * (pow(s, 900.)*14.*(1.-nuit*.7) + pow(s, 24.)*.32*(.5+eblouissement) + pow(s,5.)*.13*(.5+eblouissement));
	if (d.y > .015) { vec2 q = d.xz/(d.y+.08)*1.5; float n = fb(vec3(q,3.)); float n2 = fb(vec3(q+S.xz*.16,3.)); float m = smoothstep(1.-nuage*.86, 1.12-nuage*.5, n+.28); vec3 cn = mix(cNuage*.5, cNuage*1.05+teinteSoleil()*.25, clamp(.6+(n-n2)*5.,0.,1.)) * mix(1.,.07,nuit); c = mix(c, cn, m*smoothstep(.015,.16,d.y)*.9); 
		c += nuit*step(.9975, ha(floor(d*320.)))*(1.-m)*.8; }
	return c; }
vec3 voiler(vec3 c, vec3 p, vec3 o){ float dist = length(p-o); float bas = exp(-max(p.y,0.)*.0016); float f = 1.-exp(-pow(dist*densite*mix(.55,1.,bas),1.15)); vec3 d = normalize(p-o); vec3 b = mix(ciel(normalize(vec3(d.x, .03+max(d.y,0.)*.4, d.z))), brume*mix(1.,.1,nuit), .4); return mix(c, b, clamp(f,0.,.985)); }
vec3 finir(vec3 c){ c *= expo; c = c*teinte; c = (c*(2.51*c+.03))/(c*(2.43*c+.59)+.14); float l = dot(c, vec3(.3,.59,.11)); c = mix(vec3(l), c, sat*.78); c = pow(clamp(c,0.,1.), vec3(1./2.2)); return clamp((c-.5)*contraste+.5, 0., 1.); }
\`;
const scene = new THREE.Scene();
const g = new THREE.BufferGeometry();
g.setAttribute("position", new THREE.BufferAttribute(pos, 3)); g.setAttribute("normal", new THREE.BufferAttribute(nor, 3));
g.setAttribute("col", new THREE.BufferAttribute(col, 4)); g.setAttribute("gen", new THREE.BufferAttribute(gen, 2)); g.setIndex(new THREE.BufferAttribute(tri, 1));
const terrain = new THREE.ShaderMaterial({ uniforms: communs, side: THREE.DoubleSide,
	vertexShader: "attribute vec4 col; attribute vec2 gen; varying vec4 vc; varying vec2 vg; varying vec3 vp, vn; void main(){ vc=col; vg=gen; vp=position; vn=normal; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }",
	fragmentShader: OUTILS + \`varying vec4 vc; varying vec2 vg; varying vec3 vp, vn;
	void main(){ vec3 n = normalize(vn); float dist = length(vp-cameraPosition); float pres = exp(-dist*.004); vec3 a = vc.rgb; float ge = vg.x;
		float e = .22; vec3 q = vp*(ge>2.5&&ge<3.5 ? .85 : ge>.5&&ge<1.5 ? 1.5 : .42);
		float t = fb(q); vec3 grad = vec3(br(q+vec3(e,0,0))-br(q-vec3(e,0,0)), br(q+vec3(0,e,0))-br(q-vec3(0,e,0)), br(q+vec3(0,0,e))-br(q-vec3(0,0,e)));
		float gros = fb(vp*.035);
		float relief = ge<.5 ? .9 : ge<1.5 ? .55 : ge<2.5 ? .16 : ge<3.5 ? 1.5 : .6;
		n = normalize(n - grad*relief*(.25+.75*pres));
		a *= mix(1., .55+.9*t, (ge<.5?.8:ge<1.5?.6:ge<2.5?.18:.9)*(.35+.65*pres)) * (.78+.44*gros);
		if (ge<.5) { float str = br(vec3(vp.x*.012, vp.y*.16+br(vp*.02)*3., vp.z*.012)); a *= .8+.42*str; }
		float dif = max(dot(n,S),0.); if (ge>2.5&&ge<3.5) dif = dif*.75+.18; float o = vc.a;
		vec3 lum = teinteSoleil()*force*dif*o*2.6 + amb*vg.y*(.62+.38*n.y)*mix(1.,.35,nuit) + mix(vec3(.05,.045,.035),vec3(0.),nuit)*vg.y*(1.-n.y);
		vec3 c = a*lum;
		if (ge>3.5) c += vec3(2.6,.55,.08)*smoothstep(.5,.72,fb(vp*.13))*1.4;
		if (ge>1.5&&ge<2.5) c += teinteSoleil()*pow(max(dot(reflect(-S,n),normalize(cameraPosition-vp)),0.),18.)*.12*o;
		gl_FragColor = vec4(finir(voiler(c, vp, cameraPosition)), 1.); }\` });
const maille = new THREE.Mesh(g, terrain); maille.frustumCulled = false; scene.add(maille);
// eau
{ const n = eau.length/4, p = new Float32Array(n*12), pr = new Float32Array(n*4), ix = new Uint32Array(n*6);
	for (let k=0;k<n;k++){ const [x,y,z,d]=eau.subarray(k*4,k*4+4); p.set([x,y,z,x+4,y,z,x+4,y,z+4,x,y,z+4],k*12); pr.fill(d,k*4,k*4+4); const v=k*4; ix.set([v,v+2,v+1,v,v+3,v+2],k*6); }
	const ge = new THREE.BufferGeometry(); ge.setAttribute("position", new THREE.BufferAttribute(p,3)); ge.setAttribute("pr", new THREE.BufferAttribute(pr,1)); ge.setIndex(new THREE.BufferAttribute(ix,1));
	const loin = new THREE.PlaneGeometry(60000,60000); loin.rotateX(-Math.PI/2);
	const m = new THREE.ShaderMaterial({ transparent: true, side: THREE.DoubleSide, uniforms: { ...communs, cEau: { value: c3(I.eau?.couleur ?? [40,90,110]) }, reflet: { value: I.eau?.reflet ?? .5 }, transp: { value: I.eau?.transparence ?? .4 } },
		vertexShader: "attribute float pr; varying float vpr; varying vec3 vp; void main(){ vpr=pr; vp=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }",
		fragmentShader: OUTILS + \`uniform vec3 cEau; uniform float reflet, transp; varying float vpr; varying vec3 vp;
		void main(){ vec3 v = normalize(vp-cameraPosition); float d = length(vp-cameraPosition); float f1=exp(-d*.0022); vec2 q=vp.xz; vec3 n = normalize(vec3((br(vec3(q*.11,1.))-.5)*.16+(br(vec3(q*.5,2.))-.5)*.14*f1, 1., (br(vec3(q*.11,7.))-.5)*.16+(br(vec3(q*.5,9.))-.5)*.14*f1));
			float fr = .03+.97*pow(1.-max(dot(-v,n),0.),5.); vec3 rf = reflect(v,n); rf.y=abs(rf.y); vec3 c = cEau*(amb*.9+teinteSoleil()*force*.55)*mix(1.,.3,nuit);
			c = mix(c, ciel(rf), clamp(fr*(.55+reflet*.6),0.,1.)); c += teinteSoleil()*pow(max(dot(rf,S),0.),220.)*2.2;
			float ecume = smoothstep(3.2,.4,vpr)*smoothstep(.42,.62,fb(vec3(q*.22,4.))); c = mix(c, vec3(.85)*(amb+teinteSoleil()*force*.5), ecume*.55*(1.-nuit*.8));
			float al = clamp(1.-transp*exp(-vpr*.09)*1.3, .25, 1.); gl_FragColor = vec4(finir(voiler(c, vp, cameraPosition)), max(al, fr)); }\` });
	const me = new THREE.Mesh(ge, m); me.frustumCulled=false; scene.add(me);
	if (I.mer !== undefined && I.mer !== null) { const T=I.taille/2; for (const [x,z,w,h] of [[0,-T-10000,60000,20000],[0,T+10000,60000,20000],[-T-10000,0,20000,I.taille],[T+10000,0,20000,I.taille]]) { const pl=new THREE.PlaneGeometry(w,h); pl.rotateX(-Math.PI/2); pl.translate(x,I.mer,z); pl.setAttribute("pr", new THREE.BufferAttribute(new Float32Array(4).fill(60),1)); const mm=new THREE.Mesh(pl,m); mm.frustumCulled=false; scene.add(mm);} } }
// ciel
{ const m = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, uniforms: communs, vertexShader: "varying vec3 d; void main(){ d=position; vec4 p=projectionMatrix*mat4(mat3(modelViewMatrix))*vec4(position,1.); gl_Position=p.xyww; }", fragmentShader: OUTILS + "varying vec3 d; void main(){ gl_FragColor=vec4(finir(ciel(normalize(d))),1.); }" });
	const me = new THREE.Mesh(new THREE.SphereGeometry(10, 48, 32), m); me.frustumCulled=false; me.renderOrder=-1; scene.add(me); }
// constructions
{ const cles = new Map(); const P = [];
	const coins = (f, s) => { const [x,y,z]=s.map(v=>v/2); const F = f==="CornerWedge" ? (([A,B,C,D,S])=>[[A,B,C],[A,C,D],[S,A,B],[S,D,A],[S,B,C],[S,C,D]])([[x,-y,-z],[x,-y,z],[-x,-y,z],[-x,-y,-z],[x,y,-z]]) : (([A,B,C,D,H1,H2])=>[[A,B,C],[A,C,D],[B,H1,H2],[B,H2,C],[A,H1,B],[D,C,H2],[A,D,H2],[A,H2,H1]])([[x,-y,-z],[x,-y,z],[-x,-y,z],[-x,-y,-z],[x,y,z],[-x,y,z]]); const g=new THREE.BufferGeometry(); g.setAttribute("position", new THREE.Float32BufferAttribute(F.flat(2),3)); g.computeVertexNormals(); return g; };
	for (const p of pieces) { if (p.m === "Neon" && p.t > 0.8) continue; const k = p.f + (p.f==="Wedge"||p.f==="CornerWedge" ? "" : ""); if (!cles.has(k)) cles.set(k, []); cles.get(k).push(p); }
	const m = new THREE.ShaderMaterial({ uniforms: communs, side: THREE.DoubleSide, transparent: true,
		vertexShader: "attribute vec3 ic; attribute vec4 im; varying vec3 vc, vp, vn; varying vec4 vm; void main(){ vc=ic; vm=im; vec4 p=instanceMatrix*vec4(position,1.); vp=p.xyz; vn=normalize(transpose(inverse(mat3(instanceMatrix)))*normal); gl_Position=projectionMatrix*viewMatrix*p; }",
		fragmentShader: OUTILS + \`varying vec3 vc, vp, vn; varying vec4 vm; void main(){ vec3 n=normalize(vn); if (dot(n, cameraPosition-vp)<0.) n=-n; float t=fb(vp*vec3(1.1,vm.y>.5?.35:1.1,1.1)*vm.z); vec3 a=vc*mix(1.,.62+.76*t,vm.w); vec3 c=a*(teinteSoleil()*force*max(dot(n,S),0.)*2.6*.92+amb*(.62+.38*n.y)*mix(1.,.35,nuit)+vec3(.03)); if (vm.x>.5) c=vc*mix(1.6,2.6,nuit)+pow(vc,vec3(3.))*.6; gl_FragColor=vec4(finir(voiler(c,vp,cameraPosition)), vm.x<0.?-vm.x*.999:1.); }\` });
	const bois = /Wood|Planks/;
	for (const [f, l] of cles) { const g = f==="Ball" ? new THREE.SphereGeometry(.5,14,10) : f==="Cylinder" ? (()=>{const c=new THREE.CylinderGeometry(.5,.5,1,16); c.rotateZ(Math.PI/2); return c;})() : f==="Block" ? new THREE.BoxGeometry(1,1,1) : coins(f,[1,1,1]);
		const im = new THREE.InstancedMesh(g, m, l.length); const ic=new Float32Array(l.length*3), iq=new Float32Array(l.length*4); const M=new THREE.Matrix4(), e=new THREE.Matrix4();
		l.sort((a,b)=>(a.t??0)-(b.t??0)); l.forEach((p,i)=>{ const c=p.c; M.set(c[3],c[4],c[5],c[0],c[6],c[7],c[8],c[1],c[9],c[10],c[11],c[2],0,0,0,1); e.makeScale(...p.s); M.multiply(e); im.setMatrixAt(i,M); ic.set(p.k.map(v=>Math.pow(v/255,2.2)),i*3); const neon=p.m==="Neon"; iq.set([neon?1:p.t>0?-(1-p.t):0, bois.test(p.m)?1:0, 1, neon||p.m==="SmoothPlastic"||p.m==="Glass"||p.m==="Fabric"?.12:.75],i*4); });
		g.setAttribute("ic", new THREE.InstancedBufferAttribute(ic,3)); g.setAttribute("im", new THREE.InstancedBufferAttribute(iq,4)); im.frustumCulled=false; im.renderOrder=0; scene.add(im); } }
const W=innerWidth/2, Hh=innerHeight/2;
I.vues.slice(0,4).forEach((v,i)=>{ const cam=new THREE.PerspectiveCamera(v.champ, W/Hh, 1.5, 14000); cam.position.set(...v.de); cam.lookAt(...v.vers); const x=(i%2)*W, y=(i<2?1:0)*Hh; r.setViewport(x,y,W,Hh); r.setScissor(x,y,W,Hh); r.clear(); r.render(scene,cam); });
document.title="fini";
</script>`;

const serveur = createServer(async (q, s) => {
	if (q.url === "/") { s.setHeader("content-type", "text/html"); return s.end(PAGE); }
	if (q.url === "/pieces") return s.end(pieces);
	if (q.url.startsWith("/three")) { s.setHeader("content-type", "text/javascript"); return s.end(await readFile(join(ici, "../../fabrique/apercu/node_modules/three/build", q.url.slice(1)))); }
	const d = donnees[q.url];
	if (d) return s.end(Buffer.from(d.buffer, d.byteOffset, d.byteLength));
	s.statusCode = 404; s.end();
}).listen(0);
const nav = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"] });
const page = await nav.newPage({ viewport: { width: 1920, height: 1080 } });
page.on("console", (m) => { if (m.type() === "error" && !m.text().includes("404")) console.error(m.text().slice(0, 1500)); });
page.on("pageerror", (e) => console.error(e.message));
await page.goto(`http://127.0.0.1:${serveur.address().port}/`);
await page.waitForFunction(() => document.title === "fini", null, { timeout: 240000 });
await mkdir(dirname(sortie), { recursive: true });
await page.screenshot({ path: sortie, quality: 86, type: "jpeg", timeout: 120000 });
await nav.close(); serveur.close();
console.log(`✔ ${sortie}`);
