// Où est le sol, où sont les murs : tout ce qu'il faut pour marcher dans un monde.
const CASE = 16;
const PAS = 2.7; // hauteur qu'on monte sans sauter

function grille(cote) {
	const demi = cote / 2, n = Math.ceil(cote / CASE);
	return { n, i: (v) => Math.max(0, Math.min(n - 1, Math.floor((v + demi) / CASE))) };
}

export class Terrain {
	constructor(taille) { this.taille = taille; this.g = grille(taille); this.lots = []; this.pieces = []; }

	// lots : [{ pos: Float32Array, tri, genre: Uint8Array }]
	relief(lots) {
		const { n, i } = this.g, combien = new Uint32Array(n * n + 1);
		let total = 0;
		const parcourir = (faire) => lots.forEach((l, k) => {
			const { pos, tri } = l;
			for (let q = 0; q < tri.length; q += 3) {
				const a = tri[q] * 3, b = tri[q + 1] * 3, c = tri[q + 2] * 3;
				const x0 = i(Math.min(pos[a], pos[b], pos[c])), x1 = i(Math.max(pos[a], pos[b], pos[c])), z0 = i(Math.min(pos[a + 2], pos[b + 2], pos[c + 2])), z1 = i(Math.max(pos[a + 2], pos[b + 2], pos[c + 2]));
				for (let x = x0; x <= x1; x++) for (let z = z0; z <= z1; z++) faire(x * n + z, k, q);
			}
		});
		parcourir((c) => { combien[c + 1]++; total++; });
		for (let c = 0; c < n * n; c++) combien[c + 1] += combien[c];
		const ou = combien.slice(0, n * n), lot = new Uint16Array(total), face = new Uint32Array(total);
		parcourir((c, k, q) => { lot[ou[c]] = k; face[ou[c]++] = q; });
		Object.assign(this, { lots, debut: combien, lot, face });
	}

	// Surface la plus haute sous yMax ; `dessus` : première surface tournée vers le haut au-delà.
	sol(x, z, yMax, r = {}) {
		r.y = -Infinity; r.dessus = Infinity; r.genre = 0; r.ny = 1;
		const { n, i } = this.g, demi = this.taille / 2;
		if (Math.abs(x) >= demi || Math.abs(z) >= demi) return r;
		const c = i(x) * n + i(z);
		for (let e = this.debut[c]; e < this.debut[c + 1]; e++) {
			const { pos, tri, genre } = this.lots[this.lot[e]], q = this.face[e];
			const a = tri[q] * 3, b = tri[q + 1] * 3, d = tri[q + 2] * 3;
			const x1 = pos[b] - pos[a], z1 = pos[b + 2] - pos[a + 2], x2 = pos[d] - pos[a], z2 = pos[d + 2] - pos[a + 2], det = x1 * z2 - x2 * z1;
			if (Math.abs(det) < 1e-7) continue;
			const px = x - pos[a], pz = z - pos[a + 2], u = (px * z2 - x2 * pz) / det, v = (x1 * pz - px * z1) / det;
			if (u < -1e-4 || v < -1e-4 || u + v > 1.0001) continue;
			const y = pos[a + 1] + u * (pos[b + 1] - pos[a + 1]) + v * (pos[d + 1] - pos[a + 1]);
			if (y <= yMax) {
				if (y > r.y) {
					r.y = y; r.genre = genre[tri[q]];
					const y1 = pos[b + 1] - pos[a + 1], y2 = pos[d + 1] - pos[a + 1], nx = y1 * z2 - z1 * y2, nz = x1 * y2 - y1 * x2;
					r.ny = Math.abs(det) / Math.hypot(nx, det, nz);
				}
			} else if (det < 0 && y < r.dessus) r.dessus = y;
			else if (det > 0 && y < r.dessus) r.dessus = Infinity; // plafond de grotte : on est dessous, à l'air libre
		}
		return r;
	}

	// pieces : { x, y, z, q: [x,y,z,w], s: [l,h,p], coin: bool }
	constructions(pieces) {
		const { n, i } = this.g;
		this.pieces = pieces; this.casesP = new Map();
		pieces.forEach((p, k) => {
			const [a, b, c, d] = p.q, [l, h, f] = p.s.map((v) => v / 2);
			p.m = [1 - 2 * (b * b + c * c), 2 * (a * b - c * d), 2 * (a * c + b * d), 2 * (a * b + c * d), 1 - 2 * (a * a + c * c), 2 * (b * c - a * d), 2 * (a * c - b * d), 2 * (b * c + a * d), 1 - 2 * (a * a + b * b)];
			const m = p.m, ex = Math.abs(m[0]) * l + Math.abs(m[1]) * h + Math.abs(m[2]) * f, ez = Math.abs(m[6]) * l + Math.abs(m[7]) * h + Math.abs(m[8]) * f;
			p.ey = Math.abs(m[3]) * l + Math.abs(m[4]) * h + Math.abs(m[5]) * f;
			for (let x = i(p.x - ex - 1); x <= i(p.x + ex + 1); x++) for (let z = i(p.z - ez - 1); z <= i(p.z + ez + 1); z++) {
				const cle = x * n + z;
				if (!this.casesP.has(cle)) this.casesP.set(cle, []);
				this.casesP.get(cle).push(k);
			}
		});
	}
	pres(x, z) { const { n, i } = this.g; return this.casesP?.get(i(x) * n + i(z)) ?? []; }

	// Rayon contre une pièce : distance d'entrée, ou Infinity. dedans → 0.
	static toucher(p, x, y, z, dx, dy, dz) {
		const m = p.m, X = x - p.x, Y = y - p.y, Z = z - p.z;
		let t0 = -Infinity, t1 = Infinity;
		for (let k = 0; k < 3; k++) {
			const o = m[k] * X + m[k + 3] * Y + m[k + 6] * Z, d = m[k] * dx + m[k + 3] * dy + m[k + 6] * dz, h = p.s[k] / 2;
			if (Math.abs(d) < 1e-8) { if (Math.abs(o) > h) return Infinity; continue; }
			const a = (-h - o) / d, b = (h - o) / d;
			t0 = Math.max(t0, Math.min(a, b)); t1 = Math.min(t1, Math.max(a, b));
		}
		return t1 < Math.max(t0, 0) ? Infinity : Math.max(0, t0);
	}
	// Dessus d'une pièce à la verticale de (x, z), en partant de y vers le bas.
	static dessus(p, x, y, z) {
		const t = Terrain.toucher(p, x, y, z, 0, -1, 0);
		if (t === Infinity) return -Infinity;
		if (p.coin && Math.abs(p.m[4]) > 0.95) { // pente : la surface monte vers l'arrière
			const Z = p.m[2] * (x - p.x) + p.m[8] * (z - p.z), s = p.m[4] > 0 ? Z / p.s[2] + 0.5 : 1;
			return Math.min(y - t, p.y - p.s[1] / 2 + p.s[1] * Math.max(0, Math.min(1, s)));
		}
		return y - t;
	}

	// Sol sous les pieds, terrain et constructions confondus.
	appui(x, z, y, r = {}) {
		this.sol(x, z, y + PAS, r);
		r.piece = false;
		for (const k of this.pres(x, z)) {
			const p = this.pieces[k];
			if (p.y - p.ey > y + PAS) continue;
			const h = Terrain.dessus(p, x, y + PAS, z);
			if (h > r.y && h < y + PAS - 0.01) { r.y = h; r.ny = 1; r.genre = 0; r.piece = true; }
		}
		return r;
	}

	// Repousse un personnage (rayon r, pieds en y) hors des murs. `o` : { x, z } modifié sur place.
	ecarter(o, y, rayon) {
		for (let tour = 0; tour < 3; tour++) {
			let bouge = false;
			for (const k of this.pres(o.x, o.z)) {
				const p = this.pieces[k];
				if (p.y - p.ey > y + 4.6 || p.y + p.ey < y + PAS) continue;
				if (p.coin && Terrain.dessus(p, o.x, y + 40, o.z) < y + PAS) continue;
				for (const h of [PAS + 0.2, 4.2]) {
					const m = p.m, X = o.x - p.x, Y = y + h - p.y, Z = o.z - p.z;
					const l = [0, 1, 2].map((e) => m[e] * X + m[e + 3] * Y + m[e + 6] * Z), c = l.map((v, e) => Math.max(-p.s[e] / 2, Math.min(p.s[e] / 2, v)));
					let d = l.map((v, e) => v - c[e]), long = Math.hypot(...d);
					if (long >= rayon) continue;
					if (long < 1e-6) { // dedans : sortir par le côté le plus proche
						let mieux = 0, ecart = Infinity;
						for (const e of [0, 1, 2]) { if (Math.abs(m[e + 3]) > 0.7) continue; const v = p.s[e] / 2 - Math.abs(l[e]); if (v < ecart) { ecart = v; mieux = e; } }
						if (ecart === Infinity) continue;
						d = [0, 0, 0]; d[mieux] = l[mieux] < 0 ? -1 : 1; long = -ecart;
						const f = rayon - long;
						o.x += (m[mieux] * d[mieux]) * f; o.z += (m[mieux + 6] * d[mieux]) * f;
					} else {
						const f = (rayon - long) / long;
						o.x += (m[0] * d[0] + m[1] * d[1] + m[2] * d[2]) * f; o.z += (m[6] * d[0] + m[7] * d[1] + m[8] * d[2]) * f;
					}
					bouge = true;
				}
			}
			if (!bouge) return;
		}
	}

	// Jusqu'où l'œil peut reculer sans passer derrière un mur ou sous terre.
	recul(x, y, z, dx, dy, dz, max) {
		let libre = max;
		const vus = new Set(), r = {};
		for (let t = 1; t <= max; t += 1.5) {
			const X = x + dx * t, Y = y + dy * t, Z = z + dz * t;
			this.sol(X, Z, Y - 0.6, r);
			if (r.dessus !== Infinity) { libre = Math.min(libre, t - 1); break; }
			for (const k of this.pres(X, Z)) if (!vus.has(k)) { vus.add(k); libre = Math.min(libre, Terrain.toucher(this.pieces[k], x, y, z, dx, dy, dz) - 0.4); }
			if (libre < t) break;
		}
		return Math.max(0.3, libre);
	}
}
