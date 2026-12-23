// Emballe un monde pour la visite sur téléphone : node mondes/visite/emballer.mjs <monde>
// Lit build/mondes/<monde>.bin/.json/-pieces.json (relief et constructions) et
// build/visite/<monde>-vie.json, -nature.bin/.json ; écrit build/visite/site/<monde>.bin.
//
// Format : longueur de l'en-tête (u32), en-tête JSON, puis des tampons compressés par
// meshoptimizer (v = sommets, i = triangles) ou bruts (b). Voir lireMonde dans donnees.js.
import { readFile, writeFile, mkdir } from "node:fs/promises";
import { execFileSync } from "node:child_process";
import { MeshoptEncoder as ME, MeshoptSimplifier as MS } from "../../fabrique/apercu/node_modules/meshoptimizer/index.js";
import { charger } from "../apercu/relief.mjs";

const nom = process.argv[2];
await Promise.all([ME.ready, MS.ready]);
const json = async (f) => JSON.parse(await readFile(f, "utf8"));
const [R, pieces, vie, NI, NB] = await Promise.all([charger(nom), json(`build/mondes/${nom}-pieces.json`), json(`build/visite/${nom}-vie.json`), json(`build/visite/${nom}-nature.json`), readFile(`build/visite/${nom}-nature.bin`)]);
const { infos, V, L, demi, sommet, blocs } = R;
const T = infos.taille;

const morceaux = [];
let position = 0;
function ranger(octets) {
	const o = position;
	morceaux.push(octets);
	position += octets.length;
	const reste = (4 - (position % 4)) % 4;
	if (reste) { morceaux.push(new Uint8Array(reste)); position += reste; }
	return o;
}
const octets = (t) => new Uint8Array(t.buffer, t.byteOffset, t.byteLength);
const sommets = (vue, n, pas) => { const e = ME.encodeVertexBuffer(octets(vue), n, pas); return { o: ranger(e), l: e.length, n, p: pas }; };
const faces = (t) => { const e = ME.encodeIndexBuffer(octets(t), t.length, t.BYTES_PER_ELEMENT); return { o: ranger(e), l: e.length, n: t.length, p: t.BYTES_PER_ELEMENT }; };

// normale sur deux octets (projection octaédrique)
function normale(d, q, x, y, z) {
	const s = Math.abs(x) + Math.abs(y) + Math.abs(z) || 1;
	let u = x / s, v = z / s;
	if (y < 0) [u, v] = [(1 - Math.abs(v)) * (u >= 0 ? 1 : -1), (1 - Math.abs(u)) * (v >= 0 ? 1 : -1)];
	d.setInt8(q, Math.round(u * 127)); d.setInt8(q + 1, Math.round(v * 127));
}
const octet = (v) => Math.max(0, Math.min(255, Math.round(v * 255)));
// Range triangles et sommets dans l'ordre que la carte graphique préfère, puis les écrit.
function ecrire(tri, n, pas, remplir) {
	const idx = Uint32Array.from(tri);
	const [ordre, unique] = ME.reorderMesh(idx, true, true); // idx est renuméroté sur place
	const t = new ArrayBuffer(unique * pas), d = new DataView(t);
	for (let v = 0; v < n; v++) if (ordre[v] !== 0xffffffff) remplir(d, ordre[v] * pas, v);
	return { v: sommets(new Uint8Array(t), unique, pas), i: faces(unique < 65536 ? Uint16Array.from(idx) : idx) };
}

// ---------------------------------------------------------------- 1. relief
const FIN = 16, Y0 = -400; // positions au seizième de stud
const cle = new Map(), P = [], N = [], C = [], G = [], F = [];
const eaux = [];
for (const b of blocs.values()) {
	const m = R.mailler(b), local = new Int32Array(m.pos.length / 3);
	for (let v = 0; v < local.length; v++) {
		const x = m.pos[v * 3], y = m.pos[v * 3 + 1], z = m.pos[v * 3 + 2];
		const k = `${Math.round(x * 8)},${Math.round(y * 8)},${Math.round(z * 8)}`;
		let i = cle.get(k);
		if (i === undefined) {
			cle.set(k, (i = P.length / 3));
			P.push(x, y, z); N.push(m.nor[v * 3], m.nor[v * 3 + 1], m.nor[v * 3 + 2]);
			C.push(m.col[v * 4], m.col[v * 4 + 1], m.col[v * 4 + 2]); G.push(m.fin[v]);
		}
		local[v] = i;
	}
	for (let q = 0; q < m.tri.length; q += 3) {
		const A = local[m.tri[q]], B = local[m.tri[q + 1]], D = local[m.tri[q + 2]];
		if (A !== B && B !== D && A !== D) F.push(A, B, D);
	}
	for (let q = 0; q < m.eau.length; q += 4) eaux.push(m.eau.subarray(q, q + 4));
}
const nb = P.length / 3, pos = new Float32Array(P), nor = new Float32Array(N);
// Le dessous du terrain et le bord du monde ne se voient jamais : retirés.
const bas = new Float32Array(L * L).fill(1e9);
for (let v = 0; v < nb; v++) {
	const a = Math.min(L - 1, Math.max(0, Math.floor(pos[v * 3] / V) + demi)), c = Math.min(L - 1, Math.max(0, Math.floor(pos[v * 3 + 2] / V) + demi));
	if (pos[v * 3 + 1] < bas[a * L + c]) bas[a * L + c] = pos[v * 3 + 1];
}
const utile = [];
let dessous = 0;
for (let q = 0; q < F.length; q += 3) {
	let cache = true;
	for (let e = 0; e < 3; e++) {
		const v = F[q + e], a = Math.min(L - 1, Math.max(0, Math.floor(pos[v * 3] / V) + demi)), c = Math.min(L - 1, Math.max(0, Math.floor(pos[v * 3 + 2] / V) + demi));
		if (nor[v * 3 + 1] > -0.25 || pos[v * 3 + 1] > bas[a * L + c] + 3 || pos[v * 3 + 1] > sommet[a * L + c] - 6) { cache = false; break; }
	}
	if (cache) dessous++; else utile.push(F[q], F[q + 1], F[q + 2]);
}
// Autour des lieux : relief entier. Ailleurs : simplifié, l'écart reste sous ECART studs.
const ECART = T > 3000 ? 2.4 : 1.3;
const garde = new Uint8Array(nb);
for (let v = 0; v < nb; v++) for (const l of vie.lieux) {
	const r = Math.min(l.r, 150) + 16;
	if ((pos[v * 3] - l.x) ** 2 + (pos[v * 3 + 2] - l.z) ** 2 < r * r && Math.abs(pos[v * 3 + 1] - l.y) < 60) { garde[v] = 1; break; }
}
const [simple] = MS.simplifyWithAttributes(new Uint32Array(utile), pos, 3, nor, 3, [0.4, 0.4, 0.4], garde, 3000, ECART / MS.getScale(pos, 3), []);
const CARRE = 256, cases = new Map();
for (let q = 0; q < simple.length; q += 3) {
	const x = (pos[simple[q] * 3] + pos[simple[q + 1] * 3] + pos[simple[q + 2] * 3]) / 3, z = (pos[simple[q] * 3 + 2] + pos[simple[q + 1] * 3 + 2] + pos[simple[q + 2] * 3 + 2]) / 3;
	const k = `${Math.floor(x / CARRE)},${Math.floor(z / CARRE)}`;
	if (!cases.has(k)) cases.set(k, []);
	cases.get(k).push(simple[q], simple[q + 1], simple[q + 2]);
}
const sol = [];
for (const liste of cases.values()) {
	const num = new Map(), vus = [];
	const tri = liste.map((v) => { let i = num.get(v); if (i === undefined) { num.set(v, (i = vus.length)); vus.push(v); } return i; });
	sol.push(ecrire(tri, vus.length, 12, (d, q, i) => {
		const v = vus[i];
		for (let e = 0; e < 3; e++) d.setUint16(q + e * 2, Math.max(0, Math.min(65535, Math.round((pos[v * 3 + e] - (e === 1 ? Y0 : -T / 2)) * FIN))), true);
		normale(d, q + 6, nor[v * 3], nor[v * 3 + 1], nor[v * 3 + 2]);
		for (let e = 0; e < 3; e++) d.setUint8(q + 8 + e, octet(Math.pow(C[v * 3 + e], 1 / 2.2)));
		d.setUint8(q + 11, G[v] < 0 ? 5 : G[v]);
	}));
}

// Carte vue du ciel, un point par case de 4 studs : couleur ; ombre, creux et profondeur d'eau.
const haut = new Int32Array(L * L).fill(-1), hautY = new Float32Array(L * L).fill(-1e9);
for (let v = 0; v < nb; v++) {
	if (nor[v * 3 + 1] < 0.15) continue;
	const a = Math.floor(pos[v * 3] / V) + demi, c = Math.floor(pos[v * 3 + 2] / V) + demi;
	if (a >= 0 && c >= 0 && a < L && c < L && pos[v * 3 + 1] > hautY[a * L + c]) { hautY[a * L + c] = pos[v * 3 + 1]; haut[a * L + c] = v; }
}
const carte1 = new Uint8Array(L * L * 3), carte2 = new Uint8Array(L * L * 3);
const fond = new Float32Array(L * L);
for (const [x, , z, p] of eaux) fond[(Math.round(x / V) + demi) * L + Math.round(z / V) + demi] = p;
for (let a = 0; a < L; a++) for (let c = 0; c < L; c++) {
	let v = haut[a * L + c];
	for (let r = 1; v < 0 && r < 4; r++) for (let e = -r; e <= r && v < 0; e++) for (const f of [-r, r]) {
		for (const [i, j] of [[a + e, c + f], [a + f, c + e]]) if (i >= 0 && j >= 0 && i < L && j < L && haut[i * L + j] >= 0) { v = haut[i * L + j]; break; }
	}
	const q = (c * L + a) * 3; // ligne = z, colonne = x
	if (v >= 0) {
		for (let e = 0; e < 3; e++) carte1[q + e] = octet(Math.pow(C[v * 3 + e], 1 / 2.2));
		const x = pos[v * 3] / V - 0.5, y = pos[v * 3 + 1], z = pos[v * 3 + 2] / V - 0.5;
		carte2[q] = octet(R.ombre(x + nor[v * 3], y + nor[v * 3 + 1] * V + 1, z + nor[v * 3 + 2]));
		carte2[q + 1] = octet(R.occlusion(x, y, z));
	} else { carte2[q] = carte2[q + 1] = 255; }
	carte2[q + 2] = Math.min(255, Math.round(fond[a * L + c] * 6));
}

// Eau : grands rectangles de même niveau (la profondeur est dans la carte).
const niveau = new Float32Array(L * L).fill(-1e9);
for (const [x, y, z] of eaux) niveau[(Math.round(x / V) + demi) * L + Math.round(z / V) + demi] = Math.round(y * 8) / 8;
const eau = [];
for (let a = 0; a < L; a++) for (let c = 0; c < L; c++) {
	const y = niveau[a * L + c];
	if (y < -1e8) continue;
	let w = 1, h = 1;
	while (c + w < L && w < 64 && niveau[a * L + c + w] === y) w++;
	pousser: while (a + h < L && h < 64) { for (let e = 0; e < w; e++) if (niveau[(a + h) * L + c + e] !== y) break pousser; h++; }
	for (let i = 0; i < h; i++) for (let e = 0; e < w; e++) niveau[(a + i) * L + c + e] = -1e9;
	eau.push((a - demi) * V, y, (c - demi) * V, h * V, w * V);
}

// ---------------------------------------------------------------- 2. constructions
const FORMES = ["Block", "Cylinder", "Ball", "Wedge", "CornerWedge"];
for (const m of vie.murs) pieces.push({ f: "Block", s: m.s, c: m.c, k: [0, 0, 0], m: "Mur", t: 1 }); // touché, jamais dessiné
const MATIERES = [...new Set(pieces.map((p) => p.m))];
function quaternion(c) {
	const [, , , a, b, d, e, f, g, h, i, j] = c, t = a + f + j;
	let x, y, z, w;
	if (t > 0) { const s = Math.sqrt(t + 1) * 2; w = s / 4; x = (i - g) / s; y = (d - h) / s; z = (e - b) / s; }
	else if (a > f && a > j) { const s = Math.sqrt(1 + a - f - j) * 2; w = (i - g) / s; x = s / 4; y = (b + e) / s; z = (d + h) / s; }
	else if (f > j) { const s = Math.sqrt(1 + f - a - j) * 2; w = (d - h) / s; x = (b + e) / s; y = s / 4; z = (g + i) / s; }
	else { const s = Math.sqrt(1 + j - a - f) * 2; w = (e - b) / s; x = (d + h) / s; y = (g + i) / s; z = s / 4; }
	return [x, y, z, w];
}
const utiles = pieces.filter((p) => !(p.m === "Neon" && p.t > 0.8));
utiles.sort((a, b) => FORMES.indexOf(a.f) - FORMES.indexOf(b.f) || Math.floor(a.c[0] / 128) - Math.floor(b.c[0] / 128) || a.c[2] - b.c[2]);
const TP = new DataView(new ArrayBuffer(utiles.length * 40));
utiles.forEach((p, i) => {
	const q = i * 40;
	for (let e = 0; e < 3; e++) { TP.setFloat32(q + e * 4, p.c[e], true); TP.setFloat32(q + 20 + e * 4, p.s[e], true); TP.setUint8(q + 32 + e, p.k[e]); }
	quaternion(p.c).forEach((v, e) => TP.setInt16(q + 12 + e * 2, Math.round(Math.max(-1, Math.min(1, v)) * 32767), true));
	TP.setUint8(q + 35, MATIERES.indexOf(p.m)); TP.setUint8(q + 36, octet(p.t)); TP.setUint8(q + 37, FORMES.indexOf(p.f)); TP.setUint8(q + 38, p.x ? 1 : 0);
});

// ---------------------------------------------------------------- 3. habitants, animaux, objets
const ECLATS = ["", "Metal", "Glass", "Neon", "Wood", "Slate", "Carpet", "Grass", "Leather", "lisse"];
const sortes = vie.sortes.map((s) => {
	const mailles = [];
	for (const verre of [false, true]) {
		const parties = s.parties.map((q, k) => ({ ...q, k })).filter((q) => !!q.transparence === verre);
		if (!parties.length) continue;
		let max = 0;
		for (const q of parties) for (const v of q.p) max = Math.max(max, Math.abs(v));
		const e = 32767 / max, liste = [], tri = [];
		for (const q of parties) {
			const base = liste.length;
			const eclat = Math.max(0, ECLATS.indexOf(q.lueur ? "Neon" : (q.matiere === "LeafyGrass" ? "Grass" : q.matiere) ?? (s.plan.chose ? "lisse" : "")));
			for (let v = 0; v < q.p.length / 3; v++) liste.push([q, v, eclat]);
			for (const t of q.t) tri.push(base + t - 1);
		}
		mailles.push({ verre, e: 1 / e, opaque: verre ? 1 - parties[0].transparence : 1, ...ecrire(tri, liste.length, 16, (d, o, i) => {
			const [q, v, eclat] = liste[i];
			for (let a = 0; a < 3; a++) { d.setInt16(o + a * 2, Math.round(q.p[v * 3 + a] * e), true); d.setUint8(o + 8 + a, octet(q.c[v * 3 + a] * (q.lueur?.[a] ?? 255) / 255)); }
			normale(d, o + 6, q.n[v * 3], q.n[v * 3 + 1], q.n[v * 3 + 2]);
			d.setUint8(o + 11, eclat); d.setUint8(o + 12, s.plan.chose ? 0 : q.k);
		}) });
	}
	let rayon = 0;
	for (const q of s.parties) for (let v = 0; v < q.p.length; v += 3) rayon = Math.max(rayon, Math.hypot(q.p[v], q.p[v + 1], q.p[v + 2]));
	return { plan: s.plan, rayon, mailles, os: s.plan.chose ? undefined : s.parties.map((q) => ({ nom: q.nom, parent: q.parent, phase: q.phase, pivot: q.pivot })) };
});

// ---------------------------------------------------------------- 4. nature
const noms = Object.keys(NI.modeles).sort();
const f32 = (q) => new Float32Array(NB.buffer.slice(NB.byteOffset + q.debut, NB.byteOffset + q.debut + q.nb * 4));
const u32 = (q) => new Uint32Array(NB.buffer.slice(NB.byteOffset + q.debut, NB.byteOffset + q.debut + q.nb * 4));
const modeles = noms.map((n) => NI.modeles[n].map((parties) => parties.map((p) => {
	const x = f32(p.p), y = f32(p.n), u = f32(p.u), c = f32(p.c);
	let max = 0, uv = 0;
	for (const v of x) max = Math.max(max, Math.abs(v));
	for (const v of u) uv = Math.max(uv, Math.abs(v));
	return { t: p.texture, e: max / 32767, uv: uv / 32767, ...ecrire(u32(p.t), x.length / 3, 16, (d, o, v) => {
		for (let a = 0; a < 3; a++) d.setInt16(o + a * 2, Math.round((x[v * 3 + a] / max) * 32767), true);
		normale(d, o + 6, y[v * 3], y[v * 3 + 1], y[v * 3 + 2]);
		d.setInt16(o + 8, Math.round((u[v * 2] / uv) * 32767), true); d.setInt16(o + 10, Math.round((u[v * 2 + 1] / uv) * 32767), true);
		d.setUint8(o + 12, octet(c[v]));
	}) };
})));
const plantes = NI.instances.map((q) => [noms.indexOf(q[0]), ...q.slice(1)]).sort((a, b) => a[0] - b[0] || Math.floor(a[1] / 96) - Math.floor(b[1] / 96) || a[3] - b[3]);
const TN = new DataView(new ArrayBuffer(plantes.length * 16));
plantes.forEach(([m, x, y, z, tour, ex, ey, nx, ny, nz], i) => {
	const q = i * 16;
	[x + T / 2, y - Y0, z + T / 2].forEach((v, e) => TN.setUint16(q + e * 2, Math.max(0, Math.min(65535, Math.round(v * FIN))), true));
	TN.setUint8(q + 6, m); TN.setUint8(q + 7, Math.round((((tour / 6.2832) % 1) + 1) * 256) & 255);
	TN.setUint16(q + 8, Math.min(65535, Math.round(ex * 1024)), true); TN.setUint16(q + 10, Math.min(65535, Math.round(ey * 1024)), true);
	normale(TN, q + 12, nx, ny, nz);
});

// ---------------------------------------------------------------- 5. images
const dossier = `build/visite/${nom}`;
await mkdir(dossier, { recursive: true });
await mkdir("build/visite/site", { recursive: true });
await writeFile(`${dossier}/c1`, carte1); await writeFile(`${dossier}/c2`, carte2);
const demandes = [{ brut: `${dossier}/c1`, l: L, h: L, mode: "RGB", q: 82, sortie: `${dossier}/c1.webp` }, { brut: `${dossier}/c2`, l: L, h: L, mode: "RGB", q: 88, sortie: `${dossier}/c2.webp` }];
for (const [k, t] of Object.entries(NI.textures)) demandes.push({ brut: `build/visite/${nom}-nature.bin`, debut: t.couleur, l: t.cote, h: t.cote, mode: "RGBA", cote: Math.min(t.cote, t.decoupe ? 512 : 256), q: t.decoupe ? 80 : 76, sortie: `${dossier}/${k}.webp` });
execFileSync("python3", ["-I", "mondes/visite/images.py"], { input: JSON.stringify(demandes) });
const image = async (n) => { const b = await readFile(`${dossier}/${n}.webp`); return { o: ranger(b), l: b.length }; };
const cartes = [await image("c1"), await image("c2")], textures = {};
for (const [k, t] of Object.entries(NI.textures)) textures[k] = { ...(await image(k)), decoupe: t.decoupe };

const fiche = await readFile(`mondes/lancement/${nom}.md`, "utf8");
const phrase = fiche.split("**Description en français**")[1].split("```text\n")[1].split("\n")[0];
const entete = {
	version: 1, nom, titre: vie.titre, emoji: vie.emoji, mode: vie.mode, numero: vie.numero, taille: T, mer: infos.mer, y0: Y0, fin: FIN, lumiere: infos.lumiere, eauCouleur: infos.eau, S: R.S, nuit: R.nuit,
	phrase, lieux: vie.lieux, depart: vie.depart, sol, cartes, eau: { ...sommets(octets(new Float32Array(eau)), eau.length / 5, 20) },
	formes: FORMES, matieres: MATIERES, pieces: sommets(octets(TP), utiles.length, 40), eclats: ECLATS, sortes, poses: vie.poses, reserve: vie.reserve, ecrits: vie.ecrits, jeu: vie.jeu,
	noms, modeles, textures, plantes: sommets(octets(TN), plantes.length, 16),
};
let t = Buffer.from(JSON.stringify(entete));
t = Buffer.concat([t, Buffer.alloc((4 - (t.length % 4)) % 4, 32)]);
const tete = Buffer.alloc(4); tete.writeUInt32LE(t.length);
const tout = Buffer.concat([tete, t, ...morceaux]);
await writeFile(`build/visite/site/${nom}.bin`, tout);
const Mo = (n) => (n / 1e6).toFixed(2);
const poids = (l) => l.reduce((s, m) => s + m.v.l + m.i.l, 0);
console.log(`✔ ${nom} : ${Mo(tout.length)} Mo — sol ${simple.length / 3 | 0} triangles (${dessous} cachés) ${Mo(poids(sol))}, cartes ${Mo(cartes[0].l + cartes[1].l)}, eau ${eau.length / 5}, pièces ${utiles.length} ${Mo(entete.pieces.l)}, sortes ${Mo(poids(sortes.flatMap((s) => s.mailles)))}, nature ${Mo(poids(modeles.flat(2)))} + ${plantes.length} plantes ${Mo(entete.plantes.l)}, textures ${Mo(Object.values(textures).reduce((s, x) => s + x.l, 0))}, en-tête ${Mo(t.length)}`);
