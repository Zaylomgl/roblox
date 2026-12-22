// Regarde les images d'un monde à la place d'une personne et refuse celles qui ne donneraient pas
// envie de cliquer : trop sombres, ternes, plates, ou bouchées par quelque chose devant l'objectif.
//   node mondes/apercu/beaute.mjs <nom> [autres noms]     code de sortie 1 si une image est refusée
//   node mondes/apercu/beaute.mjs --fichier=image.jpg     mesures d'une image quelconque
//
// Chaque image est réduite à 96 × 54 points, puis mesurée :
//   clair     luminosité moyenne (0 à 1)
//   contraste écart entre les tons sombres et clairs (0 à 1)
//   couleur   vivacité des couleurs, mesure de Hasler et Süsstrunk (0 à 1 environ)
//   bouche    part de l'image prise par un seul aplat, hors du ciel : un mur, un plafond, le sol
// Les seuils viennent des images du dépôt et de cadrages ratés exprès (voir mondes/fabrique/README.md).
import { existsSync } from "node:fs";
import { readFile } from "node:fs/promises";
import { createRequire } from "node:module";

const require = createRequire(new URL("../../fabrique/apercu/", import.meta.url)); // là où les outils sont installés
const { chromium } = require("playwright");
const noms = process.argv.slice(2).filter((a) => !a.startsWith("--"));
const fichier = process.argv.find((a) => a.startsWith("--fichier="))?.slice(10);

// [minimum, maximum] de chaque mesure, selon l'image ; la nuit a le droit d'être sombre.
const SEUILS = {
	jour: { clair: [0.2, 0.88], contraste: [0.25, 1], couleur: [0.05, 2], bouche: [0, 0.6] },
	nuit: { clair: [0.09, 0.7], contraste: [0.22, 1], couleur: [0.05, 2], bouche: [0, 0.6] },
};

const nav = await chromium.launch();
const page = await nav.newPage();

async function mesurer(chemin, zones) {
	const type = chemin.endsWith("png") ? "png" : "jpeg";
	const source = `data:image/${type};base64,${(await readFile(chemin)).toString("base64")}`;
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
				return {
					clair: tri.reduce((s, v) => s + v, 0) / n,
					contraste: tri[Math.floor(n * 0.95)] - tri[Math.floor(n * 0.05)],
					couleur: ecart + 0.3 * Math.hypot(ma, me),
					bouche,
				};
			});
		},
		[source, zones],
	);
}

function ecrire(m) {
	return Object.entries(m)
		.map(([cle, v]) => `${cle} ${v.toFixed(2)}`)
		.join(", ");
}

let refus = 0;
if (fichier) console.log(ecrire((await mesurer(fichier, [[0, 0, 1, 1]]))[0]));
for (const nom of noms) {
	const definition = await readFile(`mondes/definitions/${nom}.luau`, "utf8");
	const seuils = SEUILS[/^\tmode = "nuits"/m.test(definition) ? "nuit" : "jour"];
	const quarts = [0, 1, 2, 3].map((k) => [(k % 2) / 2, Math.floor(k / 2) / 2, 0.5, 0.5]);
	const images = [];
	for (const [chemin, zones, titres] of [
		[`mondes/apercus/${nom}.jpg`, quarts, ["vue 1", "vue 2", "vue 3", "vue 4"]],
		[`mondes/affiches/${nom}-miniature.jpg`, [[0, 0, 1, 1]], ["miniature"]],
		[`mondes/affiches/${nom}-icone.png`, [[0.05, 0.05, 0.9, 0.9]], ["icône"]],
	]) {
		if (!existsSync(chemin)) continue;
		(await mesurer(chemin, zones)).forEach((m, k) => images.push([titres[k], m]));
	}
	for (const [titre, m] of images) {
		const torts = Object.entries(seuils)
			.filter(([cle, [bas, haut]]) => m[cle] < bas || m[cle] > haut)
			.map(([cle]) => cle);
		refus += torts.length > 0 ? 1 : 0;
		console.log(`${torts.length ? "✖" : "✔"} ${nom} ${titre} : ${ecrire(m)}${torts.length ? ` → ${torts.join(", ")}` : ""}`);
	}
	if (images.length === 0) {
		console.log(`✖ ${nom} : aucune image`);
		refus++;
	}
}
await nav.close();
process.exit(refus > 0 ? 1 : 0);
