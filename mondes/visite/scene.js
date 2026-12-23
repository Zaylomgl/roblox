// Assemble un monde pour le navigateur : sol, eau, maisons, nature, habitants.
import * as THREE from "three";
import * as M from "./rendu.js";
import { Terrain } from "./terrain.js";

const souffle = () => new Promise((r) => setTimeout(r));
// Ce que l'on traverse sans buter ; tout le reste reçoit un tronc solide.
const GENRE_PETIT = /^(touffe|massif|nenuphar|fleurs|fougere|rocher|buisson|souche|champignons|chicot|roseau)/;
// Roblox : quel motif pour quelle matière (voir le dessin des pièces dans rendu.js)
const MOTIF = { Pavement: 14, Asphalt: 15, Pebble: 15, Ground: 16, Mud: 16, Grass: 17, LeafyGrass: 18, DiamondPlate: 9, Wood: 1, WoodPlanks: 2, ClayRoofTiles: 3, RoofShingles: 4, Brick: 5, Cobblestone: 6, Plaster: 7, Carpet: 13, SmoothPlastic: 8, Metal: 9, CorrodedMetal: 9, Glass: 10, Neon: 12 };

function formes() {
	const lire = (F) => { const g = new THREE.BufferGeometry(); g.setAttribute("position", new THREE.Float32BufferAttribute(F.flat(2), 3)); g.computeVertexNormals(); return g; };
	const h = 0.5, A = [h, -h, -h], B = [h, -h, h], C = [-h, -h, h], D = [-h, -h, -h], H1 = [h, h, h], H2 = [-h, h, h], S = [h, h, -h];
	const cylindre = new THREE.CylinderGeometry(h, h, 1, 14); cylindre.rotateZ(Math.PI / 2);
	return [new THREE.BoxGeometry(1, 1, 1), cylindre, new THREE.SphereGeometry(h, 12, 8), lire([[A, B, C], [A, C, D], [B, H1, H2], [B, H2, C], [A, H1, B], [D, C, H2], [A, D, H2], [A, H2, H1]]), lire([[A, B, C], [A, C, D], [S, A, B], [S, D, A], [S, B, C], [S, C, D]])];
}
// Géométrie répétée : même forme, un paquet de réglages par exemplaire.
function repeter(base, attributs, nombre) {
	const g = new THREE.InstancedBufferGeometry();
	g.index = base.index;
	for (const [k, a] of Object.entries(base.attributes)) g.setAttribute(k, a);
	for (const [k, [t, n, normalise]] of Object.entries(attributs)) g.setAttribute(k, new THREE.InstancedBufferAttribute(t, n, normalise ?? false));
	g.instanceCount = nombre;
	return g;
}
const poser = (scene, g, m, visible) => { const o = new THREE.Mesh(g, m); if (visible) g.boundingSphere = visible; else o.frustumCulled = false; scene.add(o); return o; };

export async function construire(paquet, avance) {
	const { E } = paquet, T = E.taille, U = M.uniformes();
	const scene = new THREE.Scene(), ombres = new THREE.Scene();
	scene.matrixWorldAutoUpdate = ombres.matrixWorldAutoUpdate = true;
	U.grain.value = M.grain(); U.taille.value = T;
	const texture = async (ref, repete) => {
		const t = new THREE.Texture(await paquet.image(ref));
		t.flipY = false; t.premultiplyAlpha = false; t.anisotropy = 4; t.generateMipmaps = repete; t.minFilter = repete ? THREE.LinearMipmapLinearFilter : THREE.LinearFilter;
		if (repete) t.wrapS = t.wrapT = THREE.RepeatWrapping;
		t.needsUpdate = true;
		return t;
	};
	[U.carte1.value, U.carte2.value] = await Promise.all(E.cartes.map((c) => texture(c, false)));

	// ---------------------------------------------------------------- pied des murs et des objets
	{ const F = 2048, t = document.createElement("canvas"); t.width = t.height = F; const c = t.getContext("2d"), k = F / T;
		c.fillStyle = "#000"; c.fillRect(0, 0, F, F); c.fillStyle = "#fff";
		U.contact.value = new THREE.CanvasTexture(t); U.contact.value.flipY = false; U.contact.value.generateMipmaps = true; U.contact.value.minFilter = THREE.LinearMipmapLinearFilter;
		U.contact.value.emprise = (x, z, l, p, cap) => { c.save(); c.translate((x + T / 2) * k, (z + T / 2) * k); c.rotate(-cap); c.fillRect((-l / 2) * k, (-p / 2) * k, l * k, p * k); c.restore(); };
	}

	// ---------------------------------------------------------------- sol
	const terrain = new Terrain(T), lots = [], matSol = M.sol(U, E);
	for (const [k, r] of E.sol.entries()) {
		const b = paquet.sommets(r.v), tri = paquet.faces(r.i), n = r.v.n, dv = new DataView(b.buffer);
		const p = new Uint16Array(n * 4), oct = new Int8Array(n * 4), coul = new Uint8Array(n * 4), pos = new Float32Array(n * 3), genre = new Uint8Array(n), boite = new THREE.Box3();
		for (let v = 0; v < n; v++) {
			for (let e = 0; e < 3; e++) { const x = dv.getUint16(v * 12 + e * 2, true); p[v * 4 + e] = x; pos[v * 3 + e] = x / E.fin + (e === 1 ? E.y0 : -T / 2); }
			oct[v * 4] = dv.getInt8(v * 12 + 6); oct[v * 4 + 1] = dv.getInt8(v * 12 + 7);
			coul.set(b.subarray(v * 12 + 8, v * 12 + 12), v * 4); genre[v] = b[v * 12 + 11];
			boite.expandByPoint(new THREE.Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]));
		}
		const g = new THREE.BufferGeometry();
		g.setAttribute("position", new THREE.BufferAttribute(p, 4)); g.setAttribute("oct", new THREE.BufferAttribute(oct, 4)); g.setAttribute("couleur", new THREE.BufferAttribute(coul, 4));
		g.setIndex(new THREE.BufferAttribute(tri, 1));
		poser(scene, g, matSol, boite.getBoundingSphere(new THREE.Sphere()));
		lots.push({ pos, tri, genre });
		if (k % 24 === 0) { avance(0.05 + 0.3 * (k / E.sol.length)); await souffle(); }
	}
	terrain.relief(lots);
	avance(0.4); await souffle();

	// ---------------------------------------------------------------- eau
	{ const b = new Float32Array(paquet.sommets(E.eau).buffer), n = E.eau.n, p = [], t = [];
		const carre = (x, y, z, l, f) => { const v = p.length / 3; p.push(x, y, z, x + l, y, z, x + l, y, z + f, x, y, z + f); t.push(v, v + 2, v + 1, v, v + 3, v + 2); };
		for (let k = 0; k < n; k++) carre(...b.subarray(k * 5, k * 5 + 5));
		if (E.mer != null) { const h = T / 2, L = 9000; carre(-h - L, E.mer, -h - L, 2 * h + 2 * L, L); carre(-h - L, E.mer, h, 2 * h + 2 * L, L); carre(-h - L, E.mer, -h, L, T); carre(h, E.mer, -h, L, T); }
		if (p.length) { const g = new THREE.BufferGeometry(); g.setAttribute("position", new THREE.Float32BufferAttribute(p, 3)); g.setIndex(t); poser(scene, g, M.eau(U, E)).renderOrder = 2; }
	}
	const niveauEau = (() => { const b = new Float32Array(paquet.sommets(E.eau).buffer); return (x, z) => { for (let k = 0; k < b.length; k += 5) if (x >= b[k] && z >= b[k + 2] && x < b[k] + b[k + 3] && z < b[k + 2] + b[k + 4]) return b[k + 1]; return E.mer != null && (Math.abs(x) > T / 2 || Math.abs(z) > T / 2) ? E.mer : -Infinity; }; })();

	// ---------------------------------------------------------------- ciel
	const sphere = new THREE.SphereGeometry(10, 32, 20), cube = new THREE.WebGLCubeRenderTarget(512), sceneCiel = new THREE.Scene();
	poser(sceneCiel, sphere, M.cielSource(U));
	const oeilCiel = new THREE.CubeCamera(0.1, 100, cube);
	poser(scene, sphere, M.ciel(U)).renderOrder = 1; // après le sol : seulement là où rien ne cache le ciel

	// ---------------------------------------------------------------- constructions
	{ const b = paquet.sommets(E.pieces), dv = new DataView(b.buffer), n = E.pieces.n, geos = formes(), cases = new Map(), dures = [];
		const opaque = M.piece(U, false), verre = M.piece(U, true), noire = M.ombrePiece();
		for (let k = 0; k < n; k++) {
			const q = k * 40, f32 = (o) => dv.getFloat32(q + o, true), p = [f32(0), f32(4), f32(8)], s = [f32(20), f32(24), f32(28)], quat = [0, 1, 2, 3].map((e) => dv.getInt16(q + 12 + e * 2, true) / 32767);
			const forme = b[q + 37], t = b[q + 36] / 255, m = E.matieres[b[q + 35]];
			if (!b[q + 38] && Math.max(...s) > 0.9 && m !== "Neon") dures.push({ x: p[0], y: p[1], z: p[2], q: quat, s, coin: forme === 3 });
			if (t > 0.98) continue;
			const cle = `${forme}|${t > 0.02 ? 1 : 0}|${Math.floor(p[0] / 192)}|${Math.floor(p[2] / 192)}`;
			if (!cases.has(cle)) cases.set(cle, []);
			cases.get(cle).push({ p, s, quat, c: b.subarray(q + 32, q + 35), m: MOTIF[m] ?? 0, t });
		}
		for (const [cle, l] of cases) {
			const [forme, v] = cle.split("|"), N = l.length, P = new Float32Array(N * 3), S = new Float32Array(N * 3), Q = new Float32Array(N * 4), C = new Uint8Array(N * 4), D = new Float32Array(N * 2), boite = new THREE.Box3();
			l.forEach((x, k) => { P.set(x.p, k * 3); S.set(x.s, k * 3); Q.set(x.quat, k * 4); C.set(x.c, k * 4); D.set([x.m, x.t], k * 2); const r = Math.hypot(...x.s) / 2; boite.expandByPoint(new THREE.Vector3(x.p[0] - r, x.p[1] - r, x.p[2] - r)); boite.expandByPoint(new THREE.Vector3(x.p[0] + r, x.p[1] + r, x.p[2] + r)); });
			const g = repeter(geos[forme], { iP: [P, 3], iT: [S, 3], iQ: [Q, 4], iC: [C, 4, true], iM: [D, 2] }, N), boule = boite.getBoundingSphere(new THREE.Sphere());
			const o = poser(scene, g, v === "1" ? verre : opaque, boule);
			if (v === "1") o.renderOrder = 4; else poser(ombres, g, noire, boule);
		}
		terrain.constructions(dures);
		const r = {};
		for (const d of dures) { // ce qui touche le sol
			if (d.s[0] < 1 || d.s[2] < 1) continue;
			const [a, , c, w] = d.q, b2 = d.q[1]; if (1 - 2 * (a * a + c * c) < 0.97) continue;
			terrain.sol(d.x, d.z, d.y + d.s[1], r); if (Math.abs(d.y - d.s[1] / 2 - r.y) < 2.5 || (d.y - d.s[1] / 2 < r.y && d.y + d.s[1] / 2 > r.y)) U.contact.value.emprise(d.x, d.z, d.s[0], d.s[2], Math.atan2(2 * (w * b2 + a * c), 1 - 2 * (a * a + b2 * b2)));
		}
	}
	avance(0.55); await souffle();

	// ---------------------------------------------------------------- ce qui est écrit sur les panneaux
	if (E.ecrits?.length) {
		await Promise.race([document.fonts?.load('40px "Lilita One"'), new Promise((r) => setTimeout(r, 1500))]).catch(() => {});
		const L = 2048, t = document.createElement("canvas"), rang = []; t.width = t.height = L; const c = t.getContext("2d");
		let x = 0, y = 0, haut = 0;
		for (const e of E.ecrits) {
			const l = Math.min(500, Math.max(200, Math.round(e.s[0] * 36))), h = Math.min(500, Math.round((l * e.s[1]) / e.s[0])); // un pixel de marge entre deux panneaux
			if (x + l + 2 > L) { x = 0; y += haut + 2; haut = 0; }
			if (y + h + 2 > L) break;
			c.save(); c.beginPath(); c.rect(x, y, l, h); c.clip(); c.textBaseline = "middle";
			for (const m of e.lignes) {
				const police = /Fredoka/.test(m.f) ? '"Lilita One", sans-serif' : /Garamond/.test(m.f) ? "Georgia, serif" : "Nunito, sans-serif";
				let taille = m.h * h * 0.84; c.font = `800 ${taille}px ${police}`;
				const large = c.measureText(m.t).width; if (large > m.l * l * 0.94) { taille *= (m.l * l * 0.94) / large; c.font = `800 ${taille}px ${police}`; }
				c.fillStyle = `rgb(${m.c.map((v) => Math.round(v * 255))})`; c.textAlign = m.g ? "left" : "center";
				c.fillText(m.t, x + (m.x + (m.g ? 0 : m.l / 2)) * l, y + (m.y + m.h / 2) * h);
			}
			c.restore(); rang.push([e, x / L, y / L, l / L, h / L]); x += l + 2; haut = Math.max(haut, h);
		}
		const p = [], uv = [], n = [], tri = [];
		for (const [{ c: m, s, dos }, u, v, l, h] of rang) {
			const k = p.length / 3, z = dos ? 1 : -1; // Roblox : la face avant regarde vers -Z
			for (const [a, b] of [[0, 0], [1, 0], [1, 1], [0, 1]]) {
				const q = [(a - 0.5) * s[0] * z, (0.5 - b) * s[1], (s[2] / 2 + 0.03) * z];
				for (let e = 0; e < 3; e++) p.push(m[e] + m[3 + e * 3] * q[0] + m[4 + e * 3] * q[1] + m[5 + e * 3] * q[2]);
				n.push(m[5] * z, m[8] * z, m[11] * z); uv.push(u + a * l, v + b * h);
			}
			tri.push(k, k + 1, k + 2, k, k + 2, k + 3);
		}
		const g = new THREE.BufferGeometry(), image = new THREE.CanvasTexture(t);
		for (const [nom, d, taille] of [["position", p, 3], ["normal", n, 3], ["uv", uv, 2]]) g.setAttribute(nom, new THREE.Float32BufferAttribute(d, taille));
		g.setIndex(tri); image.flipY = false; image.anisotropy = 8; image.minFilter = THREE.LinearMipmapLinearFilter;
		poser(scene, g, M.ecrit(U, image)).renderOrder = 3;
	}

	// ---------------------------------------------------------------- habitants, animaux, objets
	const peaux = E.sortes.map((s) => s.mailles.map((m) => {
		const b = paquet.sommets(m.v), n = m.v.n, dv = new DataView(b.buffer), p = new Int16Array(n * 4), oct = new Int8Array(n * 4), coul = new Uint8Array(n * 4), div = new Uint8Array(n * 4);
		for (let v = 0; v < n; v++) { for (let e = 0; e < 3; e++) p[v * 4 + e] = dv.getInt16(v * 16 + e * 2, true); oct[v * 4] = dv.getInt8(v * 16 + 6); oct[v * 4 + 1] = dv.getInt8(v * 16 + 7); coul.set(b.subarray(v * 16 + 8, v * 16 + 12), v * 4); div[v * 4] = b[v * 16 + 12]; }
		const g = new THREE.BufferGeometry();
		g.setAttribute("position", new THREE.BufferAttribute(p, 4)); g.setAttribute("oct", new THREE.BufferAttribute(oct, 4)); g.setAttribute("couleur", new THREE.BufferAttribute(coul, 4)); g.setAttribute("divers", new THREE.BufferAttribute(div, 4));
		g.setIndex(new THREE.BufferAttribute(paquet.faces(m.i), 1));
		return { g, verre: m.verre, e: m.e, opaque: m.opaque };
	}));
	const objets = []; // par sorte : exemplaires et maillages répétés
	const vivants = []; // posés dans le monde et animés
	{ const par = new Map();
		for (const p of E.poses) { const s = p.s - 1; if (!E.sortes[s].plan.chose) vivants.push(p); else { if (!par.has(s)) par.set(s, []); par.get(s).push(p); } }
		for (const [s, l] of par) {
			for (const p of l) { const r = Math.min(E.sortes[s].rayon * p.e * 0.95, 9); if (r > 0.7) U.contact.value.emprise(p.c[0], p.c[2], r, r, Math.atan2(p.c[5], p.c[3])); }
			const N = l.length, A = new Float32Array(N * 4), B = new Float32Array(N * 4), C = new Float32Array(N * 4), centre = l.map((p) => [p.c[0], p.c[1], p.c[2], E.sortes[s].rayon * p.e]);
			const tables = l.map((p) => { const c = p.c, e = p.e; return [[c[3] * e, c[4] * e, c[5] * e, c[0]], [c[6] * e, c[7] * e, c[8] * e, c[1]], [c[9] * e, c[10] * e, c[11] * e, c[2]]]; });
			const mailles = peaux[s].map((m) => { const g = repeter(m.g, { iA: [A, 4], iB: [B, 4], iC: [C, 4] }, 0), vue = poser(scene, g, M.peau(U, { verre: m.verre, ech: m.e, opaque: m.opaque })); if (m.verre) vue.renderOrder = 5; else poser(ombres, g, M.ombrePeau(m.e)); return { g, vue }; });
			const o = { centre, tables, A, B, C, mailles, cache: [] }; l.forEach((p, k) => { p.ou = [o, k]; }); objets.push(o);
		}
	}
	avance(0.68); await souffle();

	// ---------------------------------------------------------------- nature
	const textures = {}, moyenne = {};
	const toile = petiteToile(8, 8);
	for (const [k, r] of Object.entries(E.textures)) {
		textures[k] = await texture(r, true);
		const c = toile.getContext("2d", { willReadFrequently: true });
		c.clearRect(0, 0, 8, 8); c.drawImage(textures[k].image, 0, 0, 8, 8);
		const d = c.getImageData(0, 0, 8, 8).data; let a = 0; const m = [0, 0, 0];
		for (let q = 0; q < d.length; q += 4) { a += d[q + 3]; for (let e = 0; e < 3; e++) m[e] += d[q + e] * d[q + 3]; }
		moyenne[k] = m.map((v) => v / Math.max(1, a));
	}
	const modeles = E.modeles.map((niveaux, k) => niveaux.map((parties) => parties.map((r) => {
		const b = paquet.sommets(r.v), n = r.v.n, dv = new DataView(b.buffer), p = new Int16Array(n * 4), oct = new Int8Array(n * 4), uv = new Int16Array(n * 2), cl = new Uint8Array(n * 4);
		for (let v = 0; v < n; v++) { for (let e = 0; e < 3; e++) p[v * 4 + e] = dv.getInt16(v * 16 + e * 2, true); oct[v * 4] = dv.getInt8(v * 16 + 6); oct[v * 4 + 1] = dv.getInt8(v * 16 + 7); uv[v * 2] = dv.getInt16(v * 16 + 8, true); uv[v * 2 + 1] = dv.getInt16(v * 16 + 10, true); cl[v * 4] = b[v * 16 + 12]; }
		const g = new THREE.BufferGeometry();
		g.setAttribute("position", new THREE.BufferAttribute(p, 4)); g.setAttribute("oct", new THREE.BufferAttribute(oct, 4)); g.setAttribute("uv", new THREE.BufferAttribute(uv, 2)); g.setAttribute("clair", new THREE.BufferAttribute(cl, 4));
		g.setIndex(new THREE.BufferAttribute(paquet.faces(r.i), 1));
		return { g, t: r.t, ...M.plante(U, { nom: r.t, image: textures[r.t], decoupe: E.textures[r.t].decoupe, e: r.e, uv: r.uv, vent: /^rocher|^souche/.test(E.noms[k]) ? 0 : 1 }) };
	})));
	avance(0.8); await souffle();

	const plantes = [], CASE = 96, cases = new Map(), demi = T / 2, F = 256, bois = new Float32Array(F * F * 4), troncs = [];
	{ const b = paquet.sommets(E.plantes), dv = new DataView(b.buffer), r = {};
		for (let k = 0; k < E.plantes.n; k++) {
			const q = k * 16, x = dv.getUint16(q, true) / E.fin - demi, z = dv.getUint16(q + 4, true) / E.fin - demi, m = b[q + 6], ex = dv.getUint16(q + 8, true) / 1024, petit = GENRE_PETIT.test(E.noms[m]);
			let y = dv.getUint16(q + 2, true) / E.fin + E.y0;
			terrain.sol(x, z, y + 5, r); // le sol simplifié n'est pas tout à fait celui du jeu
			if (y - r.y < 5) y = r.y - (petit ? 0.05 : 0.25);
			const p = [x, y, z, (b[q + 7] / 256) * Math.PI * 2, ex, dv.getUint16(q + 10, true) / 1024, m, petit];
			plantes.push(p);
			const c = `${Math.floor(x / CASE)},${Math.floor(z / CASE)}`;
			if (!cases.has(c)) cases.set(c, { x: (Math.floor(x / CASE) + 0.5) * CASE, z: (Math.floor(z / CASE) + 0.5) * CASE, y, l: [], p: [] });
			cases.get(c)[petit ? "p" : "l"].push(p);
			if (!petit) {
				troncs.push({ x, y: y + 6, z, q: [0, 0, 0, 1], s: [1.7 * ex, 14, 1.7 * ex], coin: false });
				const feuille = E.modeles[m][1].map((u) => u.t).find((t) => E.textures[t].decoupe), teinte = moyenne[feuille ?? E.modeles[m][1][0].t];
				const u = ((x + demi) / T) * F - 0.5, v = ((z + demi) / T) * F - 0.5, R = Math.ceil((14 / T) * F) + 1;
				for (let i = Math.floor(u) - R; i <= u + R; i++) for (let j = Math.floor(v) - R; j <= v + R; j++) {
					if (i < 0 || j < 0 || i >= F || j >= F) continue;
					const w = Math.max(0, 1 - Math.hypot(i - u, j - v) / R) * 0.75, o = (j * F + i) * 4;
					for (let e = 0; e < 3; e++) bois[o + e] += teinte[e] * w; bois[o + 3] += w;
				}
			}
		}
		const d = new Uint8Array(F * F * 4);
		for (let q = 0; q < d.length; q += 4) { const w = bois[q + 3]; for (let e = 0; e < 3; e++) d[q + e] = w ? bois[q + e] / w : 0; d[q + 3] = Math.min(255, w * 255); }
		const t = new THREE.DataTexture(d, F, F, THREE.RGBAFormat); t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; U.foret.value = t;
		const ap = document.createElement("canvas"); ap.width = ap.height = F; const im = new ImageData(F, F); for (let q = 0; q < d.length; q += 4) { for (let e = 0; e < 3; e++) im.data[q + e] = d[q + e] * 0.8; im.data[q + 3] = d[q + 3] * 0.8; } ap.getContext("2d").putImageData(im, 0, 0); t.apercu = ap;
	}
	terrain.constructions([...terrain.pieces, ...troncs]);
	avance(0.9); await souffle();

	// Un lot par modèle et par finesse, rempli selon l'endroit et la direction du regard.
	const lotsNature = new Map();
	const lotNature = (m, d) => {
		const cle = m * 4 + d;
		if (!lotsNature.has(cle)) {
			let taille = 64, A = new Float32Array(taille * 4), Es = new Float32Array(taille * 2);
			const parties = modeles[m][d], lot = { n: 0, meshes: [], mettre(p) { if (this.n === taille) this.grandir(); A[this.n * 4] = p[0]; A[this.n * 4 + 1] = p[1]; A[this.n * 4 + 2] = p[2]; A[this.n * 4 + 3] = p[3]; Es[this.n * 2] = p[4]; Es[this.n * 2 + 1] = p[5]; this.n++; },
				grandir() { taille *= 2; const a = new Float32Array(taille * 4), e = new Float32Array(taille * 2); a.set(A); e.set(Es); A = a; Es = e; this.monter(); },
				monter() { for (const o of this.meshes) { o.geometry.dispose(); o.parent.remove(o); } this.meshes = [];
					for (const p of parties) { const g = repeter(p.g, { iA: [A, 4], iE: [Es, 2] }, this.n); g.attributes.iA.setUsage(THREE.DynamicDrawUsage); this.meshes.push(poser(scene, g, p.vue)); if (d < 2 && !/^(touffe|fleurs)/.test(E.noms[m])) this.meshes.push(poser(ombres, g, p.ombre)); } },
				finir() { for (const o of this.meshes) { const g = o.geometry; g.instanceCount = this.n; g.attributes.iA.needsUpdate = g.attributes.iE.needsUpdate = true; o.visible = this.n > 0; } } };
			lot.monter(); lotsNature.set(cle, lot);
		}
		return lotsNature.get(cle);
	};

	// herbe semée autour du visiteur, comme l'herbe animée de Roblox : des brins, et quelques fleurs
	const fleurs = E.noms.indexOf("fleurs"), herbe = new Map(), CH = 12, BRINS = 9000, brinA = new Float32Array(BRINS * 4), brinE = new Float32Array(BRINS * 2);
	const pre = repeter(M.touffeDeBrins(), { iA: [brinA, 4], iE: [brinE, 2] }, 0); poser(scene, pre, M.brins(U));
	for (const e of ["iA", "iE"]) pre.attributes[e].setUsage(THREE.DynamicDrawUsage);
	const semer = (i, j) => {
		let h = (Math.imul(i, 73856093) ^ Math.imul(j, 19349663)) >>> 0;
		const hasard = () => ((h = (Math.imul(h, 1664525) + 1013904223) >>> 0) / 4294967296), l = [], r = {};
		for (let k = 0; k < 130; k++) {
			const x = (i + hasard()) * CH, z = (j + hasard()) * CH, tour = hasard() * 6.28, e = hasard(), f = hasard();
			terrain.sol(x, z, 5000, r);
			if (r.genre !== 1 && !(r.genre === 3 && f > 0.6) || r.ny < 0.72 || r.y === -Infinity || r.y < niveauEau(x, z)) continue;
			if (terrain.pres(x, z).some((p) => Terrain.dessus(terrain.pieces[p], x, r.y + 3, z) > r.y - 0.2)) continue;
			const haut = 0.55 + 0.45 * Math.sin(x * 0.07) * Math.cos(z * 0.09); // des coins plus fournis que d'autres
			l.push(f < 0.012 && fleurs >= 0 ? [x, r.y - 0.05, z, tour, 0.6 + e * 0.4, 0.5 + e * 0.3, fleurs] : [x, r.y - 0.04, z, tour, 0.8 + e * 0.7, 0.35 + e * 0.5 + haut * 0.45, -1]);
		}
		return l;
	};

	const cone = new THREE.Frustum(), mat = new THREE.Matrix4(), boule = new THREE.Sphere();
	// Choisit ce qui se dessine : portée des arbres, finesse, direction du regard.
	function garnir(cam, q) {
		cone.setFromProjectionMatrix(mat.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse));
		const { x, y, z } = cam.position;
		for (const l of lotsNature.values()) l.n = 0;
		let arbres = 0;
		for (const c of cases.values()) {
			const d = Math.hypot(c.x - x, c.z - z);
			if (d > q.arbres + 70) continue;
			boule.center.set(c.x, c.y + 20, c.z); boule.radius = 130;
			const proche = d < 170;
			if (!proche && !cone.intersectsSphere(boule)) continue;
			for (const p of c.l) { const e = Math.hypot(p[0] - x, p[1] - y, p[2] - z); if (e < q.arbres) { lotNature(p[6], e < q.fin ? 0 : e < q.moyen ? 1 : 2).mettre(p); arbres++; } }
			if (d < q.petits + 70) for (const p of c.p) { const e = Math.hypot(p[0] - x, p[2] - z); if (e < q.petits * (p[4] > 1.4 ? 1.6 : 1)) lotNature(p[6], e < q.fin * 0.6 ? 0 : e < 70 ? 1 : 2).mettre(p); }
		}
		let nb = 0;
		if (q.herbe) {
			const ci = Math.floor(x / CH), cj = Math.floor(z / CH), R = Math.ceil(q.herbe / CH);
			for (let i = -R; i <= R; i++) for (let j = -R; j <= R; j++) {
				const d = Math.hypot((ci + i + 0.5) * CH - x, (cj + j + 0.5) * CH - z);
				if (d > q.herbe) continue;
				const cle = (ci + i) * 65536 + cj + j;
				if (!herbe.has(cle)) { if (herbe.size > 900) herbe.delete(herbe.keys().next().value); herbe.set(cle, semer(ci + i, cj + j)); }
				const l = herbe.get(cle), part = l.length * Math.min(1, 1.5 * (1 - d / q.herbe) + 0.12); // de moins en moins de brins au loin
				boule.center.set((ci + i + 0.5) * CH, l[0]?.[1] ?? y, (cj + j + 0.5) * CH); boule.radius = CH;
				if (!cone.intersectsSphere(boule) && d > CH * 2) continue;
				for (let k = 0; k < part; k++) { const p = l[k]; if (p[6] >= 0) { lotNature(p[6], 1).mettre(p); continue; } if (nb === BRINS) break; brinA[nb * 4] = p[0]; brinA[nb * 4 + 1] = p[1]; brinA[nb * 4 + 2] = p[2]; brinA[nb * 4 + 3] = p[3]; brinE[nb * 2] = p[4]; brinE[nb * 2 + 1] = p[5]; nb++; }
			}
		}
		pre.instanceCount = nb; pre.attributes.iA.needsUpdate = pre.attributes.iE.needsUpdate = true;
		for (const l of lotsNature.values()) l.finir();
		for (const o of objets) {
			let n = 0;
			o.centre.forEach(([a, b, c, r], k) => {
				const d = Math.hypot(a - x, b - y, c - z);
				if (o.cache[k] || d > Math.max(q.objets, r * 45)) return;
				boule.center.set(a, b, c); boule.radius = r + 2;
				if (d > 110 && !cone.intersectsSphere(boule)) return;
				o.A.set(o.tables[k][0], n * 4); o.B.set(o.tables[k][1], n * 4); o.C.set(o.tables[k][2], n * 4); n++;
			});
			for (const m of o.mailles) { m.g.instanceCount = n; for (const a of ["iA", "iB", "iC"]) m.g.attributes[a].needsUpdate = true; m.vue.visible = n > 0; }
		}
		return arbres;
	}

	// ---------------------------------------------------------------- ombres portées autour du visiteur
	const soleil = new THREE.OrthographicCamera(-1, 1, 1, -1, 1, 700);
	let cible = null;
	const enUn = new THREE.Matrix4().set(0.5, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0.5, 0.5, 0, 0, 0, 1);
	function ombrer(rendu, p, cote, rayon) {
		if (!cote) { U.avecOmbre.value = 0; return; }
		if (!cible || cible.width !== cote) { cible?.dispose(); cible = new THREE.WebGLRenderTarget(cote, cote, { depthTexture: new THREE.DepthTexture(cote, cote, THREE.UnsignedIntType) }); cible.depthTexture.minFilter = cible.depthTexture.magFilter = THREE.NearestFilter; U.ombres.value = cible.depthTexture; U.pas.value = 1 / cote; }
		Object.assign(soleil, { left: -rayon, right: rayon, top: rayon, bottom: -rayon });
		soleil.position.copy(p).addScaledVector(U.S.value, 350); soleil.lookAt(p); soleil.updateProjectionMatrix(); soleil.updateMatrixWorld();
		U.versOmbre.value.copy(enUn).multiply(soleil.projectionMatrix).multiply(soleil.matrixWorldInverse);
		rendu.setRenderTarget(cible); rendu.clear(); rendu.render(ombres, soleil); rendu.setRenderTarget(null);
		U.avecOmbre.value = 1;
	}
	function lumiere(rendu, nuit) {
		M.eclairer(U, E, nuit); ciel(rendu);
	}
	avance(1);
	const feuillage = (x, y, z, r) => { let n = 0; for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) for (const p of cases.get(`${Math.floor(x / CASE) + i},${Math.floor(z / CASE) + j}`)?.l ?? []) if (Math.hypot(p[0] - x, p[2] - z) < r * p[4] && y < p[1] + 60 * p[5]) n++; return n; };
	const cacher = (n, oui) => { const p = E.poses[n - 1]; if (p.ou) p.ou[0].cache[p.ou[1]] = oui; else p.vif.pris = oui; }; // un œuf volé, un filon vidé
	const ciel = (rendu) => { U.cielCube.value = null; oeilCiel.update(rendu, sceneCiel); U.cielCube.value = cube.texture; };
	return { cacher, ciel, feuillage, E, U, scene, ombres, terrain, niveauEau, peaux, vivants, garnir, ombrer, lumiere };
}
function petiteToile(l, h) { if (typeof OffscreenCanvas !== "undefined") return new OffscreenCanvas(l, h); const c = document.createElement("canvas"); c.width = l; c.height = h; return c; }
