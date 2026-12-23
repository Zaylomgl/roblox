// Réunit la page et les mondes emballés dans build/visite/site : node mondes/visite/site.mjs
import { readFile, writeFile, readdir, copyFile, stat, open } from "node:fs/promises";
import { GAMMES } from "./sons.js";

const site = "build/visite/site", modules = "fabrique/apercu/node_modules";
const ORDRE = ["automne", "lavande-jardin", "pastel-jardin", "dinos", "mine", "peche", "nuits", "ville", "fjord", "canyon", "jungle", "volcan"];
const NOMS = { "lavande-jardin": "Le jardin de lavande", "pastel-jardin": "Le jardin des rêves", automne: "Vallée d'automne", dinos: "L'île aux dinosaures", mine: "La mine et la forge", peche: "L'archipel des pêcheurs", nuits: "La forêt des nuits", ville: "La ville", fjord: "Les fjords du Nord", canyon: "Le grand canyon", jungle: "La jungle perdue", volcan: "Le volcan et le glacier" };
for (const f of ["index.html", "style.css", "visite.js", "donnees.js", "matieres.js", "rendu.js", "scene.js", "terrain.js", "vie.js", "gestes.js", "jouer.js", "modes.js", "regles.js", "sons.js", "effets.js"]) await copyFile(`mondes/visite/${f}`, `${site}/${f}`);
await copyFile(`${modules}/three/build/three.module.min.js`, `${site}/three.module.min.js`);
await copyFile(`${modules}/meshoptimizer/meshopt_decoder.mjs`, `${site}/meshopt_decoder.js`);
await copyFile(`${modules}/meshoptimizer/meshopt_decoder_reference.js`, `${site}/meshopt_decoder_reference.js`);
const presents = (await readdir(site)).filter((f) => f.endsWith(".bin")).map((f) => f.slice(0, -4));
const mondes = [], muets = presents.filter((n) => !GAMMES[n] || !NOMS[n]);
if (muets.length) throw new Error(`sans air (sons.js) ou sans nom (site.mjs) : ${muets.join(", ")}`);
for (const nom of ORDRE.filter((n) => presents.includes(n))) {
	const f = await open(`${site}/${nom}.bin`), n = (await f.read(Buffer.alloc(4), 0, 4, 0)).buffer.readUInt32LE(0);
	const E = JSON.parse((await f.read(Buffer.alloc(n), 0, n, 4)).buffer.toString("utf8"));
	await f.close();
	mondes.push({ nom, nomFr: NOMS[nom], titre: E.titre, phrase: E.phrase, octets: (await stat(`${site}/${nom}.bin`)).size, affiche: `${nom}.webp` });
	await copyFile(`mondes/visite/affiches/${nom}.webp`, `${site}/${nom}.webp`);
}
await writeFile(`${site}/mondes.json`, JSON.stringify(mondes, null, "\t"));
const total = (await Promise.all((await readdir(site)).map((f) => stat(`${site}/${f}`)))).reduce((s, x) => s + x.size, 0);
console.log(`✔ ${mondes.length} mondes, ${(total / 1e6).toFixed(1)} Mo dans ${site}`);
