// Mesures d'une image de monde, partagées par beaute.mjs et comparer.mjs.
// Chaque image est réduite à 96 × 54 points, puis mesurée :
//   clair     luminosité moyenne (0 à 1)
//   contraste écart entre les tons sombres et clairs (0 à 1)
//   couleur   vivacité des couleurs, mesure de Hasler et Süsstrunk (0 à 1 environ)
//   bouche    part de l'image prise par un seul aplat, hors du ciel : un mur, un plafond, le sol
//   vide      part de l'image, hors du ciel, sans aucun détail (mesurée en 480 × 272) : sol nu, façade
//             lisse, eau calme. Ce n'est pas un défaut en soi : elle dit où regarder d'abord.
import { readFile } from "node:fs/promises";
import { createRequire } from "node:module";

const require = createRequire(new URL("../../fabrique/apercu/", import.meta.url)); // là où les outils sont installés
const { chromium } = require("playwright");

const nav = await chromium.launch();
export const page = await nav.newPage();
export const fermer = () => nav.close();

// Les quatre vues d'un aperçu : x, y, largeur, hauteur, en parts de l'image.
export const VUES = [0, 1, 2, 3].map((k) => [(k % 2) / 2, Math.floor(k / 2) / 2, 0.5, 0.5]);

export async function adresse(chemin) {
	const type = chemin.endsWith("png") ? "png" : "jpeg";
	return `data:image/${type};base64,${(await readFile(chemin)).toString("base64")}`;
}

export async function mesurer(chemin, zones) {
	const source = await adresse(chemin);
	return page.evaluate(
		async ([source, zones]) => {
			const image = new Image();
			image.src = source;
			await image.decode();
			const [L, H] = [96, 54];
			return zones.map(([x, y, l, h]) => {
				const toile = document.createElement("canvas");
				[toile.width, toile.height] = [L, H];
				const c = toile.getContext("2d");
				c.imageSmoothingQuality = "high";
				const [li, hi] = [image.naturalWidth, image.naturalHeight];
				c.drawImage(image, x * li, y * hi, l * li, h * hi, 0, 0, L, H);
				const d = c.getImageData(0, 0, L, H).data;
				const lum = new Float32Array(L * H);
				let [rg, yb, rg2, yb2] = [0, 0, 0, 0];
				for (let i = 0; i < L * H; i++) {
					const [r, v, b] = [d[i * 4] / 255, d[i * 4 + 1] / 255, d[i * 4 + 2] / 255];
					lum[i] = 0.2126 * r + 0.7152 * v + 0.0722 * b;
					const [a, e] = [r - v, (r + v) / 2 - b];
					rg += a;
					yb += e;
					rg2 += a * a;
					yb2 += e * e;
				}
				const n = L * H;
				const [ma, me] = [rg / n, yb / n];
				const ecart = Math.sqrt(Math.max(0, rg2 / n - ma * ma) + Math.max(0, yb2 / n - me * me));
				const tri = Float32Array.from(lum).sort();
				// aplats : on remplit de proche en proche les points presque identiques à leur voisin
				const vu = new Uint8Array(n);
				let bouche = 0;
				for (let depart = 0; depart < n; depart++) {
					if (vu[depart]) continue;
					const pile = [depart];
					vu[depart] = 1;
					let [taille, haut] = [0, 0];
					while (pile.length) {
						const p = pile.pop();
						const [px, py] = [p % L, Math.floor(p / L)];
						taille++;
						if (py === 0) haut++;
						for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
							const [qx, qy] = [px + dx, py + dy];
							if (qx < 0 || qy < 0 || qx >= L || qy >= H) continue;
							const q = qy * L + qx;
							if (vu[q]) continue;
							const e = Math.abs(d[p * 4] - d[q * 4]) + Math.abs(d[p * 4 + 1] - d[q * 4 + 1]) + Math.abs(d[p * 4 + 2] - d[q * 4 + 2]);
							if (e < 15) {
								vu[q] = 1;
								pile.push(q);
							}
						}
					}
					const ciel = haut > L * 0.3 && lum[depart] > 0.3;
					if (!ciel) bouche = Math.max(bouche, taille / n);
				}
				// vide : part de l'image, hors du ciel, où rien ne se dessine de près
				const [FL, FH, B] = [480, 272, 8];
				const fine = document.createElement("canvas");
				[fine.width, fine.height] = [FL, FH];
				const cf = fine.getContext("2d");
				cf.imageSmoothingQuality = "high";
				cf.drawImage(image, x * li, y * hi, l * li, h * hi, 0, 0, FL, FH);
				const f = cf.getImageData(0, 0, FL, FH).data;
				const [CL, CH] = [FL / B, FH / B];
				const lisse = new Uint8Array(CL * CH);
				for (let cy = 0; cy < CH; cy++) {
					for (let cx = 0; cx < CL; cx++) {
						let [s1, s2] = [0, 0];
						for (let q = 0; q < B * B; q++) {
							const o = ((cy * B + Math.floor(q / B)) * FL + cx * B + (q % B)) * 4;
							const v = 0.2126 * f[o] + 0.7152 * f[o + 1] + 0.0722 * f[o + 2];
							s1 += v;
							s2 += v * v;
						}
						const moyenne = s1 / (B * B);
						lisse[cy * CL + cx] = Math.sqrt(Math.max(0, s2 / (B * B) - moyenne * moyenne)) < 3 ? 1 : 0;
					}
				}
				// le ciel : les carreaux lisses reliés au haut de l'image
				const ciel = new Uint8Array(CL * CH);
				const suite = [];
				for (let cx = 0; cx < CL; cx++) if (lisse[cx]) suite.push(cx);
				while (suite.length) {
					const q = suite.pop();
					if (ciel[q]) continue;
					ciel[q] = 1;
					const cx = q % CL;
					if (cx > 0 && lisse[q - 1]) suite.push(q - 1);
					if (cx < CL - 1 && lisse[q + 1]) suite.push(q + 1);
					if (q + CL < CL * CH && lisse[q + CL]) suite.push(q + CL);
				}
				let [vides, reste] = [0, 0];
				for (let q = 0; q < CL * CH; q++) {
					if (ciel[q]) continue;
					reste++;
					vides += lisse[q];
				}
				return {
					clair: tri.reduce((s, v) => s + v, 0) / n,
					contraste: tri[Math.floor(n * 0.95)] - tri[Math.floor(n * 0.05)],
					couleur: ecart + 0.3 * Math.hypot(ma, me),
					bouche,
					vide: reste ? vides / reste : 0,
				};
			});
		},
		[source, zones],
	);
}
