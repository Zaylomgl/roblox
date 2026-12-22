// Relief d'un monde, lu dans build/mondes/<nom>.bin et .json (écrits par exporter.luau), puis
// transformé en surface lisse comme le fait Roblox. Partagé par les aperçus (rendre.mjs) et par
// la visite sur téléphone (mondes/visite/emballer.mjs).
import { readFile } from "node:fs/promises";

export async function charger(nom) {
	const infos = JSON.parse(await readFile(`build/mondes/${nom}.json`, "utf8"));
	const bin = await readFile(`build/mondes/${nom}.bin`);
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

	// genre plus fin, pour la visite : 6 sable, 7 terre, 8 bitume et dallage
	const genresFins = nomsMat.map((n, k) => ({ Sand: 6, Salt: 6, Ground: 7, Mud: 7, Asphalt: 8, Concrete: 8, Pavement: 8 })[n] ?? genres[k]);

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
	function mailler(b) {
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
		const pos = [], nor = [], col = [], gen = [], fin = [], tri = [];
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
			let gx = 0, gy = 0, gz = 0; const cc = [0, 0, 0]; let poids = 0; const gg = [0, 0, 0, 0, 0, 0], gf = [0, 0, 0, 0, 0, 0, 0, 0, 0];
			for (let e = 0; e < 8; e++) {
				gx += v[e] * (e & 1 ? -1 : 1); gy += v[e] * ((e >> 1) & 1 ? -1 : 1); gz += v[e] * (e >> 2 ? -1 : 1);
				const m = Mt[ix(a + (e & 1), k + ((e >> 1) & 1), c + (e >> 2))];
				if (m > 1) { const w = v[e] * ((e >> 1) & 1 ? 2 : 1); poids += w; for (let q = 0; q < 3; q++) cc[q] += couleurs[m][q] * w; gg[genres[m]] += w; gf[genresFins[m]] += w; }
			}
			const g = Math.hypot(gx, gy, gz) || 1;
			const nn = [gx / g, gy / g, gz / g];
			idx[ix(a, k, c)] = pos.length / 3;
			pos.push(px * V, py, pz * V); nor.push(...nn);
			const o = ombre(px + nn[0], py + nn[1] * V + 1, pz + nn[2]), ao = occlusion(px, py, pz);
			col.push(cc[0] / poids, cc[1] / poids, cc[2] / poids, o);
			let gm = 0; for (let q = 1; q < 6; q++) if (gg[q] > gg[gm]) gm = q;
			gen.push(gm === 5 ? -1 : gm, ao);
			fin.push(gf.indexOf(Math.max(...gf)));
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
		return { i: b.i, j: b.j, pos: new Float32Array(pos), nor: new Float32Array(nor), col: new Float32Array(col), gen: new Float32Array(gen), fin, tri: new Uint32Array(tri), eau: new Float32Array(eau) };
	}
	return { infos, V, COTE, demi, L, S, nuit, blocs, sommet, lire, ombre, occlusion, couleurs, genres, mailler };
}
