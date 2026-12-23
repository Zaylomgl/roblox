// Vérifie que les gestes de la visite sont bien ceux du jeu : node mondes/visite/verifier.mjs <monde…>
import { readFile } from "node:fs/promises";
import { pose } from "./gestes.js";
import { ecartAvecLeJeu } from "./regles.js";

let total = 0, pire = 0, tirages = 0;
for (const nom of process.argv.slice(2)) {
	const { temoins, sortes, jeu, regles } = JSON.parse(await readFile(`build/visite/${nom}-vie.json`, "utf8"));
	for (const t of temoins) {
		const r = pose(t.nom, t.phase, ...t.e, sortes[t.s - 1].plan, t.g);
		const ecart = Math.max(...r.map((v, k) => Math.abs(v - t.r[k])));
		if (!(ecart < 1e-6)) { console.error(`✖ ${nom} : ${t.nom} (${sortes[t.s - 1].plan.g})`, r, t.r); process.exit(1); }
		total++; pire = Math.max(pire, ecart);
	}
	const liste = Array.isArray(regles) ? regles : []; // une liste vide de Luau devient un objet
	const faux = ecartAvecLeJeu(jeu.propre, liste);
	if (faux) { console.error(`✖ ${nom} : règle différente du jeu`, faux); process.exit(1); }
	if (jeu.mode !== "exploration" && liste.length < 50) { console.error(`✖ ${nom} : règles sans témoins`); process.exit(1); }
	tirages += liste.length;
}
if (!total) { console.error("✖ aucune pose à comparer"); process.exit(1); }
console.log(`✔ ${total} poses identiques à celles du jeu (écart maximal ${pire.toExponential(1)}), ${tirages} règles retrouvées`);
