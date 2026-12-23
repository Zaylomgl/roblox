// Regarde les images d'un monde à la place d'une personne et refuse celles qui ne donneraient pas
// envie de cliquer : trop sombres, ternes, plates, ou bouchées par quelque chose devant l'objectif.
//   node mondes/apercu/beaute.mjs <nom> [autres noms]     code de sortie 1 si une image est refusée
//   node mondes/apercu/beaute.mjs --fichier=image.jpg     mesures d'une image quelconque
//
// Ce que dit chaque mesure est écrit dans mesures.mjs. Les seuils viennent des images du dépôt et de cadrages ratés exprès (voir mondes/fabrique/README.md).
import { existsSync } from "node:fs";
import { readFile } from "node:fs/promises";
import { fermer, mesurer, VUES } from "./mesures.mjs";

const noms = process.argv.slice(2).filter((a) => !a.startsWith("--"));
const fichier = process.argv.find((a) => a.startsWith("--fichier="))?.slice(10);

// [minimum, maximum] de chaque mesure, selon l'image ; la nuit a le droit d'être sombre.
const SEUILS = {
	jour: { clair: [0.2, 0.88], contraste: [0.25, 1], couleur: [0.05, 2], bouche: [0, 0.6] },
	nuit: { clair: [0.09, 0.7], contraste: [0.22, 1], couleur: [0.05, 2], bouche: [0, 0.6] },
};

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
	const images = [];
	for (const [chemin, zones, titres] of [
		[`mondes/apercus/${nom}.jpg`, VUES, ["vue 1", "vue 2", "vue 3", "vue 4"]],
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
await fermer();
process.exit(refus > 0 ? 1 : 0);
